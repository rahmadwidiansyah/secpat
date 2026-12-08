# Phase 4 Flutter — Face Verification Reporting + Degradation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task (native, in-session, TDD). Steps use checkbox (`- [ ]`) syntax.

**Goal:** Mobile records a face-verification attempt offline-first and delivers it to `POST /api/v1/face-verifications` via the outbox + sync dispatcher, degrading to `result=unavailable` (no on-device model), with a production-reachable screen.

**Architecture:** Jalur B (REST). A new `face.verification_recorded` outbox event is enqueued by `RecordFaceVerificationUseCase` (offline-first, no direct remote). A new dispatcher branch in `SyncRepositoryImpl` (mirror incident) POSTs it via `SyncRemoteDataSource.recordFaceVerification`. 4xx (non-401) → `markRejected`; 401/network → `markRetry`. A `FaceVerificationScreen` (honest no-model status + "Catat pemeriksaan wajah" action + queued/delivered chip) is reachable from `ProfileScreen`. No LiteRT, no model, no patrol hook, no enrollment.

**Tech Stack:** Flutter/Dart, Drift (runtime, no code-gen), Dio, bloc/flutter_bloc, `LocalSequenceGenerator`, existing `OutboxDao`/`SyncRemoteDataSource`.

**Spec:** `docs/superpowers/specs/2026-12-08-phase4-flutter-face-verification-reporting-design.md`

## Global Constraints

- Repo root BUKAN git. Tiap akhir task: jalankan suite terpengaruh + update ledger `.superpowers/sdd/2026-12-08-phase4-flutter-face-verification/progress.md` (buat di Task 1). Tanpa `git commit`.
- Offline-first: tulis lokal + outbox dulu; kirim via dispatcher. `RecordFaceVerificationUseCase` tak boleh memanggil remote.
- Tanpa model: satu-satunya hasil jujur = `result=unavailable`; tak ada klaim matching/liveness/embedding. Enrollment tetap nonaktif.
- Dilarang riverpod/go_router/drift code-gen; Material 3; copy UI Indonesia; tanpa em dash.
- TDD: test gagal dulu (lihat RED), baru implementasi; seluruh suite tetap hijau (baseline 168).
- Jangan ubah kontrak insiden/patroli/duty/sync yang sudah hijau. Backend tak berubah (endpoint sudah ada + teruji).
- Dispatcher BUKAN generic: event tak dikenal -> `markRejected('UNSUPPORTED_EVENT_TYPE')`; face butuh cabang eksplisit.
- `POST /face-verifications` butuh `role:guard` + device terikat; body = payload outbox snake_case (field meta `local_sequence`/`recorded_at_device`/`device_timezone`/`schema_version`/`idempotency_key` diabaikan server, sama pola insiden).

## Review Focus

- `similarity_score` di luar rentang (server 422) harus `markRejected` final, bukan retry selamanya. (Task 2)
- 401 / jaringan pada `face.verification_recorded` harus `markRetry`, terbedakan dari 4xx. (Task 2)
- Re-sync insiden face yang sudah `synced` tak me-POST ulang (tanpa duplikat `face_verifications`). (Task 2)
- Event type tak dikenal tetap `UNSUPPORTED_EVENT_TYPE` (face ditambahkan tanpa menghapus fallback). (Task 2)
- `RecordFaceVerificationUseCase` tak menyentuh remote; hanya enqueue outbox (bukti: fake remote tak dipanggil). (Task 3)
- Offline record -> outbox pending -> online sync -> tepat 1 POST + outbox `synced`. (Task 5)

---

### Task 1: `FaceVerificationParams` DTO + remote `recordFaceVerification` (interface + impl + 5 fakes)

**Files:**
- Create: `apps/mobile/lib/features/face_verification/domain/entities/face_verification_params.dart`
- Modify: `apps/mobile/lib/features/sync/data/datasources/sync_remote_datasource.dart` (interface + impl)
- Modify (fakes, add override): `apps/mobile/test/features/sync/data/repositories/sync_pull_coordinator_test.dart` (`_PagedPullRemote`), `apps/mobile/test/features/sync/data/repositories/sync_repository_incident_test.dart` (`_FakeSyncRemote`), `apps/mobile/test/features/sync/data/repositories/media_upload_coordinator_test.dart` (`_FakeSyncRemote`), `apps/mobile/test/features/sync/domain/usecases/sync_all_usecase_test.dart` (`_FakeSyncRemoteDataSource`), `apps/mobile/test/integration/phase2_integration_test.dart` (`_FakeSyncRemote`)
- Test: create `apps/mobile/test/features/face_verification/domain/entities/face_verification_params_test.dart`

**Interfaces:**
- Produces:
  - `FaceVerificationParams { required String purpose; required String result; String? livenessResult; String? modelVersion; String? thresholdProfile; double? similarityScore; required DateTime performedAtDevice; String? dutySessionId; String? patrolSessionId; String? patrolEventId; String? eventType; }` with `Map<String,dynamic> toPayload()` (snake_case; omit nulls incl. `similarity_score`; `performed_at_device` ISO8601).
  - `SyncRemoteDataSource.recordFaceVerification(Map<String,dynamic> payload)` → `Future<void>`; impl `POST /api/v1/face-verifications` body=payload.
- `result` ∈ `passed|failed|manual_review|unavailable` (slice ini hanya menghasilkan `unavailable`).

- [ ] **Step 1: Tulis test gagal `face_verification_params_test.dart`.**
  Assert `toPayload()`: (a) `result=unavailable`, `purpose=manual`, `performedAtDevice` set, semua opsional null -> payload berisi `purpose`,`result`,`performed_at_device`, dan TIDAK berisi `similarity_score`,`liveness_result`,`model_version`,`duty_session_id`; (b) `similarityScore:0.92` + `livenessResult:'passed'` + `dutySessionId:'d1'` -> payload berisi `similarity_score=0.92`,`liveness_result=passed`,`duty_session_id=d1`.
- [ ] **Step 2: FAIL.** Run `flutter test test/features/face_verification/domain/entities/face_verification_params_test.dart` -> compile error (kelas belum ada).
- [ ] **Step 3: Implementasi `FaceVerificationParams` + `toPayload()`.**
- [ ] **Step 4: Tambah `recordFaceVerification` ke interface + `SyncRemoteDataSourceImpl` + override di 5 fakes.** Impl: `await _apiClient.post('/api/v1/face-verifications', data: payload);`. Kelima fakes dapat default `=> throw UnimplementedError();` agar compile (Task 2 memakai fake barunya sendiri di `sync_repository_face_test.dart`; Task 5 mengganti default `_FakeSyncRemote` integrasi dengan versi yang mencatat call).
- [ ] **Step 5: PASS + compile.** Run test Task 1 `flutter test test/features/face_verification/domain/entities/face_verification_params_test.dart` lalu `flutter analyze` (fakes tak boleh error).
- [ ] **Step 6: Buat ledger** `.superpowers/sdd/2026-12-08-phase4-flutter-face-verification/progress.md` + catat Task 1 (DTO + remote + 5 fakes, bukti).

---

### Task 2: Cabang dispatcher `face.verification_recorded` di `SyncRepositoryImpl`

**Files:**
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`
- Test: create `apps/mobile/test/features/sync/data/repositories/sync_repository_face_test.dart`

**Interfaces:**
- Consumes: `SyncRemoteDataSource.recordFaceVerification` (Task 1), `OutboxDao`, pola `markSynced/markRetry/markRejected` + `_tryPayload`/`_errorMessage`/`_dioStatus` yang sudah ada.
- Produces: `static const _supportedFaceVerificationEvents = {'face.verification_recorded'}`; cabang diproses sebelum `UNSUPPORTED_EVENT_TYPE`.

Aturan branch:
- payload = `_tryPayload(entry)`; null -> `markRejected('INVALID_EVENT_JSON')`.
- sukses -> `recordFaceVerification(payload)` -> `markSynced`.
- `DioException` 4xx (kecuali 401) -> `markRejected('FACE_VERIFY: HTTP_$status')`; 401/jaringan -> `markRetry`.
- Entry sudah `synced` tak diproses lagi (sifat outbox status; tanpa id-map).

- [ ] **Step 1: Tulis test gagal `sync_repository_face_test.dart`** (in-memory DB + fake remote, pola `sync_repository_incident_test`):
  1. seed outbox `face.verification_recorded` (payload `result=unavailable`) -> `syncAll` -> fake `recordFaceVerificationCalls==1`, outbox status `synced`.
  2. fake throw 422 -> outbox `rejected`, `lastError`/`status` final, tak retry.
  3. fake throw 401 -> outbox tetap `pending` (retry), `attempts` naik.
  4. fake throw network (`DioExceptionType.connectionTimeout`) -> `pending` (retry).
  5. event type tak dikenal (mis. `x.y`) -> `rejected UNSUPPORTED_EVENT_TYPE` (behavior lama tak berubah).
  6. re-`syncAll` setelah synced -> `recordFaceVerificationCalls` tetap 1 (tak duplikat).
- [ ] **Step 2: FAIL** (cabang belum ada; event face -> `UNSUPPORTED_EVENT_TYPE`).
- [ ] **Step 3: Implementasi cabang** di `_syncAllOnce` (setelah cabang incident broadcast, sebelum fallback `UNSUPPORTED_EVENT_TYPE`).
- [ ] **Step 4: PASS.** Run `flutter test test/features/sync/data/repositories/sync_repository_face_test.dart` + `flutter test test/features/sync/`.
- [ ] **Step 5: Update ledger** (Task 2 Flutter: dispatcher branch + 6 kasus, bukti).

---

### Task 3: `FaceVerificationRepository` + `RecordFaceVerificationUseCase` (offline-first)

**Files:**
- Create: `apps/mobile/lib/features/face_verification/domain/repositories/face_verification_repository.dart` (interface)
- Create: `apps/mobile/lib/features/face_verification/data/repositories/face_verification_repository_impl.dart`
- Create: `apps/mobile/lib/features/face_verification/domain/usecases/record_face_verification_usecase.dart`
- Test: create `apps/mobile/test/features/face_verification/domain/usecases/record_face_verification_usecase_test.dart`

**Interfaces:**
- Produces:
  - `abstract class FaceVerificationRepository { Future<String> record(FaceVerificationParams params); }` (return id outbox).
  - `FaceVerificationRepositoryImpl(OutboxDao outboxDao, LocalSequenceGenerator sequenceGenerator, {Uuid uuid})`: `record` bangun payload `FaceVerificationParams.toPayload()` + `local_sequence`/`recorded_at_device`/`device_timezone`/`schema_version`/`idempotency_key`, insert `outbox` `face.verification_recorded` (status pending), return outbox id. **Tak panggil remote.**
  - `RecordFaceVerificationUseCase(FaceVerificationRepository repository)` -> `call(params)` = `repository.record(params)`.
- Consumes: `OutboxDao.insertOutbox`, `LocalSequenceGenerator.next` (pola `IncidentRepositoryImpl._addToOutbox`).

- [ ] **Step 1: Tulis test gagal `record_face_verification_usecase_test.dart`** (in-memory DB + fake repository atau repository nyata + `SyncRemoteDataSource` fake):
  - `RecordFaceVerificationUseCase(repo)(FaceVerificationParams(purpose:'manual', result:'unavailable', performedAtDevice: now))` -> return outbox id; DB `outbox` berisi 1 baris `eventType='face.verification_recorded'`, `status='pending'`, payload mengandung `result=unavailable`; **fake remote `recordFaceVerificationCalls==0`** (bukti offline-first, tak ada remote langsung).
- [ ] **Step 2: FAIL** (kelas belum ada).
- [ ] **Step 3: Implementasi** interface + impl + use case.
- [ ] **Step 4: PASS.** Run `flutter test test/features/face_verification/`.
- [ ] **Step 5: Update ledger** (Task 3 Flutter: repository + use case + bukti offline-first).

---

### Task 4: `FaceVerificationScreen` + wiring Profile + app

**Files:**
- Create: `apps/mobile/lib/features/face_verification/presentation/screens/face_verification_screen.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/screens/profile_screen.dart` (tambah `ListTile` navigasi)
- Modify: `apps/mobile/lib/app.dart` (bangun `FaceVerificationRepositoryImpl` + `RecordFaceVerificationUseCase`; provide via `RepositoryProvider` di `MultiBlocProvider`)
- Test: create `apps/mobile/test/features/face_verification/presentation/screens/face_verification_screen_test.dart`

**Interfaces:**
- Produces:
  - `FaceVerificationScreen({RecordFaceVerificationUseCase? recordUseCase, ...})`: kartu status model (reuse logika cek `rootBundle` dari `FaceVerificationSetupScreen` -> extract kecil bila perlu), kartu perlindungan data, `FilledButton` "Catat pemeriksaan wajah" -> panggil `recordUseCase(FaceVerificationParams(purpose:'manual', result:'unavailable', performedAtDevice: DateTime.now().toUtc()))` -> chip status "Terkirim (antre)"; tombol enrollment tetap nonaktif + copy "Model perangkat belum tersedia".
  - `ProfileScreen`: `ListTile` leading `Icons.face_retouching_natural`, title "Verifikasi Wajah", `onTap` -> `Navigator.push(FaceVerificationScreen())` (read use case dari context).
- Copy Indonesia, tanpa em dash.

- [ ] **Step 1: Tulis test widget gagal `face_verification_screen_test.dart`:**
  - screen merender teks status "Model perangkat belum tersedia" + tombol "Catat pemeriksaan wajah".
  - tap tombol -> `recordUseCase` (fake) dipanggil 1x dengan `result=unavailable`; chip status berubah jadi "Terkirim (antre)".
  - tombol enrollment nonaktif (`onPressed==null`).
- [ ] **Step 2: FAIL** (screen belum ada).
- [ ] **Step 3: Implementasi** screen + extract helper cek model bila perlu + tambah tile Profile + wiring `app.dart` (`FaceVerificationRepositoryImpl(database.outboxDao, LocalSequenceGenerator(database.syncStateDao))` + `RepositoryProvider<RecordFaceVerificationUseCase>`).
- [ ] **Step 4: PASS.** Run `flutter test test/features/face_verification/` + `flutter analyze`.
- [ ] **Step 5: Update ledger** (Task 4 Flutter: screen + wiring + widget test, bukti).

---

### Task 5: E2E integrasi (offline record -> sync -> POST)

**Files:**
- Modify: `apps/mobile/test/integration/phase2_integration_test.dart` (tambah `recordFaceVerification` ke `_FakeSyncRemote` + wire `FaceVerificationRepositoryImpl` di harness + 1 test baru)
- (harness) build `RecordFaceVerificationUseCase` dari `db.outboxDao` + `LocalSequenceGenerator(db.syncStateDao)`

**Interfaces:**
- Consumes: alur nyata outbox + dispatcher (Task 2) + repository (Task 3); `_FakeSyncRemote.recordFaceVerification` mencatat payload + bisa flag gagal.

- [ ] **Step 1: Tambah test E2E "face verification offline-first".**
  - `harness.recordFaceVerificationUseCase(FaceVerificationParams(purpose:'manual', result:'unavailable', performedAtDevice: now))` saat offline -> `pendingCount()==1`, `_FakeSyncRemote.recordFaceVerificationCalls==0`.
  - online + `drainSync()` -> `recordFaceVerificationCalls==1`, payload tercatat `result=unavailable`, outbox `face.verification_recorded` status `synced`, `pendingCount()==0`.
  - (opsional) flag `face422` -> outbox `rejected`, tak retry.
- [ ] **Step 2: PASS integrasi.** Run `flutter test test/integration/phase2_integration_test.dart`.
- [ ] **Step 3: SUITE PENUH + analyze.** `flutter analyze` -> No issues; `flutter test` -> semua lulus (baseline 168 + baru).
- [ ] **Step 4: Update ledger** (Task 5 Flutter + verifikasi penuh).

---

## Catatan eksekusi

- Urutan: Task 1 (remote+DTO) sebelum Task 2 (dispatcher) dan Task 3 (repo). Task 3 sebelum Task 4 (screen). Task 5 terakhir.
- `recordFaceVerification` di interface memaksa update 5 fakes + impl di Task 1; lupakan satu fakes = compile error seluruh suite.
- Server tak berubah; jangan sentuh `fcm_placeholder`/migrasi/FCM.
- "commit" = update `progress.md` + jalankan suite terpengaruh tiap task.
