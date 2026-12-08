# Phase 3 Incident Lifecycle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menuntaskan Phase 3 (tanpa FCM): insiden dibuat lokal terkirim lewat outbox, foto insiden terunggah mengikuti kontrak media server, acknowledge offline tersinkron, dan tombol panggil darurat offline tersedia.

**Architecture:** Opsi A "outbox action dispatcher". Event patroli tetap lewat batch `/sync`; `incident.created`/`incident.acknowledged` diproses `SyncRepositoryImpl` sebagai panggilan REST insiden. Media upload diselaraskan ke kontrak server per-item (create → PUT content → complete) yang memakai `media_id` 1:1. ID server disimpan di `sync_state.incident_id_map`; ack untuk insiden server-side diselesaikan lewat `receivedAtServer`.

**Tech Stack:** Flutter/Dart, Drift (runtime, tanpa code-gen), Dio, bloc, crypto, camera + flutter_image_compress + image (EXIF), url_launcher.

**Spec:** `docs/superpowers/specs/2026-12-08-phase3-incident-lifecycle-design.md`

## Global Constraints

- Repo root BUKAN git. Tiap akhir task: jalankan test terpengaruh + update ledger `.superpowers/sdd/2026-12-06-flutter-phase2-patrol-app/progress.md`. Tanpa `git commit`.
- Offline-first: tulis lokal dulu; sinkron lewat outbox/retry yang sudah ada.
- Foto ≤1MB JPEG, EXIF GPS, SHA-256, direktori internal; path di DB.
- ID media yang dikirim ke server = ID aset lokal (1:1), lewat param `media_id`.
- `MEDIA_ROLES` server: `checkpoint_photo`,`random_selfie`,`incident_photo`,`resolution_photo`. `MIME_WHITELIST`: `image/jpeg`,`image/png`,`application/pdf`.
- Nomor darurat default `110`, override `String.fromEnvironment('SECPAT_EMERGENCY_NUMBER')`.
- Tidak memakai riverpod/go_router/drift code-gen. Material 3, copy UI Indonesia, tanpa em dash.
- TDD: tulis test gagal dulu, lihat gagal, baru implementasi.
- FCM DITUNDA: tidak menyentuh `fcm_placeholder`, `DispatchUrgentIncidentPush`, atau migrasi.

## Review Focus

- Insiden dengan foto gagal terminal harus tetap pending (`INCIDENT_MEDIA_PENDING`), tidak pernah create dengan foto berkurang. (Task 3)
- 4xx pada REST insiden (mis. `403 NOT_A_RECIPIENT` saat ack) harus `markRejected` final, bukan retry selamanya. (Task 3)
- Ack insiden server-side (inbox urgent ter-pull) tanpa entri `incident_id_map` harus terselesaikan via `receivedAtServer`, tidak `WAITING_INCIDENT_CREATE` selamanya. (Task 3)
- Re-sync insiden yang sudah terpetakan harus `markSynced` tanpa membuat duplikat di server. (Task 3)
- Media PUT dengan `media_role`/mime salah (422) harus klasifikasi gagal, bukan loop retry tanpa henti. (Task 1)

---

### Task 1: Selaraskan kontrak media dengan server

**Files:**
- Modify: `apps/mobile/lib/features/sync/data/datasources/sync_remote_datasource.dart`
- Modify: `apps/mobile/lib/features/sync/data/repositories/media_upload_coordinator.dart`
- Modify (fakes, method signature): `apps/mobile/test/features/sync/data/repositories/sync_pull_coordinator_test.dart` (`_PagedPullRemote`), `apps/mobile/test/features/sync/domain/usecases/sync_all_usecase_test.dart` (`_FakeSyncRemoteDataSource`), `apps/mobile/test/integration/phase2_integration_test.dart` (`_FakeSyncRemote`)
- Test: create `apps/mobile/test/features/sync/data/repositories/media_upload_coordinator_test.dart`

**Interfaces:**
- Produces (interface `SyncRemoteDataSource`, ganti `createUploadSession/uploadMediaContent/completeUploadSession`):
  - `Future<MediaUploadResult> createMediaUpload({required String mediaId, required String mediaRole, required String mimeType, required int sizeBytes, required String sha256, String? ownerEventId, Map<String,dynamic>? gps, DateTime? capturedAt})`
  - `Future<void> putMediaContent({required String mediaId, required String mediaRole, required List<int> bytes, required String sha256})`
  - `Future<MediaCompleteResult> completeMediaUpload({required String mediaId})`
  - DTO `MediaUploadResult { String mediaId; String uploadPath; }`, `MediaCompleteResult { String mediaId; String serverMediaId; String status; }`
- Produces (`MediaUploadCoordinator`):
  - `Future<void> processUploadsForOutbox(String outboxId, {int limit})`
  - `Future<List<OutboxUpload>> uploadsForOutbox(String outboxId)`
  - internal `_resolveRole(String eventType, String attachmentType)` -> `incident_photo` bila `incident.created`; `random_selfie` bila attachment `selfie`; selain itu `checkpoint_photo`.

- [ ] **Step 1: Tulis test gagal `media_upload_coordinator_test.dart`.**
  Buat DB in-memory (`AppDatabase.forTesting()`), seed `outbox` entry `incident.created` dengan 1 `outbox_upload` + 1 `media_asset` (file sementara nyata, sha256, size). Fake `SyncRemoteDataSource` baru mencatat `createMediaUpload`/`putMediaContent`/`completeMediaUpload`. Assert: setelah `processUploadsForOutbox(outboxId)`, `outbox_upload` status `completed` + `serverMediaId` terisi, `media_asset.serverMediaId` terisi, `media_role` = `incident_photo`. Juga test patroli: entry `patrol.checkpoint` attachment `photo` -> `checkpoint_photo`.
- [ ] **Step 2: Jalankan test -> FAIL** (metode/DTO belum ada).
  Run: `flutter test test/features/sync/data/repositories/media_upload_coordinator_test.dart`
  Expected: FAIL (method undefined / compile).
- [ ] **Step 3: Ganti interface + impl `sync_remote_datasource.dart`.**
  Hapus `MediaUploadSessionResponse`,`MediaUploadCompleteResponse`; tambah `MediaUploadResult`,`MediaCompleteResult`. Impl:
  - `createMediaUpload`: `POST /api/v1/media/upload-sessions` body `{media_id: mediaId, media_role, mime_type: mimeType, size_bytes, sha256, owner_event_id?, gps?, captured_at_device?}` -> baca `data.media_id`,`data.upload_url` -> `MediaUploadResult`.
  - `putMediaContent`: `PUT /api/v1/media/{mediaId}/content` query `{media_role}` body `bytes`, header `X-Checksum-Sha256` + `Content-Type` (pakai `_apiClient.dio.put` + `Options`).
  - `completeMediaUpload`: `POST /api/v1/media/{mediaId}/complete` -> `data.media_id` -> `MediaCompleteResult(mediaId, serverMediaId: data['media_id'], status:'uploaded')`.
- [ ] **Step 4: Tulis ulang `media_upload_coordinator.dart`** memakai metode baru; buang prasyarat `patrol_session_id`; tentukan role via `_resolveRole`; mime `image/jpeg`; urutan create -> `markUploading(upload.id, result.mediaId)` -> put -> complete -> `markCompleted`. Kegagalan terminal (`MEDIA_ASSET_NOT_FOUND`,`FILE_NOT_FOUND`,`FILE_SIZE_MISMATCH`) -> `markFailed`; lainnya -> `incrementAttempts`. Tambah `processUploadsForOutbox` + `uploadsForOutbox`.
- [ ] **Step 5: Update 3 fake remote** (`_PagedPullRemote`,`_FakeSyncRemoteDataSource`,`_FakeSyncRemote`) sesuai signature baru; `createIncident`/`acknowledgeIncident` ditambahkan di Task 3.
- [ ] **Step 6: Jalankan test -> PASS.**
  Run: `flutter test test/features/sync/data/repositories/media_upload_coordinator_test.dart test/features/sync/data/repositories/sync_pull_coordinator_test.dart test/features/sync/domain/usecases/sync_all_usecase_test.dart`
  Expected: PASS.
- [ ] **Step 7: Update ledger** progress.md (Task 1 selesai, ruling, file, bukti).

---

### Task 2: Enqueue foto insiden + hapus broadcast spuriously

**Files:**
- Modify: `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`
- Modify: `apps/mobile/lib/app.dart:174-182` (lalu `IncidentRepositoryImpl`)
- Test: extend `apps/mobile/test/features/incident/domain/usecases/create_incident_usecase_test.dart`

**Interfaces:**
- Consumes: `OutboxUploadsDao.insertOutboxUpload`, `MediaAssetsDao.insertMediaAsset` (sudah ada).
- Produces: `IncidentRepositoryImpl` param nama opsional `OutboxUploadsDao? outboxUploadsDao`. Payload `incident.created` tetap membawa `photo_media_asset_ids`.

- [ ] **Step 1: Tulis test gagal.** Saat `createIncident(params)` dengan `photos` non-kosong dan `outboxUploadsDao` disuntikkan, setiap foto menghasilkan 1 baris `outbox_uploads` (outboxId = id outbox `incident.created`, mediaAssetId = id aset, status pending). Assert TIDAK ada outbox `incident.urgent_broadcast`.
- [ ] **Step 2: FAIL.**
  Run: `flutter test test/features/incident/domain/usecases/create_incident_usecase_test.dart`
- [ ] **Step 3: Ubah `incident_repository_impl.dart`.** Tambah param `OutboxUploadsDao?`; `_addToOutbox` kembalikan id outbox; setelah insert media aset, buat `outbox_upload` per foto dengan outboxId tsb; hapus blok `incident.urgent_broadcast` + cek `priorityId == 'priority-urgent'`.
- [ ] **Step 4: Update `app.dart`** -> `IncidentRepositoryImpl(..., outboxUploadsDao: database.outboxUploadsDao)`.
- [ ] **Step 5: PASS.**
  Run: `flutter test test/features/incident/domain/usecases/create_incident_usecase_test.dart`
- [ ] **Step 6: Update ledger.**

---

### Task 3: Dispatcher insiden di mesin sinkron

**Files:**
- Modify: `apps/mobile/lib/features/sync/data/datasources/sync_remote_datasource.dart` (tambah 2 metode ke interface + impl)
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`
- Modify: `apps/mobile/lib/app.dart:212-224` (suntik `incidentsDao`)
- Test: create `apps/mobile/test/features/sync/data/repositories/sync_repository_incident_test.dart`
- (fake Task 1 yang belum punya) update `_FakeSyncRemoteDataSource`, `_FakeSyncRemote` dengan `createIncident`/`acknowledgeIncident`.

**Interfaces:**
- Produces (interface `SyncRemoteDataSource`):
  - `Future<String> createIncident(Map<String,dynamic> payload, List<String> mediaIds)` -> POST `/api/v1/incidents` (payload + `media_ids`), return `data.id`.
  - `Future<void> acknowledgeIncident(String serverIncidentId, {String? note})` -> POST `/api/v1/incidents/{id}/acknowledge`.
- Produces (`SyncRepositoryImpl`): param nama opsional `IncidentsDao? incidentsDao`; set `_supportedIncidentCreateEvents`, `_supportedIncidentAckEvents`, `_supportedIncidentBroadcastEvents`; kunci `incident_id_map`.
- Consumes: `MediaUploadCoordinator.processUploadsForOutbox`/`uploadsForOutbox` (Task 1), `OutboxDao`, `SyncStateDao`, `IncidentsDao.getIncident`.

Aturan branch:
- `incident.created`: `localId=payload['incident_id']`; bila `incident_id_map[localId]` ada -> `markSynced`; selain itu bila `coordinator!=null`: `processUploadsForOutbox(entry.id)`, baca ulang `uploadsForOutbox(entry.id)`, `mediaIds`=aset yang `completed`; bila masih ada `pending`/`failed` -> `markRetry('INCIDENT_MEDIA_PENDING')`; bila semua selesai -> `createIncident(payload, mediaIds)` -> `incident_id_map[local]=server`, `markSynced`. Cexcept: `DioException` 4xx (kecuali 401) -> `markRejected(code)`; 401/jaringan -> `markRetry`.
- `incident.acknowledged`: `localId`; `serverId=incident_id_map[localId]`; bila null, `row=incidentsDao?.getIncident(localId)` dan bila `row?.receivedAtServer != null` -> `serverId=localId`; bila masih null -> `markRetry('WAITING_INCIDENT_CREATE')`; selain itu `acknowledgeIncident(serverId)` -> `markSynced`. 4xx (kecuali 401) -> `markRejected`.
- `incident.urgent_broadcast`: `markSynced` (no-op drain).

- [ ] **Step 1: Tulis test gagal `sync_repository_incident_test.dart`** (DB in-memory + fake remote + fake coordinator bila perlu). Kasus:
  1. `incident.created` tanpa media: create dipanggil, `incident_id_map` terisi, outbox `synced`.
  2. `incident.created` sudah terpetakan: create TIDAK dipanggil lagi, `synced` (tanpa duplikat).
  3. `incident.created` dengan foto pending: `createIncident` tidak dipanggil, outbox tetap pending (`INCIDENT_MEDIA_PENDING`).
  4. `incident.created` foto gagal terminal: tetap pending.
  5. `incident.acknowledged` setelah create (map ada): `acknowledgeIncident` dipanggil dengan server id.
  6. `incident.acknowledged` insiden server-side (map kosong, `receivedAtServer` set): ack dipanggil dengan id lokal; bukan `WAITING`.
  7. `incident.acknowledged` lokal belum create: `markRetry` pending.
  8. REST ack `403` -> `rejected` final.
  9. `incident.urgent_broadcast` -> `synced`.
- [ ] **Step 2: FAIL.**
  Run: `flutter test test/features/sync/data/repositories/sync_repository_incident_test.dart`
- [ ] **Step 3: Tambah `createIncident`/`acknowledgeIncident`** ke `SyncRemoteDataSource` + `SyncRemoteDataSourceImpl` + fake (`_FakeSyncRemoteDataSource`,`_FakeSyncRemote`).
- [ ] **Step 4: Implementasikan 3 branch** di `_syncAllOnce` (sebelum `markRejected UNSUPPORTED`), tambah helper `_classify` (4xx vs 401 vs jaringan). Suntik `incidentsDao` via `app.dart`.
- [ ] **Step 5: PASS.**
  Run: `flutter test test/features/sync/data/repositories/sync_repository_incident_test.dart test/features/sync/domain/usecases/sync_all_usecase_test.dart`
- [ ] **Step 6: Update ledger.**

---

### Task 4: Hapus remote call langsung di AcknowledgeUseCase

**Files:**
- Modify: `apps/mobile/lib/features/incident/domain/usecases/acknowledge_incident_usecase.dart`
- Modify: `apps/mobile/lib/app.dart:189-197`
- Test: update `apps/mobile/test/features/incident/domain/usecases/acknowledge_incident_usecase_test.dart`

**Interfaces:**
- Produces: `AcknowledgeIncidentUseCase(IncidentRepository repository)` (1 arg); `call(id)` hanya `repository.acknowledgeIncident(id)` (lokal + outbox).

- [ ] **Step 1: Ubah test** -> konstructor 1 arg; hapus fake remote; tetap assert outbox `incident.acknowledged` + status lokal. Tambah assert bahwa tidak ada akses ke remote (implicit).
- [ ] **Step 2: FAIL** (konstructor lama 2 arg).
- [ ] **Step 3: Ubah use case** jadi 1 arg + hapus remote call. Update `app.dart` (hapus `incidentRemoteDataSource` dari konstruktor ack).
- [ ] **Step 4: PASS.**
  Run: `flutter test test/features/incident/domain/usecases/acknowledge_incident_usecase_test.dart`
- [ ] **Step 5: Update ledger.**

Catatan: `IncidentRemoteDataSource.acknowledgeIncident` tetap ada (dipakai pull? tidak). Biarkan; tidak dipanggil dari ack lagi.

---

### Task 5: UI lampiran foto + tombol panggil darurat offline

**Files:**
- Create: `apps/mobile/lib/features/incident/presentation/widgets/incident_photo_section.dart`
- Create: `apps/mobile/lib/core/emergency/emergency_call_helper.dart`
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart`
- Modify: `apps/mobile/lib/features/incident/presentation/screens/urgent_inbox_screen.dart`
- Test: create `apps/mobile/test/features/incident/presentation/screens/incident_report_screen_test.dart` (extend), `apps/mobile/test/features/incident/presentation/widgets/incident_photo_section_test.dart`

**Interfaces:**
- Consumes: `TakeCheckpointPhotoUseCase` (`CapturedMedia{path,sha256,sizeBytes}`), `IncidentPhotoParams`, `Geolocator`, `url_launcher`.
- Produces:
  - `IncidentPhotoSection({required ValueChanged<List<IncidentPhotoParams>> onPhotosChanged, int maxPhotos = 3})`: tombol ambil foto (kamera back + kompresi ≤1MB + persist via `TakeCheckpointPhotoUseCase`), thumbnail, hapus. Terpakai di form.
  - `EmergencyCallHelper({String number = '110'})` dengan `showAndCall(BuildContext context)`: dialog konfirmasi (nomor + tombol `Panggil`/`Batal`), lalu `launch('tel:$number')`.
- Di `incident_report_screen`: bagian foto opsional + tombol darurat; teruskan `photos` ke `CreateIncidentParams`.
- Di `urgent_inbox_screen`: tombol `Panggil darurat` di appbar/action.

- [ ] **Step 1: Tulis test widget gagal.** `IncidentPhotoSection`: menambah foto menghasilkan `onPhotosChanged` dipanggil dengan `IncidentPhotoParams` (path/sha256/size valid) memakai `TakeCheckpointPhotoUseCase` dengan `mediaDirectory` fake + `Uint8List` fixture; hapus foto menghapus dari daftar. `EmergencyCallHelper`: dialog muncul, tombol `Panggil` memicu `url_launcher` (pakai `UrlLauncher` mock via `MockMethodChannel` atau injeksi fungsi).
- [ ] **Step 2: FAIL.**
- [ ] **Step 3: Implementasikan** `IncidentPhotoSection` + `EmergencyCallHelper`; sambungkan ke form insiden (bagian `Lampirkan foto` + tombol darurat) dan inbox urgent (tombol darurat).
- [ ] **Step 4: PASS + widget screen.**
  Run: `flutter test test/features/incident/`
- [ ] **Step 5: Update ledger.**

---

### Task 6: E2E integrasi insiden + foto, perbarui fake remote

**Files:**
- Modify: `apps/mobile/test/integration/phase2_integration_test.dart`
- (jika perlu) fake `IncidentRemoteDataSource`

**Interfaces:**
- Consumes: alur nyata repository/sync; `_FakeSyncRemote` sekarang punya `createMediaUpload/putMediaContent/completeMediaUpload/createIncident/acknowledgeIncident`.

- [ ] **Step 1: Tambah test alur "insiden dengan foto".** Buat insiden lokal dengan 1 foto (aset + outbox_upload), jalankan `syncAll()`; assert: media di-"unggah" (fake menyimpan), `createIncident` dipanggil dengan `media_ids` berisi id foto, `incident_id_map` terisi, outbox `incident.created` `synced`. Assert insiden TIDAK dikirim bila upload foto gagal terminal.
- [ ] **Step 2: Perbarui `_FakeSyncRemote`** untuk metode media baru + `createIncident`/`acknowledgeIncident`; sesuaikan test lama yang menyentuh media.
- [ ] **Step 3: PASS integrasi.**
  Run: `flutter test test/integration/phase2_integration_test.dart`
- [ ] **Step 4: SUITE PENUH + analyze.**
  Run: `flutter analyze` -> No issues; `flutter test` -> semua lulus (≥145 test lama + baru).
- [ ] **Step 5: Update ledger** (Task 6 + verifikasi penuh).

---

## Catatan eksekusi

- Urutan wajib: Task 1 (kontrak media) sebelum Task 3 (dispatcher butuh `processUploadsForOutbox`). Task 2 sebelum Task 3 (outbox_upload foto harus ada). Task 4 independen. Task 5 UI. Task 6 terakhir.
- Karena bukan git repo, "commit" = update `progress.md` + jalankan suite terpengaruh tiap task.
- Server sudah mendukung endpoint insiden/media; verifikasi kontrak lewat `apps/server` controller (bukti di spec). Backend tidak diubah pada batch ini (kecuali test server bila ada — tidak perlu).
