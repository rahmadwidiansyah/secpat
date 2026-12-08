# Security Patrol Management System
## 03 — Protokol Sinkronisasi Offline-First

**Dokumen:** `03_SYNC_PROTOCOL_SPECIFICATION.md`  
**Versi:** 1.0  
**Status:** Draft teknis untuk review dan API contract  
**Ruang lingkup:** Bootstrap, offline lease, push event, pull perubahan, upload media, konflik, retry, urgent incident, keamanan, dan pengujian.

---

## 1. Tujuan dan prinsip

Aplikasi Flutter harus dapat menjalankan fungsi inti patroli tanpa koneksi internet. Koneksi yang tersedia dipakai untuk mengirimkan aktivitas ke backend dan mengambil perubahan baru.

Prinsip protokol:

1. **Local write first:** tindakan pengguna disimpan ke Drift sebelum UI menyatakan berhasil.
2. **At-least-once delivery:** client boleh mengirim ulang sampai mendapat acknowledgement. Server memastikan efek bisnis tidak diduplikasi melalui idempotency.
3. **Server-authoritative configuration:** jadwal, rute, checkpoint dan status final incident berasal dari server, tetapi sesi patroli yang telah mulai menyimpan snapshot lokal.
4. **Independent media upload:** event dan metadata laporan tidak menunggu foto selesai di-upload.
5. **Urgent data priority:** metadata urgent dan inbox incident diprioritaskan dibanding media besar.
6. **Eventual consistency:** perangkat yang lama offline akhirnya menyamakan data ketika kembali online, selama lease dan kebijakan keamanan mengizinkan.
7. **No silent data loss:** event gagal/ditolak tetap ada di perangkat sampai diselesaikan atau diekspor sesuai prosedur.

---

## 2. Komponen sinkronisasi

### 2.1 Flutter client

- Drift database.
- Outbox event.
- Media upload queue.
- Sync coordinator/single-flight lock.
- Connectivity observer.
- WorkManager worker.
- Local notification/inbox.
- Offline lease verifier.

### 2.2 Laravel server

- Authentication dan device validation.
- Bootstrap endpoint.
- Event ingestion endpoint.
- Idempotency receipt.
- Business validation/projection.
- Media upload authorization dan completion.
- Change feed untuk pull.
- Incident recipient snapshot dan FCM dispatch.

### 2.3 Transport

- HTTPS REST API `/api/v1`.
- JSON untuk metadata dan event.
- Direct-to-object-storage upload menggunakan signed URL bila object storage mendukung.
- FCM hanya sebagai sinyal/notifikasi; bukan sumber kebenaran data.

---

## 3. Siklus pertama: login, device registration, bootstrap

### 3.1 Login online

1. Satpam memasukkan kredensial.
2. Server memvalidasi akun.
3. Perangkat didaftarkan atau diverifikasi.
4. Server memberikan token API dan offline lease.
5. Client meminta bootstrap.
6. Client menyimpan master data, jadwal, route, checkpoint, public QR keys dan cursor awal.
7. Client mengaktifkan mode operasional.

### 3.2 Offline lease

Offline lease adalah izin terbatas yang ditandatangani server agar aplikasi dapat memvalidasi sesi lokal ketika jaringan terputus.

Isi konseptual:

```json
{
  "lease_id": "uuid",
  "user_id": "uuid",
  "device_id": "uuid",
  "installation_id": "uuid",
  "issued_at": "2026-12-06T08:00:00Z",
  "expires_at": "2026-12-07T08:00:00Z",
  "scopes": [
    "read:cached_schedule",
    "start:duty_session",
    "create:patrol_event",
    "create:incident",
    "capture:evidence"
  ],
  "signature": "server-signature"
}
```

Ketentuan:

- Lease terikat pada user, device, installation, expiry dan scope.
- Lease tidak sama dengan access token API.
- Private signing key hanya di server; aplikasi membawa public key untuk verifikasi.
- Durasi 24 jam adalah nilai awal yang diusulkan, bukan ketentuan final.
- Ketika offline lease kedaluwarsa, aplikasi boleh menampilkan data lokal dan mempertahankan event yang sudah tercatat, tetapi harus membatasi tindakan baru yang memerlukan otorisasi baru.
- Pencabutan perangkat baru diketahui saat perangkat online; risiko ini dibatasi dengan lease yang pendek dan pemeriksaan revocation saat koneksi kembali.

### 3.3 Bootstrap endpoint

`GET /api/v1/bootstrap`

Response memuat:

- profil user dan role;
- device identity dan offline lease;
- jadwal/assignment relevan dalam rentang konfigurasi;
- shifts;
- buildings/zones/checkpoints;
- active routes beserta route version dan route checkpoint;
- public QR keys dan masa berlaku;
- incident categories dan priority labels;
- konfigurasi selfie random/checkpoint evidence;
- `initial_change_cursor`.

Bootstrap harus mengirim data minimum yang dibutuhkan perangkat, bukan seluruh riwayat server.

---

## 4. Push protocol — event dari perangkat ke server

### 4.1 Endpoint

`POST /api/v1/sync/push`

Header:

```http
Authorization: Bearer <mobile-access-token>
Content-Type: application/json
Idempotency-Key: <sync_batch_id>
```

Body:

```json
{
  "sync_batch_id": "uuid",
  "device_id": "uuid",
  "installation_id": "uuid",
  "client_version": "1.0.0",
  "events": [
    {
      "event_id": "uuid",
      "event_type": "patrol.checkpoint_scanned",
      "schema_version": 1,
      "local_sequence": 102,
      "occurred_at": "2026-12-06T08:30:00+07:00",
      "recorded_at_device": "2026-12-06T08:30:01+07:00",
      "context": {
        "duty_session_id": "uuid",
        "patrol_session_id": "uuid",
        "checkpoint_id": "uuid"
      },
      "data": {},
      "payload_hash": "sha256"
    }
  ]
}
```

### 4.2 Batch policy

Nilai awal yang diusulkan:

- Maksimum 50–100 event per batch.
- Maksimum payload JSON 1 MB per request.
- Media tidak boleh dikirim di dalam JSON event.
- Event diprioritaskan menurut dependency dan waktu lokal, tetapi urgent incident metadata boleh didahulukan setelah dependency minimal tersedia.
- Client menggunakan single-flight sync agar tidak ada dua push batch yang saling balapan untuk instalasi yang sama.

Limit final perlu disesuaikan melalui load test dan kondisi jaringan.

### 4.3 Response per event

```json
{
  "sync_batch_id": "uuid",
  "server_time": "2026-12-06T01:30:05Z",
  "results": [
    {
      "event_id": "uuid",
      "status": "accepted",
      "server_received_at": "2026-12-06T01:30:05Z",
      "server_change_id": 9012
    },
    {
      "event_id": "uuid-2",
      "status": "duplicate",
      "original_server_received_at": "2026-12-06T01:29:00Z"
    },
    {
      "event_id": "uuid-3",
      "status": "rejected",
      "error_code": "FIXED_ROUTE_ORDER_VIOLATION",
      "retryable": false
    }
  ],
  "next_pull_cursor": 9012
}
```

Status:

- `accepted`: event tervalidasi dan diproses.
- `duplicate`: event ID dan payload hash sama pernah diterima; client dapat menandai synced.
- `rejected`: event ditolak; client menyimpan event dan pesan error untuk tindakan/review.
- `retryable_error`: server tidak dapat memproses sementara; client retry sesuai backoff.

Server harus memproses setiap event secara transaksional: receipt, insert event dan update projection harus konsisten. Untuk menghindari satu event invalid menggagalkan seluruh batch, response harus dapat melaporkan hasil per event.

### 4.4 Idempotency

- `event_id` menjadi kunci idempotensi utama.
- `sync_batch_id` mencegah pemrosesan batch yang sama secara berulang, tetapi tidak menggantikan idempotency event.
- Jika event ID sama dan hash sama: `duplicate`.
- Jika event ID sama tetapi hash berbeda: tolak sebagai `EVENT_ID_PAYLOAD_MISMATCH` dan tandai perangkat untuk review.
- Jika `(device_id, local_sequence)` sudah dipakai event lain: tolak sebagai `INVALID_SEQUENCE`.

---

## 5. Pull protocol — perubahan dari server ke perangkat

### 5.1 Endpoint

`GET /api/v1/sync/pull?cursor=9012&limit=200`

Response:

```json
{
  "from_cursor": 9012,
  "next_cursor": 9030,
  "has_more": false,
  "server_time": "2026-12-06T01:31:00Z",
  "changes": [
    {
      "change_id": 9013,
      "entity_type": "incident",
      "entity_id": "uuid",
      "operation": "upsert",
      "payload": {
        "id": "uuid",
        "title": "Pintu belakang terbuka",
        "priority": "urgent",
        "status": "submitted"
      }
    }
  ]
}
```

### 5.2 Cursor rules

- Cursor hanya meningkat.
- Client menyimpan cursor setelah semua change dalam halaman berhasil diterapkan dalam transaksi lokal.
- Jika proses aplikasi crash sebelum commit, cursor tidak boleh meningkat.
- Jika server mengembalikan `has_more = true`, client meminta halaman berikutnya.
- Untuk cursor yang terlalu lama atau tidak lagi tersedia, server mengembalikan `CURSOR_EXPIRED`; client melakukan bootstrap/resync penuh pada domain yang relevan.

### 5.3 Jenis data yang dipull

- Jadwal dan assignment baru/perubahan.
- Route dan checkpoint configuration.
- QR public key rotation.
- Incident urgent aktif dan recipient acknowledgement state.
- Perubahan status incident yang dapat dilihat satpam.
- Pengumuman operasional jika modul tersebut ditambahkan.

Jangan mengirim seluruh data pengguna lain atau data supervisor yang tidak diperlukan.

### 5.4 Tombstone

Jika data master dihapus/nonaktifkan, server mengirim `operation: delete` atau payload status nonaktif. Mobile tidak langsung hard-delete data yang sedang dirujuk sesi aktif. Simpan tombstone atau status archived sampai sesi selesai dan histori aman.

---

## 6. Media upload protocol

Media tidak ikut dalam request JSON event karena ukuran file dan retry-nya berbeda.

### 6.1 Tahapan upload

1. Flutter menyimpan file final ke storage privat.
2. Flutter menghitung `sha256`, ukuran, MIME type dan metadata capture.
3. Event `evidence.captured` disimpan lokal.
4. Client meminta upload authorization.
5. Server memvalidasi user/device dan membuat upload session.
6. Client mengupload file ke object storage atau endpoint media.
7. Client memanggil completion endpoint.
8. Server memverifikasi ukuran dan hash.
9. Server menandai media `uploaded` dan membuat sync change.
10. Client menerima acknowledgement dan dapat menerapkan kebijakan penghapusan file lokal.

### 6.2 Endpoint

`POST /api/v1/media/upload-sessions`

Request:

```json
{
  "media_id": "uuid",
  "owner_event_id": "uuid",
  "media_role": "checkpoint_photo",
  "mime_type": "image/jpeg",
  "size_bytes": 345678,
  "sha256": "64-character-hex",
  "captured_at_device": "2026-12-06T08:30:00+07:00",
  "gps": {
    "latitude": -6.0000000,
    "longitude": 110.0000000,
    "accuracy_meters": 8.5
  }
}
```

Response dapat berisi `upload_id`, `upload_url`, expiry dan headers yang diwajibkan.

`POST /api/v1/media/{upload_id}/complete`

Request:

```json
{
  "media_id": "uuid",
  "sha256": "64-character-hex",
  "size_bytes": 345678
}
```

Response:

```json
{
  "media_id": "uuid",
  "status": "uploaded",
  "server_verified_sha256": "64-character-hex",
  "uploaded_at": "2026-12-06T01:40:00Z"
}
```

### 6.3 Media retry

- Media upload memiliki antrean dan status sendiri.
- Retry upload tidak membuat event baru.
- Gunakan `media_id` yang sama.
- Jika file lokal berubah dan hash berbeda, buat media ID baru dan tandai item lama sebagai superseded/rejected sesuai kasus.
- Upload chunk/multipart hanya diperlukan jika ukuran dan kualitas jaringan mengharuskannya; mulai dengan upload sederhana yang mendukung retry.
- File tidak dihapus dari lokal sampai server menyatakan complete.

### 6.4 Prioritas media

1. Lampiran incident urgent.
2. Bukti incident non-urgent.
3. Foto checkpoint yang diwajibkan.
4. Selfie acak.
5. Bukti tambahan.

Namun metadata event incident urgent harus dipush terlebih dahulu; server dapat menampilkan laporan dengan badge `evidence_pending` sebelum file selesai diupload.

---

## 7. Urutan dan prioritas sync

Rekomendasi urutan operasional:

1. Validasi token, device dan offline lease.
2. Push duty session start/end yang diperlukan agar status shift terbarui.
3. Push patrol session start dan event checkpoint.
4. Push metadata incident, terutama priority urgent.
5. Pull urgent incident/inbox dan konfigurasi penting.
6. Upload media prioritas tinggi.
7. Push event non-urgent yang tersisa.
8. Pull perubahan status dan acknowledgement.
9. Simpan cursor dan sync timestamp.

Urutan dapat berubah jika ada dependency. Misalnya event checkpoint tidak boleh diproses sebelum patrol session ID terdaftar, kecuali server menerima seluruh dependency dalam batch dan memprosesnya berurutan.

### 7.1 Single-flight coordinator

Dalam satu instalasi hanya satu proses sync utama boleh aktif. Worker manual, app resume, dan connectivity listener harus memanggil coordinator yang sama. Jika sync sedang berjalan, pemanggilan berikutnya cukup menandai `sync_requested_again`.

---

## 8. Conflict resolution

| Konflik | Keputusan |
|---|---|
| Event diterima ulang | Idempotent duplicate; tidak membuat data baru |
| Event ID sama, payload berubah | Reject dan tandai security/data conflict |
| Dua duty session aktif | Server mempertahankan state valid yang pertama; konflik berikutnya masuk review, jangan dibuang |
| Rute berubah saat offline | Sesi berjalan memakai route snapshot lama |
| Jadwal dibatalkan ketika HP offline | Event historis tetap disimpan; server menandai assignment conflict dan supervisor review |
| Checkpoint dinonaktifkan saat HP offline | Sesi yang sudah dimulai tetap dapat dievaluasi terhadap snapshot; sesi baru tidak boleh memulai dengan master lama setelah cache invalid |
| Incident priority diubah supervisor | Server state menjadi authoritative; mobile menampilkan perubahan dan history |
| Incident urgent dibaca offline | Simpan acknowledgement lokal, push ketika online; UI menandai `pending_sync` |
| Foto gagal upload | Event tetap ada, media retry terpisah |
| Cursor sudah expired | Bootstrap/resync domain terkait |
| Jam HP salah | Simpan device time dan server receive time terpisah; tandai anomali |
| Perangkat dicabut ketika offline | Client baru mengetahui saat online; lease expiry membatasi jangka waktu operasi offline |

Tidak semua konflik dapat diselesaikan otomatis. Jangan memakai prinsip "last write wins" untuk patrol event, incident priority, acknowledgement, dan audit.

---

## 9. Offline urgent incident dan FCM

### 9.1 Saat laporan dibuat online

1. Satpam membuat laporan lokal.
2. Client push metadata laporan secepatnya.
3. Server menyimpan incident dalam transaksi.
4. Jika priority `urgent`, server mengambil seluruh duty session aktif.
5. Server membuat snapshot `incident_recipients`.
6. Server menaruh pekerjaan FCM ke queue.
7. Push notification dikirim kepada device token yang valid.
8. Aplikasi penerima membuka detail incident melalui ID dan mengambil data resmi dari API.
9. Acknowledgement dicatat sebagai event terpisah.

### 9.2 Saat laporan dibuat offline

- Laporan tersimpan lokal dengan ID tetap.
- UI harus menyebut `Belum terkirim` atau `Menunggu koneksi`, bukan mengklaim semua satpam telah diberi tahu.
- Begitu online, metadata incident mendapat prioritas push.
- Server membentuk recipient snapshot berdasarkan duty session yang aktif pada saat laporan diterima server. Jika kebutuhan bisnis mengharuskan penerima berdasarkan waktu kejadian di perangkat, kebijakan itu perlu ditetapkan terpisah karena server tidak dapat memastikan status shift historis yang belum tersinkron.

### 9.3 Satpam penerima offline

- Recipient row tetap dibuat server jika duty session penerima telah diketahui aktif.
- FCM mungkin tidak sampai saat offline.
- Ketika online, aplikasi melakukan urgent inbox pull sebelum media sync.
- Acknowledgement menandakan petugas membuka/mengonfirmasi laporan, bukan sekadar menerima push.

### 9.4 FCM bukan sumber kebenaran

FCM berfungsi sebagai wake-up/notification transport. Sumber status tetap endpoint incident inbox dan database server. Simpan status send attempt, delivery result yang tersedia dari FCM, `seen_in_app`, dan `acknowledged_at` secara terpisah.

---

## 10. Retry, backoff, dan error classes

### 10.1 Kelas error

| Kelas | Contoh | Perilaku |
|---|---|---|
| Network/transient | Timeout, DNS, 502, 503 | Retry |
| Rate limited | 429 | Hormati `Retry-After` |
| Auth refreshable | Access token expired | Refresh token jika tersedia; jika tidak, minta login |
| Device revoked | `DEVICE_REVOKED` | Stop push; simpan data lokal dan tampilkan instruksi |
| Lease expired | `OFFLINE_LEASE_EXPIRED` | Batasi tindakan baru, simpan data yang ada |
| Validation permanent | Payload invalid, route violation | Jangan retry otomatis tanpa perubahan/review |
| Media transient | Upload timeout | Retry file yang sama |
| Media integrity | Hash mismatch | Karantina file dan buat alert |

### 10.2 Backoff

Gunakan exponential backoff dengan jitter, misalnya:

- 1 menit
- 2 menit
- 5 menit
- 15 menit
- 30 menit
- maksimum interval 2–6 jam untuk error berulang

Angka di atas konfigurasi awal, bukan nilai wajib. Untuk urgent metadata, gunakan jalur prioritas dan retry lebih cepat selama perangkat aktif serta ada koneksi.

### 10.3 Batas retry

Jangan menghapus item outbox setelah sejumlah percobaan. Setelah ambang tertentu, pindahkan status ke `needs_attention` dan tampilkan ke pengguna/supervisor. Data tetap tersimpan sampai tindakan penyelesaian.

---

## 11. WorkManager dan pemicu sync

Sync harus dipicu oleh beberapa cara:

1. Aplikasi selesai login/bootstrap.
2. Aplikasi dibuka atau kembali foreground.
3. Pengguna menyelesaikan patroli atau membuat incident.
4. Connectivity observer mendeteksi jaringan kembali.
5. WorkManager menjalankan unique periodic/one-time work saat constraint terpenuhi.
6. Push notification dapat memicu refresh inbox, tetapi jangan mengandalkan FCM sebagai satu-satunya pemicu.

Ketentuan Android:

- Gunakan network constraint.
- Gunakan unique work agar tidak ada pekerjaan ganda.
- Worker harus idempotent dan aman dihentikan OS.
- Jangan mengandalkan timer background yang harus berjalan tepat pada menit tertentu.
- Untuk operasi upload besar, pertimbangkan foreground service hanya jika memang sesuai aturan Android dan user mengetahui prosesnya.

---

## 12. Keamanan protokol

- HTTPS wajib.
- Token API disimpan di secure storage.
- Offline lease bertanda tangan server.
- Semua endpoint memvalidasi user dan device.
- Authorization dilakukan server-side; data lokal tidak memberi hak akses server.
- Batasi ukuran batch, ukuran foto, MIME type dan jumlah request.
- Validasi image content di server, bukan hanya extension/MIME dari client.
- Upload memakai signed URL berumur pendek atau endpoint terautorisasi.
- Signed URL jangan ditulis ke log.
- PII/biometrik diminimalkan pada event payload.
- Device revocation memblokir request online berikutnya.
- Audit anomali sequence, hash mismatch, jam perangkat, lokasi mock signal, dan perangkat/app version.

---

## 13. Observability dan metrik sync

Mobile mencatat metrik lokal:

- jumlah event pending;
- jumlah upload pending;
- umur event tertua yang belum sync;
- last successful push/pull;
- last sync error code;
- jumlah retry;
- local sequence terakhir.

Server mencatat:

- event accepted/duplicate/rejected;
- event ingestion latency;
- batch size;
- media upload failure/hash mismatch;
- jumlah perangkat stale;
- jumlah duty session conflict;
- urgent notification enqueue/send failure;
- cursor pull latency.

Jangan memasukkan isi sensitif laporan atau biometrik ke log observability. Gunakan ID referensi untuk tracing.

---

## 14. Test matrix sinkronisasi

| Skenario | Hasil yang diharapkan |
|---|---|
| Online normal | Push dan pull berhasil |
| Offline sebelum shift | Gunakan cached schedule dan lease valid |
| Offline saat scan QR | Event tersimpan lokal |
| Offline saat incident dibuat | Incident lokal tersimpan dan status belum terkirim terlihat |
| App force close | Outbox dan file tetap ada |
| HP restart | Sync dapat dilanjutkan |
| Network putus saat push | Retry; tidak ada event ganda |
| Server commit tetapi response hilang | Retry menghasilkan duplicate acknowledgement |
| Upload foto putus | Upload dilanjutkan/diulang untuk media ID yang sama |
| Hash media salah | Server reject/quarantine |
| Dua worker dipicu bersamaan | Single-flight coordinator mencegah race |
| Event batch parsial invalid | Event valid dapat diterima; event invalid tetap pending/review |
| Cursor pagination | Semua halaman diterapkan tanpa gap |
| Cursor expired | Bootstrap/resync berjalan |
| Urgent diterima saat online | Recipient snapshot dan push dibuat |
| HP penerima offline | Inbox incident muncul setelah kembali online |
| Ack offline | Ack tersimpan lokal dan disync kemudian |
| Device revoked | Request berikutnya ditolak server |
| Lease expired | Tindakan baru dibatasi; data lama tetap aman |
| Route berubah ketika offline | Sesi lama memakai snapshot |
| Storage hampir penuh | Capture ditolak secara jelas sebelum event menyatakan sukses |

---

## 15. Acceptance criteria protokol sync

Protokol siap untuk implementasi ketika:

- [ ] Login, device registration dan bootstrap memiliki kontrak JSON.
- [ ] Offline lease format, signature, expiry dan scope disepakati.
- [ ] Push mendukung per-event result dan idempotency.
- [ ] Pull menggunakan cursor monotonik dan transaksi lokal.
- [ ] Event serta media memiliki antrean terpisah.
- [ ] Media completion memverifikasi SHA-256 dan size.
- [ ] Urgent metadata diprioritaskan di atas media besar.
- [ ] Offline recipient menerima incident melalui inbox pull saat online.
- [ ] Konflik route, duty session, incident dan device revoke terdokumentasi.
- [ ] Retry menggunakan backoff, jitter dan status `needs_attention`.
- [ ] Sync worker single-flight dan idempotent.
- [ ] Force close/restart tidak menghilangkan antrean.
- [ ] Test server-commit/response-lost tidak membuat duplikasi.
- [ ] Dashboard dapat menunjukkan data stale/pending sync secara jelas.

---

## 16. Rencana implementasi bertahap

### Tahap A — Contract dan local outbox

- Finalisasi event envelope.
- Implementasi local sequence.
- Implementasi Drift outbox.
- Unit test crash-safe transaction.

### Tahap B — Server ingestion

- Endpoint push.
- Sync receipts.
- Event validation.
- Projection update.
- Idempotency and replay tests.

### Tahap C — Pull dan bootstrap

- Bootstrap payload.
- Change feed.
- Cursor management.
- Tombstone/config updates.

### Tahap D — Media pipeline

- Upload session.
- Signed URL/object storage.
- Hash verification.
- Retry dan cleanup policy.

### Tahap E — Urgent incident path

- Recipient snapshot.
- FCM queue.
- Urgent inbox pull.
- Acknowledgement sync.

### Tahap F — Resilience pilot

- Force close/restart.
- Network flapping.
- Long offline periods.
- Device revoke/lease expiry.
- Multi-device test.

---

## 17. Keputusan yang perlu dikunci

1. Masa berlaku offline lease final (usulan awal: 24 jam).
2. Apakah satpam boleh memulai duty/patrol baru saat benar-benar offline, atau hanya melanjutkan aktivitas yang sudah di-bootstrap?
3. Apakah laporan urgent yang dibuat offline harus broadcast ke satpam yang aktif saat waktu laporan dibuat (klaim perangkat) atau saat server menerima laporan (status server)? Rekomendasi awal: server receipt time karena lebih dapat diverifikasi.
4. Maksimum ukuran foto dan apakah kompresi dilakukan di perangkat.
5. Masa simpan file lokal setelah server mengonfirmasi upload.
6. Apakah satu akun boleh memiliki lebih dari satu HP aktif.
7. Kebijakan ketika device revoked tetapi masih memiliki event yang belum terkirim.

