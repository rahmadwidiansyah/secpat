# Patrol Evidence, Selfie Enforcement, and Reliable Sync — Design

**Date:** 2026-12-11
**Status:** Approved by product owner ("oke aku setuju kerjakan")
**Scope owner:** SecPat supervisor dashboard + Android APK

## Intent

Make patrol evidence trustworthy and visible, enforce mandatory photos and random
selfies without breaking offline-first patrols, and make mobile data updates as
reliable and fresh as the dashboard.

Triggers:
- Supervisor cannot see patrol photos (`patrol_event_media` had 0 rows while 17
  media assets were stored).
- Random selfie exists in code but never reaches the device; users can skip it.
- Mandatory photo is only a badge.
- Sync pushes one HTTP request per event with 30 s timeouts and silently ignores
  pull failures, so data appears stale and errors are frequent on poor networks.

## Goals

1. Every checkpoint photo and selfie uploaded by the APK is linked to its patrol
   event and visible in the supervisor dashboard.
2. A checkpoint with `photo_required` cannot be saved without a photo or a
   recorded exception (reason required).
3. Random selfie challenges are generated per session, survive offline starts,
   cannot be skipped silently, and are verified server-side at completion.
4. Patrol completion is rejected when required evidence is missing, with a
   machine-readable list so the app can guide the guard.
5. Sync uses batched pushes, detects expired cursors correctly, never reports
   "success" when pull failed, and refreshs foreground data periodically.
6. Existing unlinked uploads remain visible to supervisors as "belum tertaut"
   evidence instead of disappearing.

## Non-goals

- Real-time websockets/FCM (Phase 3 FCM placeholder stays).
- Face biometrics / LiteRT (out of scope).
- New npm or Flutter dependencies.
- Rewriting offline-first start; patrol start stays local.
- Server-side image content recognition (only presence/role/checksum checks).

## Constraints

- APK must keep working without a network connection for the whole patrol.
- Dashboard test contract strings in `styles.css` must remain.
- Mobile: no schema migration unless unavoidable; prefer `sync_state` keys.
- Server: PostgreSQL; Laravel validation + API envelope `{data: ...}`.
- All new user-facing copy in Indonesian.
- No production data mutation during tests; use `security_patrol_e2e` / seeded data.

## Approaches Considered

### A. Server-authoritative online start (rejected)
Server chooses selfie challenges at patrol start and the app must be online.
Breaks offline-first: a guard with no signal cannot start. Rejected.

### B. Client-generated plan, server-validated (chosen)
The APK chooses challenge checkpoints from the route's eligible pool at start,
stores the plan locally for offline scanning, and sends it with the start event.
The server validates count and eligibility, stores the plan in the session
snapshot, and is the final authority at completion. Keeps offline starts and
prevents silent skipping because completion requires evidence or an exception.

### C. UI-only enforcement (rejected)
No server gate, no linking fix. Photos would still disappear and selfies would
remain decorative.

## Design

### 1. Media evidence linking

**Server**
- `MediaService::createUploadSession` consumes `owner_event_id`:
  - event exists and `actor_user_id === $user->id` → create/update
    `patrol_event_media(patrol_event_id, media_asset_id, media_role)`.
  - event exists but belongs to another user → `403 OWNER_EVENT_FORBIDDEN`.
  - event unknown → upload continues unlinked (resilient; surfaced by fallback).
- `storeContent` keeps accepting `patrol_event_id` as a fallback link.
- Admin `PatrolSessionController@show` adds `unlinked_media`: stored assets
  uploaded by the session guard, on the duty device, within the session window,
  not linked to any event. Response shape matches event media, `media_role: null`.

**Mobile**
- `MediaUploadCoordinator` resolves `owner_event_id` before upload. Patrol media
  with no owner mapping yet is deferred (`OWNER_EVENT_NOT_READY`, retry) instead
  of uploading an orphan. If the owning outbox entry is rejected, the upload is
  marked failed with `OWNER_EVENT_REJECTED`.
- Media uploads run with bounded concurrency (3) and per-asset retry state.
- `putMediaContent` also passes `patrol_event_id` as a fallback.

### 2. Mandatory photo

**Mobile (`qr_scanner_widget.dart`)**
- Checklist sheet receives `photoRequired`.
- Save is blocked when `photoRequired` and no photo:
  - primary action opens the camera;
  - secondary action "Tidak bisa foto" requires a reason of at least 10
    characters, recorded as `photo_status=unavailable`.
- The checkpoint event carries `photo_status`, `photo_unavailable_reason`,
  `selfie_status`, `selfie_unavailable_reason` through bloc → use case →
  repository → outbox → sync event `data`.

**Server**
- Event payload persists the status fields (already stored verbatim).
- `PatrolSessionService::complete` runs an evidence gate:
  - for each visited checkpoint, if `photo_required` is true, require a linked
    `checkpoint_photo` OR `photo_status=unavailable` with a non-empty reason;
  - if the checkpoint is in `route_snapshot.selfie_challenges`, require a linked
    `random_selfie` OR `selfie_status=unavailable` with a reason.
  - missing → `422 EVIDENCE_MISSING` with `data.checkpoints[]` describing
    `missing: ['photo'|'selfie']`, code, and name.
- Completion summary records `photo_exceptions` and `selfie_exceptions`.

### 3. Random selfie

**Eligibility**
- Bootstrap checkpoint payload includes `selfie_eligible`.
- Mobile master sync stores `selfie_eligible_<routeId>` in `sync_state` as a JSON
  array (no schema migration).

**Plan generation (APK, at patrol start)**
- Read route `selfie_min`, `selfie_max`, and the eligible checkpoint ids.
- Choose `random_int(min, max)` distinct eligible checkpoints with
  `Random.secure()`; clamp to available count.
- Persist the plan in the local route row (`routes.selfie_challenges`) so the
  existing scan use case keeps working offline, and include
  `selfie_challenges` in the `patrol.start` outbox payload.
- If no eligibility data exists (old cache), send an empty plan; the server falls
  back to its own random plan.

**Server start**
- `POST /patrol-sessions` accepts `selfie_challenges[]`.
- Server intersects with eligible checkpoints, enforces `min/max`, fills randomly
  when below minimum, truncates above maximum, and stores the final plan in
  `route_snapshot.selfie_challenges`.

**Mobile scan flow**
- Challenge checkpoint → dialog "Selfie acak" with "Ambil selfie" and
  "Tidak bisa selfie" (reason required). No silent skip; camera cancel returns
  to the reason prompt; closing the reason prompt aborts saving.
- Captured selfie uses the front camera, role `random_selfie`.

### 4. Sync reliability

- **Cursor expiry:** `SyncRemoteDataSourceImpl.pull` converts HTTP 422 with
  `code/message == CURSOR_EXPIRED` into a typed `SyncCursorExpiredException`.
  Coordinator uses type checks, not string matching.
- **Recovery:** shared `bootstrapToChanges()` conversion used by both master sync
  and cursor recovery; cursor read from `initial_change_cursor`; apply changes
  in one transaction.
- **Pull failures visible:** `SyncResult` gains `pullFailed` + `pullError`;
  `SyncBloc` shows "Data belum diperbarui" instead of green success.
- **Batched push:** checkpoint and checklist events are collected and sent in
  chunks of ≤100 in one `/sync/push` call (server already isolates per event and
  returns per-event results). Duty start/end, patrol start/complete, incidents,
  and face verification keep their dedicated calls.
- **Trigger policy:** bloc-driven sync requests are debounced (2 s); app-resume
  and connectivity remain immediate. Foreground pull refreshes every 60 s while
  authenticated and resumed.
- **Friendly errors:** shared mapper turns timeouts/offline/5xx into Indonesian
  messages; raw `DioException` never reaches the UI.
- **Dependency failures:** when a start/duty event is rejected, dependent
  checkpoint/checklist entries are rejected as `DEPENDENCY_REJECTED` instead of
  retrying forever.

### 5. Dashboard

- Patrol detail renders `unlinked_media` in a clearly labelled "Bukti belum
  tertaut" section with the same thumbnails/download links.
- Patrol detail shows per-checkpoint photo/selfie requirements and exceptions.
- Patrol monitor and incident triage auto-refresh every 15–20 s while the tab is
  visible, preserving existing filters and showing "Diperbarui HH:mm:ss".

## Risks

- Client-chosen selfie plan allows a tampered client to choose convenient
  checkpoints. Mitigated by server-side count/eligibility validation and evidence
  gate; randomization quality is accepted for v1.
- Historical unlinked media cannot be assigned to a specific checkpoint; they are
  shown as session-level evidence only.
- Batching changes sync ordering; checkpoint/checklist batches are sent only
  after start mapping exists and preserve per-event result handling.

## Acceptance

- New patrol photo/selfie appears under the correct checkpoint event in
  `/admin/patrol/:id`; `patrol_event_media` grows for each new upload.
- Saving a photo-required checkpoint without photo/reason is impossible in the
  APK; server rejects completion with `EVIDENCE_MISSING` if bypassed.
- Selfie challenge appears for a checkpoint chosen at start, even when the patrol
  started offline; plan shown in DB `route_snapshot.selfie_challenges` matches the
  app's prompt; skipping requires a reason.
- Two checkpoint events produce one `/sync/push` request in unit tests.
- Cursor expiry triggers recovery (typed test), and pull failure yields a
  non-success sync status.
- Existing unlinked assets are visible in the supervisor patrol detail.
