# Phase 4 Flutter — Face Verification Reporting + Degradation (no model)

**Status:** design, awaiting plan
**Slice:** backend + Flutter, option 2 — **sub-slice: reporting + degradation** (on-device matching NOT claimed; no `.tflite`)
**Depends on:** Phase 4 backend slice (`POST /api/v1/face-verifications`, `FaceVerification` model, `FaceVerificationService`, sync `face_verification`) — implemented.
**Siblings (out of this slice):** on-device LiteRT matching + liveness, real enrollment, patrol selfie-checkpoint hook. All gated on a validated `.tflite` and deferred.

## Intent & why

The Phase 4 backend now ingests + reviews on-device face verification results,
but the mobile app cannot report a result yet: no client DTO, no remote method,
no outbox/dispatcher path, and the only screen (`FaceVerificationSetupScreen`)
is POC-only (`PoCHome`) and read-only. This slice closes the loop for the
**no-model** case: the guard's app honestly records a face-verification attempt,
queues it offline-first, and delivers it to `POST /face-verifications`,
degrading to `result=unavailable` → `review_status=pending` for supervisor
review. No fake matching, no fake enrollment.

## Goals

- `POST /api/v1/face-verifications` reachable from mobile via the outbox +
  sync dispatcher (Jalur B), offline-first.
- `FaceVerificationParams` client DTO + `recordFaceVerification` remote method.
- `RecordFaceVerificationUseCase`: enqueue local + outbox, no direct remote.
- New dispatcher branch in `SyncRepositoryImpl` for `face.verification_recorded`
  (mirror incident: 4xx→`markRejected`, 401/network→`markRetry`).
- A `FaceVerificationScreen` reachable from the production app (Profile),
  showing honest no-model status + a "Catat pemeriksaan wajah" action +
  queued/delivered status.
- TDD: unit + dispatcher + remote + widget + one integration test.

## Non-goals / anti-goals

- **No on-device matching / liveness / embedding** — no `tflite_flutter`,
  no model asset, no claimed biometric match. Without a model the only honest
  result is `unavailable`.
- **No real enrollment** (enrollment needs a model to produce an embedding).
  Enrollment stays disabled with an explanatory state (existing behavior).
- **No patrol hook** — random-selfie checkpoint triggering face check is a
  later slice. This slice's trigger is a manual record action.
- **No supervisor review UI** — review stays on the backend admin endpoint /
  Vue dashboard (out of scope).
- No change to existing incident/patrol/duty/sync contracts.

## Constraints

- Offline-first: write local + outbox first, sync via existing retry.
- No riverpod / go_router / drift code-gen. Material 3, UI copy Indonesian,
  no em dash.
- `LocalFaceTemplateVault` (AES-GCM, encrypted on-device template) already
  exists — reused conceptually, not modified.
- Dispatcher is NOT generic: unknown event types hit
  `markRejected('UNSUPPORTED_EVENT_TYPE')`; face events need an explicit branch.
- `POST /face-verifications` requires `role:guard` + a bound active device;
  `similarity_score` (0..1, nullable) is accepted by this endpoint (unlike the
  `face.*` sync-event path) but is null in this no-model slice.

## Approaches considered

| Approach | Summary | Trade-off | Status |
|---|---|---|---|
| Jalur A | `face.*` outbox events → batch `/sync/push` → `EventIngestionService.faceVerification` | Reuses sync pipeline; no new REST; but rejects `similarity_score`, non-canonical | Not chosen |
| **Jalur B** | `face.verification_recorded` outbox event → new dispatcher branch → REST `recordFaceVerification` → `POST /face-verifications` | Canonical endpoint (just built); `similarity_score` stays available; mirrors Phase 3 incident pattern; +1 remote method +1 branch | **Chosen** |
| Standalone (no outbox) | Direct remote call on tap | Not offline-first; violates project paradigm | Rejected |

Reporting depth: **Ringan** (mechanism + screen, no patrol hook) — chosen over
the medium "hook patrol selfie checkpoint" option to keep blast radius small
and keep the already-green patrol flow untouched.

## Design (decisions, all "my call" unless noted)

**Domain**
- `FaceVerificationParams { required String purpose; required String result;
  String? livenessResult; String? modelVersion; String? thresholdProfile;
  double? similarityScore; required DateTime performedAtDevice;
  String? dutySessionId; String? patrolSessionId; String? patrolEventId;
  String? eventType }` in `features/face_verification/domain/`.
- `result` enum constrained to `passed|failed|manual_review|unavailable`;
  this slice only ever produces `unavailable` (no model).

**Data**
- `FaceVerificationRemoteDataSource.recordFaceVerification(FaceVerificationParams)`
  → `POST /api/v1/face-verifications` (snake_case body, mirrors incident).
  Added to the mobile face remote interface + impl + 3 fakes.
- Outbox event type `face.verification_recorded`, payload =
  snake_case `FaceVerificationParams` (excludes any embedding; `similarity_score`
  included only if non-null — null here).
- `RecordFaceVerificationUseCase(FaceVerificationRepository)`:
  enqueue outbox (idempotency via `LocalSequenceGenerator`), no direct remote.
  Offline-first.
- Repository `record(params)` persists outbox; returns the outbox id.

**Sync dispatcher (`SyncRepositoryImpl`)**
- New `_supportedFaceVerificationEvents = {'face.verification_recorded'}`.
- Branch before `UNSUPPORTED_EVENT_TYPE`:
  - read payload → `FaceVerificationParams`;
  - dedup: if already synced (outbox synced) `markSynced`;
  - call `recordFaceVerification`; 4xx (except 401) → `markRejected('FACE_VERIFY: HTTP_$status')`;
    401/network → `markRetry`.
- Injected in `app.dart` (no new DAO; no id-map needed — server assigns the
  `face_verifications` id; client does not need it back for this slice).

**Presentation**
- New `FaceVerificationScreen` (or extend `FaceVerificationSetupScreen` into a
  production screen): model-availability card (existing `rootBundle` check),
  data-protection card, "Catat pemeriksaan wajah" `FilledButton` →
  `RecordFaceVerificationUseCase(FaceVerificationParams(purpose:'manual',
  result:'unavailable', performedAtDevice: now))` → status chip
  "Terkirim (antre)" / "Dikirim". Enrollment button stays disabled with
  "Model perangkat belum tersedia" copy.
- Entry: `ProfileScreen` gains a `ListTile` (leading `face_retouching_natural`)
  → `push` the screen. No new bottom-nav tab.
- Copy Indonesian, no em dash.

**Wiring (`app.dart`)**
- Build `FaceVerificationRemoteDataSource` impl + `RecordFaceVerificationUseCase`
  and provide them (bloc/provide) for the screen. Reuse existing outbox +
  sequence generator. No new DB table.

## What's left to the builder / test matrix

- Unit: `RecordFaceVerificationUseCase` enqueues outbox (assert event type +
  payload + no remote). Dispatcher branch: synced dedup, 4xx reject, 401/network
  retry, no-model payload `result=unavailable`. Remote: request shape (snake_case,
  `similarity_score` omitted when null). Widget: screen renders status + tap
  enqueues + status chip updates; enrollment disabled. Integration: offline
  record → outbox pending → online sync → `POST /face-verifications` called,
  outbox `synced`.
- Keep the full mobile suite green (baseline 168).
- No backend change expected (endpoint already built + tested).

## Out of scope (deferred to model slice)

`tflite_flutter`, `FaceEmbeddingEngine`, `LivenessEngine`, `FaceMatcher`,
supervised enrollment UI that produces a real template, patrol
selfie-checkpoint face hook, Vue supervisor review UI.
