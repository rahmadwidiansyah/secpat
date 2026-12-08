# SDD ledger — plan: docs/superpowers/plans/2026-12-08-phase3-incident-lifecycle.md

Repo root BUKAN git. Ledger manual, tanpa `git commit`/worktree. Tiap task: TDD + jalankan suite terpengaruh, catat di sini.

## Pre-flight (konflik antar-task)
- Task 1 -> Task 3: Task 1 produce `createMediaUpload/putMediaContent/completeMediaUpload` + `MediaUploadCoordinator.processUploadsForOutbox(outboxId)`/`uploadsForOutbox(outboxId)`; Task 3 consume untuk incident create. Konsisten.
- Task 2 -> Task 3: Task 2 enqueue `outbox_uploads` untuk foto insiden (outboxId = outbox `incident.created`); Task 3 baca via `uploadsForOutbox`. Konsisten.
- Task 1 update 3 fake media; Task 3 tambah `createIncident`/`acknowledgeIncident` ke interface + fake (fase terpisah, tidak bentrok).
- Task 4 ubah `AcknowledgeIncidentUseCase` ctor 2->1 arg (app.dart + test-nya). Independen.
- Task 5 UI consume `TakeCheckpointPhotoUseCase` + `IncidentPhotoParams` (sudah ada). Independen.

## Task 1: complete
- Kontrak media selaras server: `createMediaUpload`/`putMediaContent`/`completeMediaUpload` + DTO `MediaUploadResult`/`MediaCompleteResult`. Tambah `createIncident`/`acknowledgeIncident` ke interface.
- Ruling: `MediaUploadCoordinator` tambah import `Value` (drift); mime tetap `image/jpeg`; role via `_resolveRole(eventType, attachmentType)`.
- Update 3 fake remote + test fake. Test baru `media_upload_coordinator_test` (4).
- `flutter test` penuh: 149 PASS (was 145). `flutter analyze`: bersih.

## Task 2: complete
- `IncidentRepositoryImpl` ctor: param named opsional `OutboxUploadsDao? outboxUploadsDao` (test lama tetap jalan).
- `incident.created` enqueue kini membuat `outbox_upload` (pending) per foto; `incident.urgent_broadcast` dihapus.
- `_addToOutbox` kini return id outbox (dipakai link outbox_upload).
- `app.dart`: injeksi `outboxUploadsDao: database.outboxUploadsDao`.
- Test: `create_incident_usecase_test` 5 PASS (termasuk "hanya incident.created" + "foto insiden enqueue outbox_upload"). Suite incident 18 PASS, analyze bersih.

## Task 3: complete
- `SyncRepositoryImpl`: param named opsional `IncidentsDao? incidentsDao`; cabang baru `incident.created`/`incident.acknowledged`/`incident.urgent_broadcast` sebelum fallback `UNSUPPORTED_EVENT_TYPE`.
- `incident.created`: dedup via `incident_id_map`; foto diproses `MediaUploadCoordinator.processUploadsForOutbox` + `uploadsForOutbox`; masih pending/failed -> `markRetry('INCIDENT_MEDIA_PENDING')`; selesai -> `createIncident(payload, mediaIds)` -> simpan map. 4xx (bukan 401) -> `markRejected('INCIDENT_CREATE: HTTP_$status')`.
- `incident.acknowledged`: resolve server id = map, bila null cek `incidentsDao.getIncident(localId).receivedAtServer != null` -> pakai id lokal, bila masih null -> `markRetry('WAITING_INCIDENT_CREATE')`. 4xx -> `markRejected`.
- `incident.urgent_broadcast` -> `markSynced` (drain no-op).
- `app.dart`: `SyncRepositoryImpl(... incidentsDao: database.incidentsDao)`.
- Test baru `sync_repository_incident_test.dart` (11 kasus) PASS; suite sync 34 PASS; analyze bersih.

## Task 4: complete
- `AcknowledgeIncidentUseCase` ctor 2->1 arg (hanya `IncidentRepository`); remote call langsung dihapus. Ack = update lokal + enqueue `incident.acknowledged` outbox; kirim via dispatcher REST (Task 3).
- `IncidentRemoteDataSource.acknowledgeIncident` dibiarkan (tak dipanggil lagi dari usecase; masih dipakai pull flow lain bila perlu).
- `app.dart`: `AcknowledgeIncidentUseCase(incidentRepository)`.
- Test: `acknowledge_incident_usecase_test` 3 PASS. Integration `phase2_integration_test`: hapus assert `incidentRemote.acknowledgedIds` (fake tak lagi dipanggil ack); ctor usecase 1 arg. 6 PASS.
- analyze bersih.

## Task 5: complete
- Widget baru `IncidentPhotoSection` (`lib/features/incident/presentation/widgets/incident_photo_section.dart`): tombol "Ambil Foto", thumbnail `Image.file`, tombol hapus; persist foto via `TakeCheckpointPhotoUseCase` (EXIF GPS + SHA-256); `maxPhotos` default 3, nonaktif saat penuh. `capturePhoto`/`getGps`/`takePhoto` injectable (default layar kamera `_IncidentCameraCaptureScreen` + `Geolocator`).
- `EmergencyCallHelper` baru (`lib/core/emergency/emergency_call_helper.dart`): dialog konfirmasi `Panggil`/`Batal` -> `launch('tel:$number')`; nomor default `110`, override `String.fromEnvironment('SECPAT_EMERGENCY_NUMBER')`; fungsi `launch` injectable.
- Sambung ke form: `IncidentReportScreen` tambah `IncidentPhotoSection` ("Lampirkan Foto") + tombol `Panggil darurat`; `photos` kini masuk `CreateIncidentParams`. `UrgentInboxScreen` tambah header + tombol `Panggil darurat`.
- TDD: test widget `incident_photo_section_test` (5) ditulis gagal dulu (file widget belum ada) lalu diimplementasi. Widget test dijaga in-memory via `_FakeTakePhoto` (fake `TakeCheckpointPhotoUseCase`) agar tak deadlock fake-async dengan I/O file asli.
- Suite `test/features/incident/` + `test/integration/`: 28 PASS. `flutter analyze` bersih.

## Task 6: complete
- E2E baru di `phase2_integration_test`: "insiden dengan foto: media terunggah lalu create dikirim dengan media_ids" dan "insiden dengan foto gagal terminal: create ditahan, tetap pending".
- Wiring harness: `IncidentRepositoryImpl` injeksi `outboxUploadsDao: db.outboxUploadsDao`; `SyncRepositoryImpl` injeksi `incidentsDao: db.incidentsDao`.
- `_FakeSyncRemote`: flag `mediaFail4xx` (422 saat `createMediaUpload`) utk skenario gagal terminal; `dio` import utk `DioException`.
- Verifikasi: `incidentCreateCalls`=1, `mediaAssets.serverMediaId` terisi, outbox `incident.created` = `synced`, `incident_id_map` berisi id lokal. Skala gagal: `incidentCreateCalls`=0, outbox tetap `pending`, `lastError` = `INCIDENT_MEDIA_PENDING`, `outbox_uploads` = `failed`.
- Suite penuh `flutter test`: 168 PASS (was 149). `flutter analyze`: No issues found.
