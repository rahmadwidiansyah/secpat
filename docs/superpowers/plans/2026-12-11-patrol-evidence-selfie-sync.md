# Patrol Evidence, Selfie, and Sync Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Link every patrol photo/selfie to its event, enforce mandatory photo and random selfie evidence, and make mobile sync batched, visible, and fresh.

**Architecture:** Server stays authoritative at patrol completion; the APK keeps offline starts and generates the selfie plan locally from eligible checkpoints, then submits it for validation. Media linking happens on upload-session creation. Sync batches checkpoint/checklist events and stops hiding pull failures.

**Tech Stack:** Laravel 11 / PostgreSQL, Flutter 3 / Drift / Bloc / Dio, Vue 3 / TanStack Query / Vitest.

**Spec:** `docs/superpowers/specs/2026-12-11-patrol-evidence-selfie-sync-design.md`

## Global Constraints

- No new npm or Flutter dependencies.
- Patrol start must work fully offline.
- Dashboard CSS test contract strings stay: `.nav-item.router-link-active`, `min-height: 44px`, `.table-wrap`, `overflow-x: auto`, `.status-chip.warn`, `.evidence-thumb`, `.filters`.
- `AppShell.vue` must keep literal `<RouterView />`.
- Indonesian user-facing copy.
- Server tests use PostgreSQL `127.0.0.1:5433` (`security_patrol_test`).
- Mobile test target: `cd apps/mobile && flutter test`; analyze with `flutter analyze`.
- Dashboard: `cd apps/dashboard && npm test -- --run && npm run build`.

## Review Focus

- Upload session created with an `owner_event_id` that belongs to another guard must fail 403, not link evidence.
- A patrol event that is still retrying must not upload orphan media.
- Completion with a skipped challenge checkpoint must not require a selfie.
- Two checkpoints scanned offline then synced must not reorder or drop either event when batched.
- Cursor expired mid-page must recover once, not loop.
- Unlinked historical media must stay visible without being assigned to a wrong checkpoint.

---

### Task 1: Server links uploaded media to patrol events

**Files:**
- Modify: `apps/server/app/Services/Mobile/MediaService.php`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/PatrolSessionController.php`
- Test: `apps/server/tests/Feature/Mobile/MediaTest.php`

**Interfaces:**
- Consumes: `MediaService::createUploadSession(User, Device, array $data)` with `owner_event_id`.
- Produces: a `patrol_event_media` row; `PatrolSessionController@show` returns `data.unlinked_media[]`.

- [ ] **Step 1: Write the failing test** — upload session with a checkpoint event's UUID returns 201 and `patrol_event_media` contains `checkpoint_photo`; another guard's event returns 403 `OWNER_EVENT_FORBIDDEN`.
- [ ] **Step 2: Run it** — `cd apps/server && php artisan test --filter=MediaTest`; expect failure.
- [ ] **Step 3: Implement linking** in `createUploadSession` after `$asset->save()`: look up `PatrolEvent`, reject non-owner, `PatrolEventMedia::updateOrCreate` with `media_role` and `caption`.
- [ ] **Step 4: Add fallback list** in `show()`: load `dutySession:id,device_id`; query stored assets by guard + device + window, exclude linked ids, map to the media payload with `media_role => null` under `unlinked_media`.
- [ ] **Step 5: Run** `php artisan test --filter='MediaTest|PatrolSessionTest'`; expect pass.

### Task 2: Mobile uploads wait for the owner mapping

**Files:**
- Modify: `apps/mobile/lib/features/sync/data/repositories/media_upload_coordinator.dart`
- Modify: `apps/mobile/lib/features/sync/data/datasources/sync_remote_datasource.dart`
- Test: `apps/mobile/test/features/sync/data/repositories/media_upload_coordinator_test.dart`

**Interfaces:**
- Produces: `putMediaContent(..., {String? patrolEventId})`; deferred upload reason `OWNER_EVENT_NOT_READY`.

- [ ] **Step 1: Failing test** — a patrol upload whose event is not yet mapped is not created remotely and increments attempts with `OWNER_EVENT_NOT_READY`; when the mapping exists, `createMediaUpload` receives `ownerEventId`.
- [ ] **Step 2: Run** `flutter test test/features/sync/data/repositories/media_upload_coordinator_test.dart`; expect failure.
- [ ] **Step 3: Implement** the guard in `_processSingleUpload`; add optional `patrolEventId` to `putMediaContent` and send it as a query parameter.
- [ ] **Step 4: Add bounded concurrency (3)** in `processPendingUploads` using `Future.wait` over chunks.
- [ ] **Step 5: Run** the test and `flutter analyze`; expect pass.

### Task 3: Server evidence gate at completion

**Files:**
- Modify: `apps/server/app/Exceptions/ApiException.php` (optional `details`)
- Modify: `apps/server/app/Services/Mobile/PatrolSessionService.php`
- Test: `apps/server/tests/Feature/Mobile/PatrolSessionTest.php`

**Interfaces:**
- Produces: `422 EVIDENCE_MISSING` with `data.checkpoints[] = {checkpoint_id, code, name, missing: ['photo'|'selfie']}`.

- [ ] **Step 1: Failing tests** — completion rejects a visited `photo_required` checkpoint without media; rejects a challenge checkpoint without `random_selfie`; accepts `photo_status=unavailable` + reason; accepts skip of an optional challenge checkpoint.
- [ ] **Step 2: Run** `php artisan test --filter=PatrolSessionTest`; expect failure.
- [ ] **Step 3: Implement** `evidenceMissing(PatrolSession $session): array` querying events + `patrol_event_media` and event payload statuses; throw `ApiException('EVIDENCE_MISSING', 422)` with details.
- [ ] **Step 4: Extend summary** with `photo_exceptions` and `selfie_exceptions`.
- [ ] **Step 5: Run** the filter; expect pass.

### Task 4: APK enforces photo and selfie with reasons

**Files:**
- Modify: `apps/mobile/lib/features/patrol/presentation/widgets/qr_scanner_widget.dart`
- Modify: `apps/mobile/lib/features/patrol/presentation/bloc/patrol_event.dart`
- Modify: `apps/mobile/lib/features/patrol/presentation/bloc/patrol_bloc.dart`
- Modify: `apps/mobile/lib/features/patrol/domain/repositories/patrol_repository.dart`
- Modify: `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart`
- Test: `apps/mobile/test/features/patrol/...` (widget test for the checklist gate; repository test for payload fields)

**Interfaces:**
- Consumes: `RecordPatrolEventRequested` with `photoUnavailableReason`, `selfieUnavailableReason`.
- Produces: outbox `patrol.checkpoint` payload `photo_status`, `photo_unavailable_reason`, `selfie_status`, `selfie_unavailable_reason`.

- [ ] **Step 1: Failing repository test** — recording a checkpoint with reasons stores those fields; without a photo and without a reason the flow is blocked (widget test).
- [ ] **Step 2: Run** the targeted tests; expect failure.
- [ ] **Step 3: Implement** the checklist save gate (photo required → camera or reason ≥10 chars) and the selfie dialog (remove "Lewati"; "Tidak bisa selfie" requires a reason; cancel aborts save).
- [ ] **Step 4: Thread** the reasons through bloc → use case → repository → outbox.
- [ ] **Step 5: Sync mapper** in `sync_repository_impl.dart` adds the four fields to `event.data`.
- [ ] **Step 6: Run** `flutter test`; expect pass.

### Task 5: Server accepts and validates the client selfie plan

**Files:**
- Modify: `apps/server/app/Http/Controllers/Api/V1/Mobile/PatrolSessionController.php`
- Modify: `apps/server/app/Services/Mobile/PatrolSessionService.php`
- Test: `apps/server/tests/Feature/Mobile/PatrolSessionTest.php`

**Interfaces:**
- Consumes: `selfie_challenges: string[]` on start.
- Produces: final plan stored in `route_snapshot.selfie_challenges`.

- [ ] **Step 1: Failing tests** — valid subset stored verbatim; count above `selfie_max` truncated; below `selfie_min` filled; ineligible ids dropped.
- [ ] **Step 2: Run** filter; expect failure.
- [ ] **Step 3: Implement** `buildSnapshot(PatrolRoute $route, ?array $requested = null)` with eligibility, clamp, fill, and random fallback.
- [ ] **Step 4: Validate** the request field as `array|max:50` of UUIDs.
- [ ] **Step 5: Run** filter; expect pass.

### Task 6: APK generates and stores the selfie plan offline

**Files:**
- Modify: `apps/server/app/Http/Controllers/Api/V1/Mobile/BootstrapController.php` (add `selfie_eligible` to nested checkpoint select)
- Modify: `apps/mobile/lib/features/master_sync/data/repositories/master_sync_repository_impl.dart`
- Modify: `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart`
- Modify: `apps/mobile/lib/features/patrol/domain/repositories/patrol_repository.dart`
- Create: `apps/mobile/lib/features/patrol/domain/selfie_plan.dart`
- Test: `apps/mobile/test/features/patrol/domain/selfie_plan_test.dart`, master sync test

**Interfaces:**
- Produces: `List<String> generateSelfiePlan({required List<String> eligible, required int min, required int max, Random? random})`; `sync_state['selfie_eligible_<routeId>']`.

- [ ] **Step 1: Failing tests** — plan size within `[min,max]`, distinct ids, empty eligible → empty; master sync stores eligibility by route.
- [ ] **Step 2: Run** targeted tests; expect failure.
- [ ] **Step 3: Implement** the pure generator and eligibility persistence.
- [ ] **Step 4: Start patrol** reads route min/max + eligible, saves plan to `routes.selfie_challenges`, and adds `selfie_challenges` to the outbox payload.
- [ ] **Step 5: Run** `flutter test`; expect pass.

### Task 7: Typed cursor expiry + real bootstrap recovery

**Files:**
- Modify: `apps/mobile/lib/features/sync/data/datasources/sync_remote_datasource.dart`
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_pull_coordinator.dart`
- Create: `apps/mobile/lib/features/sync/data/bootstrap_changes.dart`
- Modify: `apps/mobile/lib/features/master_sync/data/repositories/master_sync_repository_impl.dart`
- Test: `apps/mobile/test/features/sync/data/repositories/sync_pull_coordinator_test.dart`, `apps/mobile/test/features/sync/data/datasources/...`

**Interfaces:**
- Produces: `class SyncCursorExpiredException`; `List<Map<String,dynamic>> bootstrapToChanges(Map<String,dynamic>)`.

- [ ] **Step 1: Failing test** — a 422 `{code: CURSOR_EXPIRED}` throws the typed exception; recovery applies bootstrap entity lists and advances to `initial_change_cursor`.
- [ ] **Step 2: Run** the coordinator test; expect failure (current string check).
- [ ] **Step 3: Implement** the typed throw in `pull`, the type check, and shared conversion used by master sync + recovery.
- [ ] **Step 4: Run** `flutter test`; expect pass.

### Task 8: Batched checkpoint/checklist push

**Files:**
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`
- Test: `apps/mobile/test/features/sync/data/repositories/sync_repository_batch_test.dart` (new)

**Interfaces:**
- Consumes: `pushEvents(List<Map<String,dynamic>>, syncBatchId, deviceId)`.
- Produces: one call with ≤100 events per chunk; per-result status handling unchanged.

- [ ] **Step 1: Failing test** — two checkpoint events with valid mappings produce exactly one `pushEvents` call carrying both event ids; results accepted → both outbox entries synced.
- [ ] **Step 2: Run** the new test; expect failure (current code calls twice).
- [ ] **Step 3: Implement** a collector for checkpoint + checklist events, flush after the sequential pass in chunks of 100, map results back to outbox entries, keep rejected/retryable semantics.
- [ ] **Step 4: Add dependency cascade** — rejected duty/patrol start marks dependent entries `DEPENDENCY_REJECTED`.
- [ ] **Step 5: Run** all sync tests; expect pass.

### Task 9: Sync visibility, debounce, foreground refresh

**Files:**
- Modify: `apps/mobile/lib/features/sync/domain/repositories/sync_repository.dart` (`SyncResult.pullFailed`, `pullError`)
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart`
- Modify: `apps/mobile/lib/app.dart`
- Create: `apps/mobile/lib/core/network/friendly_error.dart`
- Test: sync bloc/repository tests

**Interfaces:**
- Produces: pull failure sets status error with "Data belum diperbarui."; `_requestSync` debounced 2 s; 60 s foreground `SyncRequested`.

- [ ] **Step 1: Failing tests** — pull exception yields `pullFailed=true` and a non-success message; friendly mapper turns a timeout into "Koneksi lambat...".
- [ ] **Step 2: Run** targeted tests; expect failure.
- [ ] **Step 3: Implement** result flags, friendly messages in sync/duty/patrol blocs, debounce timer, and foreground timer disposed on logout.
- [ ] **Step 4: Run** `flutter test`; expect pass.

### Task 10: Dashboard evidence and freshness

**Files:**
- Modify: `apps/dashboard/src/api/patrol.ts`
- Modify: `apps/dashboard/src/pages/admin/PatrolDetailPage.vue`
- Modify: `apps/dashboard/src/pages/admin/PatrolMonitorPage.vue` (auto-refresh)
- Modify: `apps/dashboard/src/pages/IncidentListPage.vue` (auto-refresh)
- Test: dashboard Vitest suite + build

**Interfaces:**
- Consumes: `unlinked_media`; `route_snapshot.selfie_challenges`.
- Produces: "Bukti belum tertaut" section; requirement chips; 15 s polling while visible.

- [ ] **Step 1: Add types** for `unlinked_media` and `route_snapshot`.
- [ ] **Step 2: Render** the unlinked evidence grid with thumbnails + download links; show "Selfie wajib"/"Foto wajib" chips and exception notes from payload.
- [ ] **Step 3: Add polling** with visibility check and cleanup.
- [ ] **Step 4: Run** `npm test -- --run && npm run build`; expect pass.

### Task 11: End-to-end verification

- [ ] Run `cd apps/server && php artisan test` (expect all green).
- [ ] Run `cd apps/mobile && flutter test && flutter analyze` (expect all green).
- [ ] Run `cd apps/dashboard && npm test -- --run && npm run build`.
- [ ] Rebuild Docker: `api`, `worker`, `dashboard`; confirm tunnel 200 for `/` and `/api/v1/health`.
- [ ] Build + install debug APK on `RR8R9041F7T`; run one patrol with a photo and a selfie; verify `patrol_event_media` rows and dashboard detail.
- [ ] Verify offline start: airplane mode, start patrol, scan challenge checkpoint, see selfie prompt; reconnect and confirm plan matches `route_snapshot`.

## Self-Review

- Spec coverage: media linking (T1, T2), unlinked fallback (T1, T10), mandatory photo (T3, T4), selfie plan/enforcement (T3, T4, T5, T6), sync cursor/batch/visibility/refresh (T7–T9), dashboard (T10), verification (T11).
- Types: `selfie_challenges`, `photo_status`, `selfie_status`, `unlinked_media`, `SyncCursorExpiredException` used consistently.
- Review focus items each have a test in T1–T8.
- Proportion: tasks describe decisions and test contracts, not full bodies.
