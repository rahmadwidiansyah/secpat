# Desain Phase 3 (bagian 2): Siklus hidup insiden offline-first

Tanggal: 2026-12-08
Status: menunggu persetujuan
Opsi yang dipilih: A (outbox action dispatcher) — keputusan pengguna. FCM ditunda.

## Niat dan alasan

Menuntaskan Phase 3 yang belum selesai agar laporan insiden yang dibuat
lokal benar-benar sampai ke server, foto insiden terunggah, acknowledge
offline dapat dikirim, dan ada tombol panggil darurat yang bekerja tanpa
koneksi. FCM ditunda karena tidak ada kredensial Firebase; antarmuka
pengirim push di server tetap disiapkan dengan status jujur, namun bukan
bagian pekerjaan ini.

## Cakupan (goals)

1. Sinkronisasi insiden lewat outbox: `incident.created` dan
   `incident.acknowledged` diproses `SyncRepositoryImpl` sebagai panggilan
   REST, bukan event batch `/sync` yang ditolak server.
2. Peta ID `local incident id -> server incident id` agar acknowledge
   offline memakai ID server.
3. Unggah foto insiden mengikuti kontrak media server nyata
   (create / PUT content / complete), lalu `media_ids` dikirim saat create.
4. Tombol panggil darurat offline (tel.) di layar inbox urgent dan form
   insiden, dengan nomor yang dapat dikonfigurasi.
5. Test TDD: tulis gagal dulu, lalu implementasi; seluruh suite tetap lulus.

## Non-goals / anti-goals

- Tidak mengaktifkan `firebase_messaging`; tidak menambah `google-services.json`.
- Tidak mengubah kontrak `/sync` server atau menambah dukungan insiden di
  `EventIngestionService`.
- Tidak membangun dashboard rekap / overview (fase terpisah).
- Tidak menyentuh Phase 4 (biometrik) dan Phase 5.

## Temuan yang menentukan desain

- Server tidak menerima `incident.created` / `incident.acknowledged` lewat
  `/sync`; `EventIngestionService` hanya memproses event terkait
  `patrol_session_id`.
- Endpoint REST insiden: `POST /api/v1/incidents` dan
  `POST /api/v1/incidents/{id}/acknowledge`.
- Server membuat ID insiden sendiri; tidak ada param `idempotency_key` di
  store. Maka mobile menyimpan peta `local->server` di `sync_state`
  (`incident_id_map`), sama pola `duty_id_map`/`patrol_id_map`.
- Media server per-item: `POST /media/upload-sessions` (media_id boleh
  dikirimi dari klien sehingga ID lokal = ID server) ->
  `PUT /media/{id}/content?media_role=...` -> `POST /media/{id}/complete`.
  `MEDIA_ROLES` server: `checkpoint_photo`, `random_selfie`,
  `incident_photo`, `resolution_photo`. `MIME_WHITELIST`:
  `image/jpeg`, `image/png`, `application/pdf`.
- Kontrak media mobile saat ini (batch `upload_session_id` +
  `upload_urls`) tidak sesuai server; harus diselaraskan. Ini memperbaiki
  jalur foto patroli sekaligus.
- `IncidentRepositoryImpl.createIncident` belum men-enqueue
  `outbox_uploads` untuk foto, dan masih membuat `incident.urgent_broadcast`
  berdasarkan `params.priorityId == 'priority-urgent'` (selalu false,
  priorityId adalah UUID). Sebaran urgent diurus server saat create.

## Pendekatan yang dipertimbangkan

- A (dipilih): dispatcher aksi outbox di mobile; satu jalur tulis
  offline-first; mesin retry yang sudah ada; tanpa ubah kontrak `/sync`.
- B: dukung event insiden di `/sync` server; harus membongkar prasyarat
  `patrol_session_id`, berisiko ke invarian patroli; ditolak.
- C: panggil remote langsung saat online + outbox hanya saat gagal;
  dua jalur, konsisten offline lebih sulit; ditolak.

## Keputusan pembangun (perencana boleh menilai wajar)

- Nomor darurat default `110`, konstanta yang dapat di-override
  `String.fromEnvironment('SECPAT_EMERGENCY_NUMBER')`. Ini keputusan saya.
- `mime_type` foto memakai `image/jpeg` (pipeline kompresi keluaran JPEG),
  tanpa migrasi skema. Jika file bukan JPEG, tetap pakai ekstensi/byte.
- `media_role` diturunkan dari jenis event pemilik: `incident.created` ->
  `incident_photo`; patroli checkpoint foto -> `checkpoint_photo`;
  selfie -> `random_selfie`. Tanpa migrasi skema.
- Metode create/acknowledge insiden ditambahkan ke `SyncRemoteDataSource`
  agar mesin sinkron mandiri; `IncidentRemoteDataSource.createIncident`
  yang lama dibiarkan (tidak dipanggil) untuk create online bila perlu.
- Alur insiden: proses outbox_uploads foto terkait lebih dulu, pastikan
  `serverMediaId` terisi, lalu create dengan `media_ids`.

## Detail teknis

### 1. Kontrak media (selaraskan dengan server)

File: `lib/features/sync/data/datasources/sync_remote_datasource.dart`

- Ganti bentuk `MediaUploadSessionResponse` menjadi per-item:
  `mediaId`, `uploadPath` (mis. `/api/v1/media/{id}/content`),
  `method`.
- Ganti `MediaUploadCompleteResponse` menjadi `mediaId`,
  `serverMediaId`, `status`.
- `createUploadSession({required String mediaAssetId,
  required String mediaRole, required String mimeType,
  required int sizeBytes, required String sha256, String? ownerEventId,
  Map<String,dynamic>? gps, DateTime? capturedAtDevice})` ->
  `POST /api/v1/media/upload-sessions` dengan `media_id: mediaAssetId`.
- `uploadMediaContent({required String mediaPath,
  required List<int> bytes, required String mediaRole,
  required String sha256, required int sizeBytes})` ->
  `PUT mediaPath?media_role=...` lewat `ApiClient.put` (auth+CSRF).
- `completeUploadSession({required String mediaAssetId})` ->
  `POST /api/v1/media/{id}/complete`.

File: `lib/features/sync/data/repositories/media_upload_coordinator.dart`

- Buang prasyarat `patrol_session_id`. Tentukan `media_role` dari event
  pemilik dan `attachment_type` aset (helper di atas). Ambil `mime_type`
  (default `image/jpeg`), `size_bytes`, `sha256` dari aset.
- Urutan per item: create -> markUploading -> PUT content -> complete ->
  simpan `serverMediaId` ke aset + outbox_upload `completed`.
- Gagal = retryable (backoff), bukan langsung `failed` kecuali
  `FILE_NOT_FOUND` / `MEDIA_ASSET_NOT_FOUND` / `FILE_SIZE_MISMATCH`.

### 2. Enqueue foto insiden

File: `lib/features/incident/data/repositories/incident_repository_impl.dart`

- Saat `createIncident` dengan foto, enqueue `outbox_uploads` per aset
  dengan `outboxId` = ID outbox `incident.created` (meniru
  `patrol_repository_impl._enqueueMediaUpload`).
- Hapus enqueue `incident.urgent_broadcast`; sebaran urgent urusan server.
- Simpan `photo_media_asset_ids` di payload `incident.created` untuk
  referensi `media_ids`.

### 3. Dispatcher insiden di mesin sinkron

File: `lib/features/sync/data/repositories/sync_repository_impl.dart`

- Tambah set `_supportedIncidentCreateEvents = {'incident.created'}`,
  `_supportedIncidentAckEvents = {'incident.acknowledged'}`.
- `incident.created`: baca `incident_id_map`. Jika sudah terpetakan ->
  `markSynced`. Jika belum: proses outbox_uploads foto terkait; kumpulkan
  `media_ids`. Jika masih ada foto `serverMediaId`-nya belum terisi
  (pending atau failed terminal), `markRetry('INCIDENT_MEDIA_PENDING')`
  (tetap pending, tidak reject, tidak create). Setelah semua foto
  terunggah -> panggil `createIncident(payload, mediaIds)`, simpan
  `incident_id_map[local]=server`, `markSynced`. Gagal jaringan =
  `markRetry` (jangan reject); 4xx = `markRejected` kecuali 401 -> retry.
- `incident.acknowledged`: selesaikan ID server (urutan di "Keputusan
  tambahan": map, lalu `receivedAtServer != null` -> ID lokal, selain itu
  `WAITING_INCIDENT_CREATE`). Bila terselesaikan -> `acknowledgeIncident`
  dengan `markSynced`; gagal 4xx -> `markRejected`, 401 -> `markRetry`.
- `incident.urgent_broadcast`: `markSynced` sebagai no-op untuk menguras
  entri lama (jika ada).
- Urutan dalam `syncAll`: push (termasuk insiden) -> media upload ->
  pull -> urgent pull, sesuai pola yang ada.

### 4. Tombol panggil darurat offline

File: `lib/features/incident/presentation/screens/urgent_inbox_screen.dart`
dan `incident_report_screen.dart`

- Tambah tombol `Panggil darurat` yang menampilkan dialog konfirmasi
  (nomor + aksi). Saat dikonfirmasi, buka `url_launcher` ke
  `tel:<nomor>`. Nomor dari konstanta (default 110, override env).
- Tampilkan juga saat offline; tidak bergantung jaringan.
- Buat util kecil `EmergencyCallHelper` agar nomor terpusat.

### 5. UI lampiran foto insiden

File: `lib/features/incident/presentation/screens/incident_report_screen.dart`

- Tambah bagian `Lampirkan foto` (opsional, beberapa lembar). Ambil lewat
  jalur kamera + kompresi yang sudah dipakai patroli
  (`camera_compress_screen`), hitung `SHA-256`, simpan ke direktori
  internal, ambil GPS dari EXIF, ukuran `fileSize`.
- Kumpulkan menjadi `List<IncidentPhotoParams>` dan teruskan ke
  `CreateIncidentParams.photos` saat kirim.
- Maksimal 3 foto (batas yang wajar); validasi sederhana.

### 6. FCM (DITUNDA, out of scope batch ini)

Keputusan pengguna: FCM ditunda. Tidak ada perubahan di
`DispatchUrgentIncidentPush`, tidak ada `PushSender`, tidak ada migrasi
`notification_status`. Fallback pull urgent tetap menjadi jalur notifikasi.
Antarmuka FCM dirancang terpisah setelah kredensial Firebase tersedia.

## Keputusan tambahan (dari builder check, ditetapkan pembangun)

- **Resolusi ID server untuk acknowledge** (cabang
  `incident.acknowledged`): urutannya
  (a) `incident_id_map[local]` bila ada; (b) bila tidak dan baris lokal
  insiden punya `receivedAtServer != null` (insiden datang dari server /
  inbox urgent ter-pull, ID lokal sudah adalah ID server), pakai ID lokal
  sebagai ID server; (c) selain itu `markRetry('WAITING_INCIDENT_CREATE')`
  (tetap pending, tidak reject). Ini membuat ack dari inbox urgent
  (insiden server-side) ikut tersinkron.
- **`AcknowledgeIncidentUseCase`**: buang pemanggilan remote langsung
  `acknowledgeIncident`; ack = update lokal + enqueue outbox
  (`incident.acknowledged`) saja. Test lama yang asserting
  `incidentRemote.acknowledgedIds` diperbarui.
- **Foto gagal terminal**: insiden **tetap pending** selama masih ada foto
  tempelan yang `serverMediaId`-nya belum terisi (status pending atau
  failed terminal). Foto gagal terminal ditandai jelas di UI, dan user
  dapat menghapusnya dari insiden (menjatuhkannnya dari himpunan media)
  atau mengulang; insiden baru dikirim setelah semua foto terunggah
  atau foto gagal sengaja dihapus. Tidak ada create dengan bukti
  berkurang secara diam-diam. `outbox_uploads` gagal terminal tetap bisa
  di-retry bila filenya pulih.
- **4xx REST insiden**: `markRejected` (final) untuk 4xx, kecuali 401
  (`markRetry`, token refresh). Hanya diterapkan di cabang insiden;
  cabang duty/patroli dibiarkan apa adanya agar tidak regresi.

## Test (TDD)

- `test/features/sync/...` : dispatcher insiden (create lalu ack, ack
  menunggu create, retry saat offline, peta ID, media sebelum create).
- `test/features/incident/...` : createIncident meng-enqueue outbox
  uploads foto; tidak lagi membuat `incident.urgent_broadcast`.
- Media coordinator: create/PUT/complete per item dengan fake remote;
  gagal jaringan -> retryable.
- UI: tombol darurat memicu dialog + `url_launcher`; form foto menambah
  `IncidentPhotoParams`.
- `test/integration/phase2_integration_test.dart` : perbarui
  `_FakeSyncRemote`/`_FakeIncidentRemote` sesuai kontrak media baru;
  tambah alur insiden dengan foto sampai `media_ids` terisi.
- Server: unit test `PushSender` + job FCM placeholder (status jujur).

## Verifikasi

- `flutter analyze` bersih; `flutter test` seluruhnya lulus (target:
  semua hijau, tidak ada regresi dari 145 test saat ini).
- Alur E2E insiden diverifikasi dengan fake remote + SQLite nyata.
- Kontrak media cocok dengan `apps/server` (bukti: bentuk request/
  response sesuai `MediaController`).

## Yang ditinggalkan ke pembangun

- Rincian penamaan DTO dan helper.
- Batas jumlah foto (default 3) dan teks dialog.
- Pola backoff media mengikuti outbox_uploads yang ada.
