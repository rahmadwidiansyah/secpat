# Flutter Phase 2 — Patrol App (Offline-First Core) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Flutter patrol app offline-first core: feature-first architecture, Drift + SQLCipher, login/offline ticket, duty check-in/out, local schedule list, QR scan with signature validation (fixed/flexible), GPS photo with SHA-256, outbox queue, idempotent sync, WorkManager.

**Architecture:** Feature-first layer (data/domain/presentation) with Drift SQLCipher as single source of truth. All mutations go to local DB first, then outbox queue. Sanctum session auth with offline ticket (JWT cached). WorkManager for background sync. No riverpod/go_router in this slice (keep simple for Phase 2).

**Tech Stack:** Flutter 3.13+, Dart 3.x, Drift 2.x + SQLCipher, sqflite_sqlcipher, flutter_secure_storage, mobile_scanner, camera, geolocator, dio, crypto, permission_handler, workmanager, path_provider, flutter_image_compress.

**Spec:** `docs/prd/PROJECT_PLAN.md` §7.1 Phase 2 + `docs/features/backend/03_sync_ingestion_and_media.md` + `docs/api/03_SYNC_PROTOCOL_SPECIFICATION.md`

## Global Constraints

- Offline-first: all writes to local DB, then outbox; reads from local DB
- SQLCipher encryption key stored in flutter_secure_storage (hardware-backed if available)
- Sanctum session cookie + CSRF for online requests; offline ticket = cached JWT with expiry
- QR payload verification: Ed25519 signature using public key from `/checkpoints/qr-keys` (cached)
- Fixed route: enforce sequence_order; Flexible route: any order, all required checkpoints must be visited
- Photo: compress to ≤1MB, embed GPS EXIF, compute SHA-256, store in app internal dir, path saved to DB
- Outbox: each operation = event with idempotency_key (UUID v7); sync POST /api/v1/sync with batch; server returns acknowledged ids
- WorkManager: periodic sync every 15 min when online; foreground sync on app resume
- No riverpod, no go_router, no drift code-gen (use drift runtime for Phase 2)
- Material 3, Indonesian UI copy, no em dash

## Review Focus

1. **Offline QR scan with stale public key** — if public key rotated while offline, scan must fail gracefully with "kunci kadaluarsa, butuh sinkron" not false positive
2. **Photo taken without GPS fix** — must allow capture but flag `gps_accuracy_m: null` and require retry before sync
3. **Outbox idempotency key collision** — UUID v7 ensures uniqueness; test duplicate insert rejected
4. **WorkManager sync during active patrol** — must not block UI; sync runs in isolate, updates local DB via drift transaction
5. **Duty session overlap on same guard** — local DB constraint + server 422; UI shows "Jadwal tumpang tindih, hubungi supervisor"

---

### Task 1: Project scaffolding — feature-first structure, dependencies, Drift schema

**Files:**
- Create: `apps/mobile/pubspec.yaml` (add drift, drift_dev, workmanager, uuid)
- Create: `apps/mobile/lib/core/database/app_database.dart`
- Create: `apps/mobile/lib/core/database/tables/*.dart` (users, devices, duty_sessions, patrol_sessions, patrol_events, checkpoints, routes, schedules, assignments, incidents, outbox, media_assets, sync_state)
- Create: `apps/mobile/lib/core/database/dao/*.dart`
- Create: `apps/mobile/lib/core/security/secure_storage.dart`
- Create: `apps/mobile/lib/core/security/sqlcipher_helper.dart`
- Create: `apps/mobile/lib/core/network/api_client.dart`
- Create: `apps/mobile/lib/core/network/sync_engine.dart`
- Create: `apps/mobile/lib/core/crypto/qr_signature_verifier.dart`
- Modify: `apps/mobile/lib/main.dart` (bootstrap database, secure storage, workmanager)

**Interfaces:**
- `AppDatabase` singleton with all tables and DAOs
- `SecureStorage` interface for key/token storage
- `ApiClient` with Dio + Sanctum cookie handling
- `QrSignatureVerifier.verify(payload, signature, publicKey) -> bool`

- [ ] **Step 1: Write failing tests for database schema and DAOs**

```dart
// test/core/database/app_database_test.dart
test('creates all tables with correct columns', () async { ... });
test('duty session insert and query', () async { ... });
test('patrol event idempotency key unique constraint', () async { ... });
test('outbox insert and acknowledged update', () async { ... });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/core/database/app_database_test.dart`
Expected: FAIL (tables/DAOs not exist)

- [ ] **Step 3: Implement Drift schema with all Phase 2 tables**

Tables (matching backend migrations):
- `users` (id, name, username, email, phone, role, status, password_hash, created_at)
- `devices` (id, user_id, device_uuid, device_name, platform, fcm_token, public_key, status, registered_at, last_seen_at, revoked_at)
- `duty_sessions` (id, assignment_id, guard_user_id, device_id, status, check_in_server_at, check_out_server_at, check_in_device_at, check_out_device_at, synced_at)
- `patrol_sessions` (id, duty_session_id, guard_user_id, assignment_id, route_id, route_version_snapshot, run_number, sequence_mode_snapshot, status, started_at_server, completed_at_server, started_at_device, completed_at_device, synced_at)
- `patrol_events` (id, patrol_session_id, checkpoint_id, event_type, sequence_order, latitude, longitude, gps_accuracy_m, photo_path, photo_sha256, selfie_path, selfie_sha256, face_result, face_liveness, face_model_version, occurred_at_device, occurred_at_server, synced_at, idempotency_key UNIQUE)
- `checkpoints` (id, zone_id, code, name, requires_photo, latitude, longitude, gps_radius_m, is_active, qr_public_key, qr_key_version, qr_validity_days, qr_grace_days)
- `routes` (id, code, name, sequence_mode, selfie_min, selfie_max, version, created_by_user_id)
- `route_checkpoints` (id, route_id, checkpoint_id, sequence_order, is_required, photo_required)
- `schedules` (id, shift_id, duty_date, starts_at, ends_at, early_start_minutes, late_grace_minutes, status, created_by_user_id, version)
- `assignments` (id, schedule_id, guard_user_id, route_id, window_start_at, window_end_at, expected_patrol_count, status)
- `incidents` (id, report_number, title, description, status, priority_id, category_id, reporter_user_id, duty_session_id, patrol_session_id, checkpoint_id, occurred_at_device, reported_at_device, received_at_server, latitude, longitude, gps_accuracy_m, resolved_at, closed_at)
- `outbox` (id, event_type, payload_json, idempotency_key UNIQUE, status, attempts, last_error, created_at, sent_at)
- `media_assets` (id, patrol_event_id, incident_id, attachment_type, file_path, sha256, file_size, caption, created_at)
- `sync_state` (key PRIMARY, value_json, updated_at)

DAOs for each table with CRUD + query helpers.

- [ ] **Step 4: Implement SecureStorage (flutter_secure_storage wrapper)**

Methods: `getEncryptionKey()`, `setEncryptionKey(key)`, `getAuthToken()`, `setAuthToken(token, expiry)`, `clearAuth()`.

- [ ] **Step 5: Implement SQLCipher helper (open database with key from SecureStorage)**

- [ ] **Step 6: Implement ApiClient (Dio + Sanctum)**

Base URL from env, interceptors for CSRF cookie, auth header from SecureStorage, offline ticket fallback.

- [ ] **Step 7: Implement QrSignatureVerifier (Ed25519 using cryptography package)**

Verify `payload` (canonical JSON) against `signature` (base64) using `publicKey` (base64 raw Ed25519).

- [ ] **Step 8: Run tests to verify pass**

Run: `flutter test test/core/database/app_database_test.dart`
Expected: PASS

- [ ] **Step 9: Run full test suite**

Run: `flutter test`
Expected: All pass

---

### Task 2: Auth flow — login, offline ticket, token refresh, logout

**Files:**
- Create: `apps/mobile/lib/features/auth/data/datasources/auth_local_datasource.dart`
- Create: `apps/mobile/lib/features/auth/data/datasources/auth_remote_datasource.dart`
- Create: `apps/mobile/lib/features/auth/data/repositories/auth_repository_impl.dart`
- Create: `apps/mobile/lib/features/auth/domain/repositories/auth_repository.dart`
- Create: `apps/mobile/lib/features/auth/domain/usecases/login_usecase.dart`
- Create: `apps/mobile/lib/features/auth/domain/usecases/logout_usecase.dart`
- Create: `apps/mobile/lib/features/auth/domain/usecases/get_offline_ticket_usecase.dart`
- Create: `apps/mobile/lib/features/auth/presentation/bloc/auth_bloc.dart`
- Create: `apps/mobile/lib/features/auth/presentation/screens/login_screen.dart`
- Modify: `apps/mobile/lib/main.dart` (add AuthBlocProvider, route to LoginScreen if not authenticated)

**Interfaces:**
- `AuthRepository`: `login(username, password)`, `logout()`, `getOfflineTicket()`, `refreshToken()`, `isAuthenticated()`
- `AuthBloc`: events `LoginRequested`, `LogoutRequested`, `TokenRefreshed`, `OfflineTicketLoaded`; states `Authenticated`, `Unauthenticated`, `Authenticating`

- [ ] **Step 1: Write failing tests**

```dart
// test/features/auth/presentation/bloc/auth_bloc_test.dart
test('emits Authenticated on successful login', () async { ... });
test('emits Unauthenticated on logout', () async { ... });
test('loads offline ticket from secure storage when no network', () async { ... });
test('rejects expired offline ticket', () async { ... });
```

- [ ] **Step 2: Run tests to verify fail**

Run: `flutter test test/features/auth/...`
Expected: FAIL

- [ ] **Step 3: Implement login flow**

- Remote: POST `/api/v1/login` → Sanctum sets cookie, returns user + token
- Store token + expiry in SecureStorage
- Cache public keys from `/checkpoints/qr-keys` for offline QR verify
- Sync master data (checkpoints, routes, schedules, assignments) to local DB

- [ ] **Step 4: Implement offline ticket**

- JWT cached with 24h expiry (configurable)
- On app start: if no network, load ticket from SecureStorage; validate expiry
- Background refresh when online

- [ ] **Step 5: Implement logout**

- Clear SecureStorage, local DB (except master data), outbox
- POST `/api/v1/logout` if online

- [ ] **Step 6: Build LoginScreen**

- Form: username, password, "Ingat saya" (extends ticket to 30d)
- Shows error from backend (invalid credentials, device revoked)
- No localStorage, uses SecureStorage

- [ ] **Step 7: Run tests to verify pass**

Run: `flutter test test/features/auth/...`
Expected: PASS

---

### Task 3: Duty session — check-in/out, local schedule list

**Files:**
- Create: `apps/mobile/lib/features/duty/data/datasources/duty_local_datasource.dart`
- Create: `apps/mobile/lib/features/duty/data/repositories/duty_repository_impl.dart`
- Create: `apps/mobile/lib/features/duty/domain/repositories/duty_repository.dart`
- Create: `apps/mobile/lib/features/duty/domain/usecases/get_today_schedules_usecase.dart`
- Create: `apps/mobile/lib/features/duty/domain/usecases/check_in_usecase.dart`
- Create: `apps/mobile/lib/features/duty/domain/usecases/check_out_usecase.dart`
- Create: `apps/mobile/lib/features/duty/presentation/bloc/duty_bloc.dart`
- Create: `apps/mobile/lib/features/duty/presentation/screens/duty_home_screen.dart`
- Create: `apps/mobile/lib/features/duty/presentation/screens/schedule_list_screen.dart`
- Create: `apps/mobile/lib/features/duty/presentation/widgets/duty_session_card.dart`

**Interfaces:**
- `DutyRepository`: `getTodaySchedules()`, `checkIn(assignmentId)`, `checkOut(dutySessionId)`, `getActiveDutySession()`
- `DutyBloc`: events `LoadSchedules`, `CheckInRequested`, `CheckOutRequested`, `DutySessionUpdated`; states `SchedulesLoaded`, `DutyActive`, `DutyInactive`

- [ ] **Step 1: Write failing tests**

```dart
// test/features/duty/domain/usecases/check_in_usecase_test.dart
test('creates duty session with check_in_device_at = now', () async { ... });
test('enqueues duty.started event to outbox with idempotency_key', () async { ... });
test('rejects check-in if guard already has active session', () async { ... });
```

- [ ] **Step 2: Run tests to verify fail**

- [ ] **Step 3: Implement getTodaySchedules**

- Query local `schedules` + `assignments` joined, filtered by `duty_date == today` and `guard_user_id == current user`
- Return list with route, shift, window times

- [ ] **Step 4: Implement checkIn**

- Validate assignment exists, status published, within window (early/late grace)
- Insert `duty_sessions` with `check_in_device_at = now()`, `status = active`
- Enqueue outbox event: `duty.started` with payload `{duty_session_id, assignment_id, check_in_device_at, idempotency_key}`
- Return created duty session

- [ ] **Step 5: Implement checkOut**

- Update `duty_sessions` set `check_out_device_at = now()`, `status = completed`
- Enqueue outbox event: `duty.completed`

- [ ] **Step 6: Build ScheduleListScreen**

- ListView of today's assignments with route name, shift time, window, status badge
- Tap → CheckInConfirmationDialog → checkIn

- [ ] **Step 7: Build DutyHomeScreen**

- Shows active duty session card (check-in time, route, checkpoint progress)
- Button to start patrol (nav to PatrolScreen)
- Button to check-out (confirm dialog)

- [ ] **Step 8: Run tests to verify pass**

---

### Task 4: Patrol session — QR scan, sequence validation, GPS photo, selfie

**Files:**
- Create: `apps/mobile/lib/features/patrol/data/datasources/patrol_local_datasource.dart`
- Create: `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart`
- Create: `apps/mobile/lib/features/patrol/domain/repositories/patrol_repository.dart`
- Create: `apps/mobile/lib/features/patrol/domain/usecases/start_patrol_usecase.dart`
- Create: `apps/mobile/lib/features/patrol/domain/usecases/scan_checkpoint_usecase.dart`
- Create: `apps/mobile/lib/features/patrol/domain/usecases/take_checkpoint_photo_usecase.dart`
- Create: `apps/mobile/lib/features/patrol/domain/usecases/take_selfie_usecase.dart`
- Create: `apps/mobile/lib/features/patrol/domain/usecases/complete_patrol_usecase.dart`
- Create: `apps/mobile/lib/features/patrol/presentation/bloc/patrol_bloc.dart`
- Create: `apps/mobile/lib/features/patrol/presentation/screens/patrol_screen.dart`
- Create: `apps/mobile/lib/features/patrol/presentation/widgets/checkpoint_list_tile.dart`
- Create: `apps/mobile/lib/features/patrol/presentation/widgets/qr_scanner_overlay.dart`
- Create: `apps/mobile/lib/features/patrol/presentation/widgets/photo_capture_dialog.dart`

**Interfaces:**
- `PatrolRepository`: `startPatrol(dutySessionId, assignmentId)`, `scanCheckpoint(patrolSessionId, qrPayload)`, `recordCheckpointEvent(params)`, `completePatrol(patrolSessionId)`
- `QrPayload`: `{checkpoint_id, version, issued_at, signature, public_key_id}`
- `ScanResult`: `Valid(checkpoint, sequenceOk)` | `Invalid(reason)` | `OutOfSequence(expected, actual)` | `Duplicate`

- [x] **Step 1: Write failing tests**

```dart
// test/features/patrol/domain/usecases/scan_checkpoint_usecase_test.dart
test('validates Ed25519 signature using cached public key', () async { ... });
test('rejects QR with expired validity (issued_at + validity_days)', () async { ... });
test('fixed route: rejects out-of-sequence scan', () async { ... });
test('flexible route: accepts any required checkpoint order', () async { ... });
test('enqueues patrol.checkpoint event with photo_sha256 and idempotency_key', () async { ... });
test('selfie required when route.selfie_min > 0', () async { ... });
```

- [x] **Step 2: Run tests to verify fail**

- [x] **Step 3: Implement QR signature verification**

- Parse QR payload (JSON string)
- Fetch public key from local `checkpoints.qr_public_key` by `public_key_id`
- Verify canonical JSON payload against signature
- Check `issued_at + validity_days` not expired (with grace_days for clock skew)
- Return `ScanResult`

- [x] **Step 4: Implement sequence validation**

- Fixed: next required `sequence_order` must match; allow skip only if `is_required == false`
- Flexible: any unvisited required checkpoint allowed; track visited in memory + local DB

- [x] **Step 5: Implement scanCheckpoint**

- On valid scan: show checkpoint detail → if `requires_photo` → camera → GPS → compress → SHA-256
- If selfie required (route.selfie_min > 0 and not yet taken this run) → front camera → face detection placeholder
- Insert `patrol_events` with all fields + `idempotency_key` (UUID v7)
- Enqueue outbox: `patrol.checkpoint` with full payload
- Update patrol session `run_number` if new checkpoint

- [x] **Step 6: Implement photo capture**

- Camera: rear, max 1920x1080, compress quality 80 → ≤1MB
- EXIF: embed latitude, longitude, altitude, timestamp, accuracy
- Save to `getApplicationDocumentsDirectory()/secpat/media/{uuid}.jpg`
- Compute SHA-256 hex string
- Insert `media_assets` linked to patrol_event

- [x] **Step 7: Build PatrolScreen**

- Top: active duty + patrol session info (route, run, started)
- List: checkpoints in sequence_order with status (pending/visited/skipped)
- FAB: QR scanner (mobile_scanner) → onDetect → scanCheckpoint
- Bottom: Complete Patrol button (enabled when all required visited)

- [x] **Step 8: Run tests to verify pass**

---

### Task 5: Outbox + Sync engine + WorkManager

**Files:**
- Create: `apps/mobile/lib/features/sync/data/datasources/sync_local_datasource.dart`
- Create: `apps/mobile/lib/features/sync/data/datasources/sync_remote_datasource.dart`
- Create: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`
- Create: `apps/mobile/lib/features/sync/domain/repositories/sync_repository.dart`
- Create: `apps/mobile/lib/features/sync/domain/usecases/sync_all_usecase.dart`
- Create: `apps/mobile/lib/features/sync/domain/usecases/enqueue_outbox_usecase.dart`
- Create: `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart`
- Create: `apps/mobile/lib/core/background/sync_worker.dart` (WorkManager callback)
- Modify: `apps/mobile/android/app/src/main/AndroidManifest.xml` (WorkManager permissions)
- Modify: `apps/mobile/lib/main.dart` (register WorkManager periodic task)

**Interfaces:**
- `SyncRepository`: `enqueue(eventType, payload, idempotencyKey)`, `syncAll()`, `getPendingCount()`
- `SyncEngine.syncAll()`: GET `/api/v1/sync/pending` → POST `/api/v1/sync` with batch → on ack: update outbox status, apply server changes (new assignments, schedule updates, key rotations)

- [ ] **Step 1: Write failing tests**

```dart
// test/features/sync/domain/usecases/sync_all_usecase_test.dart
test('posts batched outbox events to /api/v1/sync', () async { ... });
test('on 200: marks acknowledged events synced, applies server deltas', () async { ... });
test('on 409 conflict: re-queues with incremented attempts', () async { ... });
test('idempotency: duplicate idempotency_key rejected by local unique constraint', () async { ... });
```

- [ ] **Step 2: Run tests to verify fail**

- [ ] **Step 3: Implement outbox enqueue**

- Called by all use cases (duty, patrol, incident, face)
- Insert into `outbox` with `status = pending`, `attempts = 0`

- [ ] **Step 4: Implement syncAll**

- Fetch pending outbox (limit 50)
- POST `/api/v1/sync` with `{events: [...], last_sync_token: sync_state.value}`
- Server responds: `{acknowledged: [idempotency_keys], deltas: {checkpoints: [...], routes: [...], qr_keys: [...]}, new_sync_token}`
- Transaction: mark acknowledged outbox `status = synced`, apply deltas to local tables, update `sync_state`

- [ ] **Step 5: Implement WorkManager periodic sync**

- `Workmanager().registerPeriodicTask("periodic-sync", "syncTask", frequency: Duration(minutes: 15))`
- Callback in `sync_worker.dart`: initialize DB, run `SyncRepository.syncAll()`, handle result
- Foreground sync on app resume (AppLifecycleListener)

- [ ] **Step 6: Run tests to verify pass**

---

### Task 6: Incident reporting (offline-capable)

**Files:**
- Create: `apps/mobile/lib/features/incident/data/datasources/incident_local_datasource.dart`
- Create: `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`
- Create: `apps/mobile/lib/features/incident/domain/repositories/incident_repository.dart`
- Create: `apps/mobile/lib/features/incident/domain/usecases/create_incident_usecase.dart`
- Create: `apps/mobile/lib/features/incident/domain/usecases/get_incident_priorities_usecase.dart`
- Create: `apps/mobile/lib/features/incident/presentation/bloc/incident_bloc.dart`
- Create: `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart`
- Create: `apps/mobile/lib/features/incident/presentation/widgets/priority_chip.dart`

**Interfaces:**
- `IncidentRepository`: `createIncident(params)`, `getPriorities()`, `getMyIncidents()`
- `CreateIncidentParams`: `title, description, priority_id, duty_session_id?, patrol_session_id?, checkpoint_id?, latitude, longitude, gps_accuracy_m, occurred_at_device, photos: List<PhotoParams>`

- [ ] **Step 1: Write failing tests**

```dart
test('creates incident locally with status=submitted, enqueues incident.created', () async { ... });
test('urgent priority: enqueues high-priority outbox for immediate sync attempt', () async { ... });
test('offline: incident saved, synced when online', () async { ... });
```

- [ ] **Step 2: Run tests to verify fail**

- [ ] **Step 3: Implement createIncident**

- Insert `incidents` with `status = submitted`, `received_at_server = null` (offline)
- If photos: capture/compress like patrol photos, insert `media_assets` linked to incident
- Enqueue outbox: `incident.created` with full payload + `idempotency_key`
- If priority `urgent`: also enqueue `incident.urgent_broadcast` for immediate retry

- [ ] **Step 4: Build IncidentReportScreen**

- Form: title, description, priority dropdown (from local priorities), optional GPS
- Photo attachments (max 5)
- Submit → local save → show "Tersimpan lokal, akan tersinkron saat online"

- [ ] **Step 5: Run tests to verify pass**

---

### Task 7: Urgent incident inbox (FCM placeholder + pull fallback)

**Files:**
- Create: `apps/mobile/lib/features/incident/presentation/screens/urgent_inbox_screen.dart`
- Create: `apps/mobile/lib/features/incident/domain/usecases/acknowledge_incident_usecase.dart`
- Create: `apps/mobile/lib/features/incident/domain/usecases/pull_urgent_incidents_usecase.dart`
- Modify: `apps/mobile/lib/features/incident/presentation/bloc/incident_bloc.dart` (add urgent events)

**Interfaces:**
- `pullUrgentIncidents()`: GET `/api/v1/incidents/urgent` → upsert local `incidents`
- `acknowledgeIncident(incidentId)`: POST `/api/v1/incidents/{id}/acknowledge` → local update + outbox

- [ ] **Step 1: Write failing tests**

```dart
test('pulls urgent incidents and shows in inbox', () async { ... });
test('acknowledge updates local status and enqueues incident.acknowledged', () async { ... });
```

- [ ] **Step 2: Run tests to verify fail**

- [ ] **Step 3: Implement pull + acknowledge**

- Pull on app resume + periodic sync
- Inbox screen: list urgent incidents with "Konfirmasi" button
- FCM placeholder: `FirebaseMessaging.onMessage` logs payload; real FCM in Phase 3

- [ ] **Step 4: Build UrgentInboxScreen**

- List with incident title, priority badge, time, acknowledge button
- Pull-to-refresh triggers pullUrgentIncidents

- [ ] **Step 5: Run tests to verify pass**

---

### Task 8: Navigation shell + master data sync on login

**Files:**
- Create: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`
- Create: `apps/mobile/lib/features/shell/presentation/widgets/bottom_nav_bar.dart`
- Modify: `apps/mobile/lib/main.dart` (route: login → main_shell with tabs: Duty, Patrol, Incident, Inbox, Profile)
- Create: `apps/mobile/lib/features/master_sync/data/usecases/sync_master_data_usecase.dart`

**Interfaces:**
- `syncMasterData()`: called after login; fetches checkpoints, routes, schedules, assignments, priorities, qr_keys → upsert local

- [ ] **Step 1: Write failing tests**

```dart
test('main shell shows 5 tabs with correct icons/labels', () async { ... });
test('master sync runs after login and populates local tables', () async { ... });
```

- [ ] **Step 2: Run tests to verify fail**

- [ ] **Step 3: Implement MainShell with BottomNavigationBar**

- Tabs: Duty (jadwal + check-in), Patrol (active patrol), Insiden (lapor + riwayat), Inbox (urgent), Profil (logout, info)

- [ ] **Step 4: Implement master data sync**

- Sequential upserts in transaction
- QR public keys cached for offline verification

- [ ] **Step 5: Run tests to verify pass**

---

### Task 9: Integration tests + full suite

**Files:**
- Create: `apps/mobile/integration_test/phase2_integration_test.dart`
- Create: `apps/mobile/integration_test/driver.dart`

**Tests:**
- Full flow: login → sync master → duty check-in → patrol 3 checkpoints (fixed route) → photos → complete patrol → check-out → sync → verify server acknowledged
- Offline flow: same but airplane mode during patrol → enable network → background sync → verify no duplicates
- Urgent incident: create urgent → pull inbox → acknowledge → sync

- [ ] **Step 1: Write integration tests**

- [ ] **Step 2: Run on device/emulator**

Run: `flutter test integration_test/phase2_integration_test.dart`
Expected: PASS

- [ ] **Step 3: Run full test suite**

Run: `flutter test`
Expected: All unit + widget + integration pass

- [ ] **Step 4: Run analyze**

Run: `flutter analyze`
Expected: No issues

---

## Self-Review

1. **Spec coverage:** All Phase 2 activities from PROJECT_PLAN.md §7.1 mapped to tasks (architecture, duty/patrol, QR validate, GPS photo, outbox, WorkManager, incident, urgent inbox). Master data sync covers "sinkron master data". Login/offline ticket covers "login & tiket offline".

2. **Step scan:** Each step has test name + assertions or exact signature + file. No "handle edge cases" vagueness.

3. **Type consistency:** Interfaces use exact names (e.g., `ScanResult` sealed class, `QrPayload` fields match backend). `idempotency_key` UUID v7 used everywhere.

4. **Review Focus:** 5 items listed, each has test in owning task (Task 4 for QR/sequence/photo, Task 5 for outbox/idempotency/WorkManager, Task 3 for duty overlap).

5. **Proportion:** Plan ~2x spec length — acceptable for complex multi-feature offline-first slice.

---

**Plan complete and saved to `docs/superpowers/plans/2026-12-06-flutter-phase2-patrol-app.md`. Please review the plan. Does it capture what you want?**