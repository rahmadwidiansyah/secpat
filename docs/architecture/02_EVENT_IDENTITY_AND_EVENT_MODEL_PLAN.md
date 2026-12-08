# Security Patrol Management System
## 02 — Identitas Event dan Event Model

**Dokumen:** `02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md`  
**Versi:** 1.0  
**Status:** Draft teknis untuk review  
**Ruang lingkup:** Identitas event, envelope, penamaan event, urutan lokal, immutability, timestamp, payload, deduplication, dan proyeksi state.

---

## 1. Tujuan

Dokumen ini menjelaskan bagaimana setiap tindakan di Flutter mendapat identitas yang stabil, dicatat sebagai event, dikirim ke server, dan diproyeksikan menjadi status operasional.

Masalah yang harus dihindari:

- Event hilang ketika aplikasi tertutup atau HP offline.
- Retry membuat scan QR atau laporan tercatat dua kali.
- Server salah mengurutkan aktivitas karena event tiba terlambat.
- Perubahan route mengubah histori patroli lama.
- Waktu perangkat dianggap sebagai waktu server yang tepercaya.
- Foto dianggap tersimpan di server padahal hanya berada di HP.
- Face template ikut terkirim tanpa sengaja.

Prinsip utama: **setiap tindakan operasional penting adalah fakta yang mempunyai ID unik, tidak berubah setelah dicatat, dan dapat dikirim ulang dengan aman.**

---

## 2. Istilah dan jenis identitas

Setiap identifier mempunyai peran berbeda. Jangan menggunakan satu ID untuk beberapa tujuan.

| Identifier | Dibuat oleh | Fungsi |
|---|---|---|
| `entity_id` | Server atau client sesuai entitas | ID permanen record seperti patrol session/incident |
| `event_id` | Perangkat atau server | ID unik satu fakta/tindakan |
| `device_id` | Server | Identitas perangkat terdaftar |
| `installation_id` | Aplikasi saat instalasi | Identitas instalasi aplikasi; tidak sama dengan hardware ID |
| `local_sequence` | Perangkat | Urutan event monotonik dalam satu instalasi |
| `idempotency_key` | Client | Kunci request/API; untuk push event gunakan event ID |
| `correlation_id` | Client/server | Menghubungkan beberapa event dalam satu alur |
| `causation_id` | Client/server | Event yang menyebabkan event berikutnya |
| `media_id` | Perangkat | ID foto/file sebelum upload |
| `sync_batch_id` | Perangkat | ID satu batch pengiriman |
| `change_id` | Server | Cursor perubahan server untuk pull |

### 2.1 Format ID

Rekomendasi:

- UUIDv7 untuk `entity_id`, `event_id`, `media_id`, dan `sync_batch_id` jika generator tersedia konsisten.
- `local_sequence` menggunakan integer 64-bit yang terus naik per instalasi.
- `change_id` adalah sequence/bigint server.
- Jangan menggunakan timestamp saja sebagai ID.
- Jangan memasukkan nama satpam, nomor HP, atau informasi pribadi ke ID.

### 2.2 Pembeda `event_id` dan `local_sequence`

`event_id` menjamin identitas event saat request diulang. `local_sequence` membantu mengurutkan event yang dibuat pada satu instalasi.

Contoh:

```text
Device D-01
  local_sequence 100 -> event UUID A
  local_sequence 101 -> event UUID B
  local_sequence 102 -> event UUID C
```

Dua perangkat dapat memiliki `local_sequence = 100` karena sequence hanya unik dalam satu instalasi. Karena itu server menerapkan unique `(device_id, local_sequence)`, bukan unique sequence global.

---

## 3. Event envelope standar

Setiap event dikemas dalam envelope yang konsisten. Payload spesifik event berada dalam `data`.

```json
{
  "event_id": "0193f4a2-7c10-7b21-9e22-123456789abc",
  "event_type": "patrol.checkpoint_scanned",
  "schema_version": 1,
  "occurred_at": "2026-12-06T08:30:00+07:00",
  "recorded_at_device": "2026-12-06T08:30:01+07:00",
  "device_timezone": "Asia/Jakarta",
  "device_id": "0193f400-0000-7000-8000-000000000001",
  "installation_id": "0193f400-0000-7000-8000-000000000002",
  "local_sequence": 102,
  "actor": {
    "user_id": "0193f400-0000-7000-8000-000000000003"
  },
  "context": {
    "duty_session_id": "0193f400-0000-7000-8000-000000000004",
    "patrol_session_id": "0193f400-0000-7000-8000-000000000005",
    "checkpoint_id": "0193f400-0000-7000-8000-000000000006"
  },
  "correlation_id": "0193f400-0000-7000-8000-000000000007",
  "causation_id": null,
  "data": {},
  "payload_hash": "sha256-of-canonical-envelope"
}
```

### 3.1 Field rules

| Field | Wajib | Keterangan |
|---|---|---|
| `event_id` | Ya | UUID event yang stabil |
| `event_type` | Ya | Nama event dari registry |
| `schema_version` | Ya | Versi struktur payload |
| `occurred_at` | Ya | Waktu yang diklaim terjadi oleh perangkat |
| `recorded_at_device` | Ya | Waktu event disimpan di perangkat |
| `device_timezone` | Ya | IANA timezone, mis. `Asia/Jakarta` |
| `device_id` | Ya setelah device terdaftar | ID perangkat dari server |
| `installation_id` | Ya | ID instalasi aplikasi |
| `local_sequence` | Ya untuk event client | Sequence monotonik |
| `actor.user_id` | Ya | Akun pelaku |
| `context` | Sesuai event | ID sesi/entitas terkait |
| `correlation_id` | Direkomendasikan | Menghubungkan alur seperti scan dan foto |
| `causation_id` | Opsional | Event pemicu |
| `data` | Ya | Payload khusus event |
| `payload_hash` | Ya sebelum push | Hash envelope kanonis |

Server menambahkan metadata yang tidak dapat ditentukan client:

- `server_received_at`
- `server_validation_result`
- `accepted_at`
- `server_change_id`
- `sync_receipt_id`

Client tidak boleh mengirim atau mengubah nilai server-side ini.

---

## 4. Canonicalization dan hashing

Agar hash konsisten, client dan server perlu menyepakati representasi canonical JSON.

Aturan yang disarankan:

1. UTF-8.
2. Key object diurutkan secara deterministik.
3. Tidak memasukkan whitespace yang tidak relevan.
4. Angka direpresentasikan konsisten; hindari nilai floating point ambigu untuk koordinat jika memungkinkan.
5. Timestamp memakai ISO-8601 dengan offset.
6. Hash dihitung atas envelope sebelum field `payload_hash` ditambahkan.
7. Hash SHA-256 dihitung dari byte hasil canonicalization.

Hash mendeteksi perubahan payload selama transport, tetapi **bukan bukti bahwa perangkat atau pelaku tidak memalsukan data sebelum hash dibuat**. Jangan menyamakan hash dengan digital signature atau bukti anti-tampering yang absolut.

Jika implementasi canonical JSON lintas Dart dan PHP terlalu rumit, gunakan canonicalization library yang kompatibel dan buat test vector bersama. Jangan menulis algoritma canonicalization masing-masing tanpa test yang sama.

---

## 5. Atomic event creation di perangkat

Membuat event dan menaikkan `local_sequence` harus berada dalam satu transaksi Drift.

Alur konseptual:

1. Mulai transaksi SQLite.
2. Baca `next_local_sequence` dari `local_device_state`.
3. Generate UUID event.
4. Buat envelope event.
5. Simpan ke `local_events`.
6. Simpan referensi ke `outbox_events`.
7. Naikkan `next_local_sequence`.
8. Commit.

Jika aplikasi crash sebelum commit, tidak ada event separuh jadi dan sequence tidak boleh lompat akibat operasi parsial. Jika event sudah commit, event harus tetap ada meskipun proses upload belum berjalan.

### 5.1 Skema tabel lokal yang disarankan

`local_events`:

- `event_id TEXT PRIMARY KEY`
- `event_type TEXT NOT NULL`
- `schema_version INTEGER NOT NULL`
- `local_sequence INTEGER NOT NULL`
- `occurred_at TEXT NOT NULL`
- `recorded_at_device TEXT NOT NULL`
- `payload_json TEXT NOT NULL`
- `payload_hash TEXT NOT NULL`
- `created_at_local TEXT NOT NULL`

`outbox_events`:

- `event_id TEXT PRIMARY KEY REFERENCES local_events(event_id)`
- `status TEXT NOT NULL`
- `attempt_count INTEGER NOT NULL DEFAULT 0`
- `next_attempt_at TEXT NULL`
- `last_error_code TEXT NULL`
- `last_attempt_at TEXT NULL`
- `accepted_at_server TEXT NULL`

Unique index: `local_events.local_sequence` untuk satu database/installation.

---

## 6. Event catalogue

Nama event menggunakan pola `domain.action_past_tense`. Registry ini harus menjadi sumber nama yang dipakai Flutter, Laravel, test, dan dokumentasi.

### 6.1 Duty events

| Event | Producer | Makna |
|---|---|---|
| `duty.started` | Flutter | Satpam memulai shift |
| `duty.end_requested` | Flutter | Satpam mengakhiri shift |
| `duty.ended` | Server/projection | Shift telah ditutup/diterima server |
| `duty.end_conflict_detected` | Server | Ada konflik sesi aktif |

Payload `duty.started` minimal:

```json
{
  "duty_session_id": "uuid",
  "schedule_id": "uuid-or-null",
  "assignment_id": "uuid-or-null",
  "start_location": {
    "latitude": -6.0000000,
    "longitude": 110.0000000,
    "accuracy_meters": 12.5
  },
  "offline_lease_id": "uuid"
}
```

### 6.2 Patrol events

| Event | Producer | Makna |
|---|---|---|
| `patrol.started` | Flutter | Sesi patroli dimulai |
| `patrol.completed` | Flutter | Satpam meminta penyelesaian sesi |
| `patrol.cancelled` | Flutter/supervisor | Sesi dibatalkan dengan alasan |
| `patrol.exception_recorded` | Flutter | Pengecualian rute/checkpoint dicatat |

`patrol.started` harus menyimpan `route_id`, `route_version`, `sequence_mode`, dan snapshot checkpoint yang dipakai.

### 6.3 Checkpoint events

| Event | Producer | Makna |
|---|---|---|
| `patrol.checkpoint_scanned` | Flutter | QR berhasil dibaca dan validasi lokal lolos |
| `patrol.checkpoint_validation_failed` | Flutter | Scan gagal atau QR tidak sesuai |
| `patrol.checkpoint_skipped` | Flutter | Checkpoint dilewati dengan alasan |
| `patrol.checkpoint_revisited` | Flutter | Kunjungan ulang yang sah |

Payload `patrol.checkpoint_scanned`:

```json
{
  "checkpoint_id": "uuid",
  "qr_payload_version": 1,
  "qr_key_id": "KEY-01",
  "qr_signature_valid": true,
  "gps": {
    "latitude": -6.0000000,
    "longitude": 110.0000000,
    "accuracy_meters": 8.5,
    "is_mock_location_reported": false
  },
  "route_validation": {
    "valid": true,
    "expected_sequence": 2,
    "actual_sequence": 2
  }
}
```

`is_mock_location_reported` adalah sinyal dari platform, bukan jaminan anti-spoofing. Nilai GPS yang tidak tersedia harus `null`, bukan angka default.

### 6.4 Evidence events

| Event | Producer | Makna |
|---|---|---|
| `evidence.captured` | Flutter | Foto ditangkap dan tersimpan lokal |
| `evidence.upload_requested` | Sync engine | Upload dimulai |
| `evidence.upload_confirmed` | Server | File diterima dan hash diverifikasi |
| `evidence.upload_rejected` | Server | File ditolak dengan alasan |

Payload `evidence.captured` minimal:

- `media_id`
- `media_role`
- `local_path` hanya pada database lokal, tidak dikirim ke server
- `mime_type`
- `size_bytes`
- `sha256`
- `captured_at_device`
- metadata GPS dan accuracy
- relasi event/patrol/incident

Jangan mengirim base64 foto di dalam event JSON. Upload file dilakukan melalui mekanisme media terpisah.

### 6.5 Face verification events

| Event | Producer | Makna |
|---|---|---|
| `face.verification_requested` | Flutter | Aplikasi meminta selfie/face check |
| `face.verification_completed` | Flutter | Pemeriksaan menghasilkan hasil |
| `face.verification_failed` | Flutter | Gagal atau tidak meyakinkan |

Payload hanya berisi:

```json
{
  "verification_id": "uuid",
  "verification_type": "random_check",
  "result": "passed",
  "liveness_result": "passed",
  "model_version": "model-1.0.0",
  "threshold_version": "threshold-1",
  "attempt_number": 1
}
```

Jangan mengirim face embedding, landmark vector, raw template, atau foto enrollment ke server. Selfie acak dapat disimpan sebagai bukti terpisah hanya jika dasar pemrosesan, retensi, dan aksesnya telah ditentukan.

### 6.6 Incident events

| Event | Producer | Makna |
|---|---|---|
| `incident.reported` | Flutter | Laporan dibuat oleh satpam |
| `incident.priority_changed` | Supervisor | Prioritas berubah dengan alasan |
| `incident.verified` | Supervisor | Laporan diverifikasi |
| `incident.action_assigned` | Supervisor | Petugas ditugaskan |
| `incident.action_recorded` | Supervisor | Catatan tindakan ditambahkan |
| `incident.acknowledged` | Flutter | Satpam menerima/membaca laporan urgent |
| `incident.resolved` | Supervisor | Insiden ditandai selesai ditangani |
| `incident.closed` | Supervisor | Insiden ditutup/diarsipkan |
| `incident.reopened` | Supervisor | Insiden dibuka kembali |

Payload `incident.reported` minimal:

- `incident_id`
- `title`
- `category`
- `priority`
- `description`
- `occurred_at_device`
- lokasi dan accuracy jika tersedia
- `duty_session_id` dan `patrol_session_id` jika terkait
- daftar `media_id` attachment yang dibuat lokal

Nomor laporan resmi dibuat server setelah event diterima.

---

## 7. Entity state versus event history

Event adalah catatan fakta. Tabel seperti `patrol_sessions`, `duty_sessions`, dan `incidents` merupakan proyeksi state untuk query cepat.

Contoh:

```text
Event: patrol.started
  -> projection patrol_sessions.status = in_progress

Event: patrol.checkpoint_scanned
  -> projection patrol_session_checkpoints.status = visited
  -> visit_count bertambah sesuai aturan

Event: patrol.completed
  -> server validasi required checkpoints
  -> projection status = completed atau incomplete
```

Jangan menganggap event dari client otomatis membuat status final. Server memvalidasi:

- user dan device masih berwenang;
- duty session sesuai;
- checkpoint termasuk snapshot route;
- urutan fixed route valid;
- payload memenuhi schema;
- event ID/sequence belum pernah dipakai;
- media memenuhi aturan yang berlaku.

Jika event ditolak, server menyimpan receipt rejection dengan kode alasan. Client tidak boleh menghapus event tersebut; tampilkan status perlu pemeriksaan atau perbaikan.

---

## 8. Urutan dan timestamp

### 8.1 Tiga waktu yang berbeda

| Waktu | Arti | Tingkat kepercayaan |
|---|---|---|
| `occurred_at` | Waktu tindakan menurut perangkat | Dapat salah jika jam HP salah |
| `recorded_at_device` | Waktu event ditulis ke lokal | Tetap berasal dari perangkat |
| `server_received_at` | Waktu server menerima event | Waktu server yang tepercaya |

Jangan menimpa `occurred_at` dengan `server_received_at`. Simpan keduanya agar supervisor dapat melihat aktivitas offline yang baru tiba belakangan.

### 8.2 Pengurutan

Urutan event satu instalasi menggunakan `local_sequence`. Untuk sesi patroli yang berjalan di satu perangkat, gunakan sequence ini untuk mendeteksi gap.

- `local_sequence` harus monotonik dan tidak digunakan ulang.
- `event_id` mencegah duplikasi saat retry.
- `server_received_at` digunakan untuk urutan penerimaan server, bukan urutan tindakan asli.
- Gap sequence tidak selalu berarti kehilangan event; bisa terjadi karena event lokal lain yang tidak dikirim pada batch yang sama. Server meminta rentang yang hilang atau menandai gap untuk audit.

### 8.3 Jam perangkat

Pada saat online, aplikasi dapat membandingkan jam perangkat dan jam server untuk menampilkan peringatan jika selisih terlalu besar. Saat offline, jangan menolak seluruh event hanya karena jam perangkat tidak sesuai; catat deviasi dan jadikan sinyal risiko.

---

## 9. Media identity dan integritas file

Setiap file foto mendapat `media_id` saat capture, bukan saat upload.

Metadata minimum:

- `media_id`
- `owner_event_id` atau `incident_id`
- `media_role`
- `mime_type`
- `size_bytes`
- `sha256`
- `captured_at_device`
- GPS dan accuracy bila tersedia
- `local_path` pada storage privat aplikasi
- status upload

Aturan:

1. File tidak boleh diubah setelah hash dihitung. Jika image compression dilakukan, hash dihitung dari hasil final yang akan di-upload.
2. Upload ulang menggunakan `media_id` dan hash yang sama.
3. Server memverifikasi hash setelah menerima file.
4. Hash sama tidak membuktikan foto asli/otentik; ia hanya mendeteksi perubahan file setelah hash dibuat.
5. Simpan metadata capture dan server receipt secara terpisah.
6. Hapus file lokal hanya setelah upload confirmed dan kebijakan retensi lokal terpenuhi.

---

## 10. Koreksi, pembatalan, dan duplikasi

### 10.1 Event tidak diedit

Jika satpam salah scan, aplikasi membuat event koreksi atau event `patrol.exception_recorded` dengan alasan. Event lama tetap ada.

Jika supervisor mengubah prioritas insiden, buat `incident.priority_changed` beserta `old_priority`, `new_priority`, dan `reason`.

### 10.2 Duplikasi

- Event dengan `event_id` yang sama dan payload hash yang sama: respons `duplicate`, dianggap telah diproses.
- Event dengan `event_id` sama tetapi payload hash berbeda: konflik keamanan/data; tolak dan tandai perangkat.
- `local_sequence` sama pada device yang sama tetapi event ID berbeda: konflik sequence; tolak event kedua dan minta resync/review.

### 10.3 Event invalid

Server harus memberi `error_code` stabil, contohnya:

- `DEVICE_REVOKED`
- `OFFLINE_LEASE_EXPIRED`
- `UNKNOWN_EVENT_TYPE`
- `UNSUPPORTED_SCHEMA_VERSION`
- `INVALID_SEQUENCE`
- `EVENT_ID_PAYLOAD_MISMATCH`
- `SESSION_NOT_FOUND`
- `CHECKPOINT_NOT_IN_ROUTE`
- `FIXED_ROUTE_ORDER_VIOLATION`
- `INVALID_QR_SIGNATURE`
- `PAYLOAD_VALIDATION_FAILED`

---

## 11. Versi schema event

Setiap event mempunyai `schema_version`. Perubahan payload yang kompatibel dapat menambah field opsional. Perubahan yang mengubah arti atau struktur wajib menaikkan versi.

Aturan rollout:

1. Server mendukung versi event aktif dan versi sebelumnya selama masa transisi.
2. Mobile membaca versi schema dari bootstrap/config.
3. Server tidak memaksa perangkat offline mengirim schema yang belum diketahuinya.
4. Event lama tidak dimigrasikan dengan mengubah payload aslinya; lakukan transformasi saat membaca/proyeksi bila diperlukan.
5. Hapus dukungan schema lama setelah perangkat pilot telah melakukan upgrade dan backlog event lama kosong.

Simpan JSON Schema per event type di `packages/api-contracts/events/` dan gunakan dalam contract test Dart/PHP.

---

## 12. Keamanan event

- HTTPS untuk semua API.
- Event harus terikat ke `device_id`, `user_id`, dan offline lease.
- Device public/private key signing dapat ditambahkan sebagai penguatan; private key dibuat/disimpan di Android Keystore.
- Device signature membuktikan request dibuat oleh pemegang key yang terdaftar, bukan membuktikan aplikasi atau sistem operasi tidak dimodifikasi.
- Jangan masukkan password, access token, face embedding, atau secret ke payload.
- Rate limit endpoint sync dan batasi ukuran batch.
- Audit device yang mengirim event dengan waktu tidak wajar, sequence gap, atau payload mismatch.

---

## 13. Test cases identitas event

- [ ] Dua event berturut-turut memperoleh sequence berbeda.
- [ ] App crash setelah commit tidak menghilangkan event.
- [ ] App crash sebelum commit tidak meninggalkan event parsial.
- [ ] Retry event ID yang sama tidak menggandakan catatan.
- [ ] Event ID sama dengan payload hash berbeda ditolak.
- [ ] Sequence duplikat pada device yang sama ditolak.
- [ ] Event dari dua device dapat memiliki sequence sama tanpa konflik.
- [ ] Server membedakan device time dan server receive time.
- [ ] Event fixed route yang tidak sesuai urutan ditandai.
- [ ] Event flexible route valid jika checkpoint wajib terpenuhi.
- [ ] Face event tidak mengandung embedding/template.
- [ ] Hash media konsisten pada upload ulang.
- [ ] Event schema versi lama dapat diproses selama masa kompatibilitas.
- [ ] Koreksi tidak menghapus histori lama.

---

## 14. Acceptance criteria

Event model siap diimplementasikan ketika:

- [ ] Registry nama event disetujui.
- [ ] Envelope JSON dan aturan canonicalization disepakati.
- [ ] UUID generator dan local sequence diuji di Flutter.
- [ ] Event dan outbox dibuat dalam satu transaksi SQLite.
- [ ] Server mempunyai event registry dan schema validation.
- [ ] Idempotency dan sequence uniqueness diterapkan di PostgreSQL.
- [ ] Projection rules untuk duty, patrol, checkpoint dan incident terdokumentasi.
- [ ] Timestamp device/server dibedakan.
- [ ] Face event hanya mengirim hasil minimal.
- [ ] Media menggunakan ID dan hash yang stabil.
- [ ] Error code dan retryable/non-retryable errors didefinisikan.

