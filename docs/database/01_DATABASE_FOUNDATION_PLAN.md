# Security Patrol Management System
## 01 — Fondasi Database

**Dokumen:** `01_DATABASE_FOUNDATION_PLAN.md`  
**Versi:** 1.0  
**Status:** Draft teknis untuk review sebelum migration  
**Ruang lingkup:** PostgreSQL server, database lokal Drift/SQLite, relasi data, constraint, index, migration plan, dan aturan retensi.

---

## 1. Tujuan

Dokumen ini menetapkan fondasi data untuk Security Patrol Management System. Tujuannya adalah memastikan backend Laravel, aplikasi Flutter Android, dan dashboard supervisor menggunakan definisi data yang konsisten.

Sistem melayani satu kompleks kantor dengan 2–3 gedung. Setiap patroli dilakukan secara individu oleh satu satpam. Satu shift dapat memiliki beberapa sesi patroli. Rute mendukung mode **fixed** dan **flexible**. Aplikasi Android harus tetap dapat menjalankan aktivitas inti ketika offline.

### 1.1 Keputusan operasional yang menjadi dasar

| Area | Keputusan |
|---|---|
| Lokasi | Satu kompleks kantor, beberapa gedung dan zona |
| Pengguna | Satpam dan satu supervisor pusat |
| Perangkat | HP Android pribadi, satu perangkat aktif per satpam sebagai default |
| Patroli | Individu, fixed route dan flexible route |
| Checkpoint | QR Code yang ditandatangani secara digital |
| Bukti | Foto lokasi sesuai aturan checkpoint, selfie acak untuk verifikasi tambahan |
| Biometrik | Face matching di perangkat; template wajah tidak disimpan di PostgreSQL |
| Laporan | Satpam membuat laporan; supervisor verifikasi, menindaklanjuti, dan menyelesaikan |
| Laporan urgent | Didistribusikan kepada seluruh satpam dengan duty session aktif |
| Offline | Aktivitas disimpan lokal dan disinkronkan ketika koneksi tersedia |

### 1.2 Prinsip desain

1. **Server PostgreSQL adalah sumber data operasional kanonis.** Database lokal adalah salinan operasional terbatas untuk mendukung offline, bukan database kedua yang bebas menentukan status final.
2. **Identitas lokal dibuat sebelum koneksi dibutuhkan.** Event dan file lokal mendapat UUID saat dibuat.
3. **Riwayat patroli dan audit tidak dihapus diam-diam.** Koreksi dilakukan melalui event koreksi atau catatan audit.
4. **Konfigurasi master dapat berubah, tetapi sesi yang telah dimulai mempertahankan snapshot.** Perubahan rute tidak mengubah histori sesi yang sedang atau sudah berjalan.
5. **Data biometrik diminimalkan.** Face embedding dan foto enrollment tidak menjadi bagian dari sinkronisasi operasional biasa.
6. **Media dipisahkan dari metadata.** Database menyimpan metadata, hash, lokasi object storage, dan status upload; file foto disimpan di object storage.
7. **Satu identitas event harus tetap sama di mobile dan server.** Protokolnya ditetapkan dalam dokumen 02 dan 03.

---

## 2. Standar dan konvensi database

### 2.1 Penamaan dan tipe data

| Elemen | Standar |
|---|---|
| Nama tabel | `snake_case`, plural |
| Nama kolom | `snake_case` |
| Primary key | UUID, direkomendasikan UUIDv7 |
| Foreign key | Nama `{entity}_id`, tipe UUID |
| Waktu server | `timestamptz`, disimpan UTC |
| Waktu perangkat | Simpan nilai perangkat terpisah dari waktu penerimaan server |
| Status | `varchar` dengan CHECK constraint atau PostgreSQL enum yang dikelola migration |
| Metadata tambahan | `jsonb` hanya untuk payload/snapshot yang memang fleksibel |
| Koordinat | `numeric(10,7)` latitude dan `numeric(10,7)` longitude |
| Akurasi GPS | `numeric(8,2)` meter |
| Hash file | SHA-256 dalam `char(64)` atau `varchar(64)` |
| Soft delete | Hanya untuk master data yang memang perlu dipulihkan; jangan untuk event/audit |

Rekomendasi awal adalah menggunakan UUIDv7 untuk primary key agar ID bisa dibuat di perangkat dan tetap memiliki karakteristik urutan waktu yang lebih baik daripada UUID acak murni. Implementasi library UUID harus diseragamkan antara Laravel dan Flutter. Jika generator UUIDv7 belum tersedia stabil di salah satu sisi, gunakan UUIDv4 untuk entity ID dan tetap gunakan `local_sequence` untuk urutan lokal.

### 2.2 Kolom standar

Untuk tabel master yang dapat diubah:

- `id UUID PRIMARY KEY`
- `created_at TIMESTAMPTZ NOT NULL`
- `updated_at TIMESTAMPTZ NOT NULL`
- `deleted_at TIMESTAMPTZ NULL` hanya bila soft delete memang dibutuhkan.

Untuk tabel operasional/event:

- `id UUID PRIMARY KEY`
- `created_at TIMESTAMPTZ NOT NULL` sebagai waktu pencatatan server jika dibuat server-side.
- `device_created_at TIMESTAMPTZ NULL` jika berasal dari perangkat.
- `server_received_at TIMESTAMPTZ NULL` untuk waktu diterima server.
- Jangan mengandalkan `updated_at` sebagai pengganti histori perubahan.

### 2.3 Aturan foreign key

- Master yang masih digunakan oleh histori tidak boleh hard-delete.
- FK ke master yang sudah dipakai oleh transaksi umumnya `RESTRICT` atau status nonaktif, bukan cascade delete.
- Data anak yang benar-benar merupakan bagian dari satu transaksi boleh `CASCADE` hanya bila penghapusan parent diizinkan secara eksplisit dan tidak menghilangkan bukti audit.
- `patrol_events`, `incident_actions`, `incident_recipients`, `audit_logs`, dan `sync_receipts` tidak boleh dihapus melalui cascade dari akun atau perangkat.

---

## 3. Domain dan rancangan tabel server

Daftar di bawah merupakan rancangan logis. Nama, tipe dan constraint final akan dikunci ketika migration dibuat.

## 3.1 Identity dan device

### `users`

Akun autentikasi seluruh pengguna.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `name` | varchar(150) | wajib |
| `email` | varchar(190) | nullable jika login menggunakan username; unique jika terisi |
| `username` | varchar(80) | unique, wajib |
| `password` | varchar | hash password |
| `role` | varchar(30) | CHECK: `guard`, `supervisor` |
| `status` | varchar(20) | CHECK: `active`, `inactive`, `suspended` |
| `last_login_at` | timestamptz | nullable |
| `created_at`, `updated_at` | timestamptz | wajib |

Untuk versi awal cukup dua role. Tidak perlu membuat RBAC multi-tenant kompleks. Permission khusus bisa ditambahkan ketika kebutuhan operasional berkembang.

### `guards`

Profil kepegawaian satpam, relasi satu-ke-satu dengan `users`.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `user_id` | UUID | FK `users.id`, unique |
| `employee_code` | varchar(50) | unique |
| `phone` | varchar(30) | nullable |
| `employment_status` | varchar(20) | aktif/nonaktif |
| `notes` | text | nullable |

### `devices`

Perangkat yang diikat ke akun satpam.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK; ID perangkat di server |
| `user_id` | UUID | FK `users.id` |
| `installation_id` | UUID | ID instalasi aplikasi; unique |
| `device_name` | varchar(120) | mis. nama model perangkat |
| `platform` | varchar(20) | `android` untuk fase awal |
| `app_version` | varchar(40) | nullable |
| `public_key` | text | nullable, untuk device signing bila diaktifkan |
| `fcm_token` | text | nullable, dienkripsi/dirotasi sesuai kebijakan |
| `registered_at` | timestamptz | wajib |
| `last_seen_at` | timestamptz | nullable |
| `revoked_at` | timestamptz | nullable |
| `revocation_reason` | text | nullable |

Constraint/index:

- Unique `installation_id`.
- Index `(user_id, revoked_at)`.
- Partial unique index pada `user_id` untuk perangkat aktif bila kebijakan satu perangkat aktif diterapkan: `WHERE revoked_at IS NULL`.
- Perubahan perangkat harus mencabut perangkat lama dan membuat enrollment perangkat baru.

### `device_sessions` (opsional, direkomendasikan)

Catatan sesi perangkat atau offline lease yang diterbitkan server. Jangan menyimpan token mentah.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `device_id` | UUID | FK `devices.id` |
| `user_id` | UUID | FK `users.id` |
| `lease_id` | UUID | unique |
| `issued_at` | timestamptz | wajib |
| `expires_at` | timestamptz | wajib |
| `revoked_at` | timestamptz | nullable |
| `scope` | jsonb | hak offline yang diizinkan |

Offline lease harus bertanda tangan server dan terikat ke user serta device. Nilai masa berlaku 24 jam dapat digunakan sebagai default pilot, tetapi harus menjadi konfigurasi yang dapat diubah setelah pengujian risiko dan kondisi jaringan.

---

## 3.2 Location master

### `buildings`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `code` | varchar(30) | unique |
| `name` | varchar(120) | wajib |
| `description` | text | nullable |
| `is_active` | boolean | default true |

### `zones`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `building_id` | UUID | FK `buildings.id` |
| `code` | varchar(30) | unique per building |
| `name` | varchar(120) | wajib |
| `floor_label` | varchar(40) | nullable |
| `description` | text | nullable |
| `is_active` | boolean | default true |

### `checkpoints`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `zone_id` | UUID | FK `zones.id` |
| `code` | varchar(40) | unique |
| `name` | varchar(150) | wajib |
| `description` | text | nullable |
| `latitude` | numeric(10,7) | nullable untuk lokasi indoor yang belum dipetakan |
| `longitude` | numeric(10,7) | nullable |
| `gps_radius_meters` | numeric(8,2) | nullable; bukan bukti tunggal |
| `gps_required` | boolean | default false |
| `photo_required` | boolean | default true sesuai aturan lokasi |
| `selfie_eligible` | boolean | default true |
| `checklist_schema` | jsonb | konfigurasi checklist per checkpoint |
| `qr_version` | integer | versi payload QR |
| `is_active` | boolean | default true |

Constraint:

- Latitude antara -90 dan 90; longitude antara -180 dan 180.
- Jika salah satu koordinat diisi, keduanya harus diisi.
- Checkpoint yang nonaktif tidak bisa dipakai untuk sesi baru, tetapi tetap tampil pada histori.

### `qr_signing_keys`

Daftar public key untuk memvalidasi QR signed secara offline.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `key_id` | varchar(40) | unique, tercantum dalam QR |
| `algorithm` | varchar(30) | mis. Ed25519 |
| `public_key` | text | wajib |
| `valid_from` | timestamptz | wajib |
| `valid_until` | timestamptz | nullable |
| `revoked_at` | timestamptz | nullable |

Private key QR hanya berada di lingkungan server yang terlindungi. Public key dapat didistribusikan kepada perangkat. Rotasi key harus mendukung periode overlap agar perangkat offline tidak langsung gagal memvalidasi QR.

---

## 3.3 Route dan scheduling

### `patrol_routes`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `code` | varchar(40) | unique |
| `name` | varchar(150) | wajib |
| `description` | text | nullable |
| `sequence_mode` | varchar(20) | CHECK `fixed`, `flexible` |
| `version` | integer | naik setiap konfigurasi berubah |
| `estimated_duration_minutes` | integer | nullable |
| `is_active` | boolean | default true |
| `created_by` | UUID | FK `users.id` |

### `patrol_route_checkpoints`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `route_id` | UUID | FK `patrol_routes.id` |
| `checkpoint_id` | UUID | FK `checkpoints.id` |
| `sequence_no` | integer | urutan checkpoint |
| `is_required` | boolean | default true |
| `photo_required_override` | boolean | nullable; override aturan checkpoint |
| `selfie_weight` | numeric(5,2) | nullable, hanya bila aturan selfie memakai bobot |
| `notes` | text | nullable |

Constraint:

- Unique `(route_id, checkpoint_id)`.
- Unique `(route_id, sequence_no)`.
- `sequence_no > 0`.
- Route harus memiliki minimal satu checkpoint sebelum dapat dipakai jadwal aktif.

### `shifts`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `code` | varchar(30) | unique |
| `name` | varchar(100) | wajib |
| `start_time` | time | wajib |
| `end_time` | time | wajib |
| `crosses_midnight` | boolean | default false |
| `is_active` | boolean | default true |

### `patrol_schedules`

Jadwal patroli yang dijadwalkan dalam rentang waktu tertentu.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `shift_id` | UUID | FK `shifts.id` |
| `scheduled_date` | date | tanggal operasional |
| `window_start_at` | timestamptz | waktu paling awal |
| `window_end_at` | timestamptz | batas akhir |
| `late_tolerance_minutes` | integer | default sesuai kebijakan |
| `status` | varchar(20) | `draft`, `published`, `cancelled` |
| `created_by` | UUID | FK `users.id` |

### `schedule_assignments`

Penugasan individu. Satu assignment ditujukan kepada satu satpam dan satu route.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `schedule_id` | UUID | FK `patrol_schedules.id` |
| `guard_id` | UUID | FK `guards.id` |
| `route_id` | UUID | FK `patrol_routes.id` |
| `planned_start_at` | timestamptz | wajib |
| `planned_end_at` | timestamptz | wajib |
| `repeat_count` | integer | jumlah putaran yang direncanakan, default 1 |
| `status` | varchar(20) | `assigned`, `started`, `completed`, `cancelled`, `missed` |

Constraint:

- Unique assignment sesuai kombinasi jadwal, satpam dan putaran bila satu jadwal memungkinkan beberapa putaran.
- `planned_end_at > planned_start_at`.
- `repeat_count >= 1`.
- Assignment tidak boleh mengubah route setelah duty/patrol session dimulai; perubahan harus menghasilkan assignment baru atau revisi yang diaudit.

---

## 3.4 Duty dan patrol execution

### `duty_sessions`

Satu periode satpam dinyatakan sedang bertugas. Ini menjadi dasar penerima broadcast laporan urgent.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `guard_id` | UUID | FK `guards.id` |
| `device_id` | UUID | FK `devices.id` |
| `schedule_id` | UUID | nullable FK `patrol_schedules.id` |
| `assignment_id` | UUID | nullable FK `schedule_assignments.id` |
| `started_at_device` | timestamptz | waktu dari HP |
| `started_at_server` | timestamptz | nullable sampai sync |
| `ended_at_device` | timestamptz | nullable |
| `ended_at_server` | timestamptz | nullable |
| `status` | varchar(20) | `active`, `ended`, `expired`, `review_required` |
| `start_location` | jsonb | opsional; metadata lokasi awal |

Constraint utama:

- Maksimal satu `duty_session` aktif per guard. Terapkan partial unique index `WHERE status = 'active'`.
- Sesi yang dimulai offline baru tercatat di server setelah sync; konflik dengan duty session lain harus ditandai untuk pemeriksaan, bukan dibuang.

### `patrol_sessions`

Satu pelaksanaan rute oleh seorang satpam. Satu duty session dapat berisi beberapa patrol session.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `duty_session_id` | UUID | FK `duty_sessions.id` |
| `guard_id` | UUID | FK `guards.id`, untuk query dan audit |
| `assignment_id` | UUID | nullable FK `schedule_assignments.id` |
| `route_id` | UUID | FK `patrol_routes.id` |
| `route_version` | integer | versi konfigurasi yang dipakai |
| `sequence_mode_snapshot` | varchar(20) | `fixed` atau `flexible` |
| `route_snapshot` | jsonb | salinan titik dan aturan saat sesi dimulai |
| `started_at_device` | timestamptz | wajib |
| `started_at_server` | timestamptz | nullable |
| `completed_at_device` | timestamptz | nullable |
| `completed_at_server` | timestamptz | nullable |
| `status` | varchar(24) | `in_progress`, `completed`, `incomplete`, `cancelled`, `review_required` |
| `completion_summary` | jsonb | ringkasan checkpoint |

Constraint:

- Maksimal satu patrol session `in_progress` per duty session, kecuali kebijakan kemudian mengizinkan paralel.
- Route dan snapshot wajib ada sebelum sesi mulai.
- Patrol session yang dibatalkan tetap dipertahankan sebagai histori.

### `patrol_session_checkpoints`

Snapshot relasional untuk checkpoint yang harus dipenuhi pada sesi tertentu. Tabel ini memudahkan query dan validasi tanpa membaca JSON penuh.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `patrol_session_id` | UUID | FK `patrol_sessions.id` |
| `checkpoint_id` | UUID | FK `checkpoints.id` |
| `expected_sequence_no` | integer | nullable untuk flexible route |
| `is_required` | boolean | snapshot |
| `photo_required` | boolean | snapshot |
| `status` | varchar(20) | `pending`, `visited`, `skipped`, `exception` |
| `first_visited_at` | timestamptz | nullable |
| `visit_count` | integer | default 0 |

Unique `(patrol_session_id, checkpoint_id)`.

### `patrol_events`

Catatan event operasional yang append-only.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | event ID dari perangkat atau server |
| `device_id` | UUID | nullable FK `devices.id` |
| `actor_user_id` | UUID | FK `users.id` |
| `duty_session_id` | UUID | nullable FK `duty_sessions.id` |
| `patrol_session_id` | UUID | nullable FK `patrol_sessions.id` |
| `checkpoint_id` | UUID | nullable FK `checkpoints.id` |
| `event_type` | varchar(60) | jenis event |
| `schema_version` | integer | versi payload |
| `local_sequence` | bigint | urutan per instalasi; nullable untuk server event |
| `device_created_at` | timestamptz | nullable |
| `server_received_at` | timestamptz | waktu penerimaan |
| `latitude`, `longitude` | numeric | nullable |
| `gps_accuracy_meters` | numeric | nullable |
| `payload` | jsonb | data event yang tervalidasi |
| `payload_hash` | char(64) | hash envelope kanonis |

Constraint/index:

- PK `id` adalah event ID.
- Unique `(device_id, local_sequence)` ketika kedua field tersedia.
- Index `(patrol_session_id, server_received_at)`.
- Index `(actor_user_id, server_received_at)`.
- Index `(event_type, server_received_at)`.
- Event tidak diubah setelah diterima; gunakan event koreksi.

---

## 3.5 Evidence dan media

Pisahkan objek file dari hubungan file terhadap aktivitas.

### `media_assets`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `uploaded_by_user_id` | UUID | FK `users.id` |
| `device_id` | UUID | nullable FK `devices.id` |
| `storage_disk` | varchar(40) | nama disk/storage |
| `object_key` | text | path internal object storage |
| `original_filename` | varchar(255) | nama awal, disanitasi |
| `mime_type` | varchar(100) | whitelist tipe file |
| `size_bytes` | bigint | wajib, > 0 |
| `sha256` | char(64) | wajib |
| `width`, `height` | integer | nullable |
| `captured_at_device` | timestamptz | nullable |
| `uploaded_at_server` | timestamptz | nullable |
| `latitude`, `longitude` | numeric | nullable |
| `gps_accuracy_meters` | numeric | nullable |
| `upload_status` | varchar(20) | `pending`, `uploaded`, `quarantined`, `rejected` |

### `patrol_event_media`

Menghubungkan media dengan event patroli.

- `id UUID PK`
- `patrol_event_id UUID FK patrol_events.id`
- `media_asset_id UUID FK media_assets.id`
- `media_role varchar(30)` — `checkpoint_photo`, `random_selfie`, `other`
- Unique `(patrol_event_id, media_asset_id)`.

### `incident_media`

Menghubungkan media dengan laporan insiden.

- `id UUID PK`
- `incident_id UUID FK incidents.id`
- `media_asset_id UUID FK media_assets.id`
- `media_role varchar(30)` — `incident_photo`, `resolution_photo`, `supporting_document`
- `caption text nullable`

Jangan gunakan URL publik permanen. Akses media harus melalui endpoint terotorisasi atau signed URL berumur pendek.

---

## 3.6 Face verification metadata

### `face_verifications`

Tabel ini hanya menyimpan metadata hasil verifikasi, bukan embedding wajah.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `user_id` | UUID | FK `users.id` |
| `device_id` | UUID | FK `devices.id` |
| `patrol_session_id` | UUID | nullable FK `patrol_sessions.id` |
| `patrol_event_id` | UUID | nullable FK `patrol_events.id` |
| `verification_type` | varchar(30) | `shift_start`, `random_check`, `manual_retry` |
| `result` | varchar(20) | `passed`, `failed`, `inconclusive`, `not_performed` |
| `liveness_result` | varchar(20) | nullable |
| `model_version` | varchar(80) | wajib jika dilakukan |
| `threshold_version` | varchar(40) | wajib jika dilakukan |
| `performed_at_device` | timestamptz | nullable |
| `received_at_server` | timestamptz | nullable |
| `review_status` | varchar(20) | `not_required`, `pending`, `reviewed` |
| `review_note` | text | nullable |

Embedding, template, dan foto enrollment disimpan di storage privat perangkat yang dilindungi Android Keystore. Jangan mengirimkannya ke server dalam sync biasa. Jika kebijakan organisasi di masa depan membutuhkan backup biometrik, lakukan penilaian privasi dan keamanan terpisah sebelum implementasi.

---

## 3.7 Incident management

### `incidents`

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `report_number` | varchar(50) | nullable saat offline; unique setelah diterbitkan server |
| `reported_by_user_id` | UUID | FK `users.id` |
| `device_id` | UUID | nullable FK `devices.id` |
| `duty_session_id` | UUID | nullable FK `duty_sessions.id` |
| `patrol_session_id` | UUID | nullable FK `patrol_sessions.id` |
| `checkpoint_id` | UUID | nullable FK `checkpoints.id` |
| `building_id` | UUID | nullable FK `buildings.id` |
| `zone_id` | UUID | nullable FK `zones.id` |
| `title` | varchar(180) | wajib |
| `category` | varchar(50) | configurable category code |
| `priority` | varchar(20) | `info`, `normal`, `important`, `urgent` |
| `status` | varchar(24) | `submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected` |
| `description` | text | wajib |
| `latitude`, `longitude` | numeric | nullable |
| `gps_accuracy_meters` | numeric | nullable |
| `occurred_at_device` | timestamptz | nullable |
| `reported_at_server` | timestamptz | nullable |
| `resolved_at` | timestamptz | nullable |
| `closed_at` | timestamptz | nullable |

`report_number` dibuat server melalui tabel sequence, bukan counter di HP.

### `incident_recipients`

Snapshot penerima broadcast untuk laporan urgent.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `incident_id` | UUID | FK `incidents.id` |
| `user_id` | UUID | FK `users.id` |
| `duty_session_id` | UUID | FK `duty_sessions.id` |
| `device_id` | UUID | nullable FK `devices.id` |
| `delivery_status` | varchar(20) | `queued`, `sent_to_fcm`, `failed`, `seen_in_app` |
| `queued_at` | timestamptz | wajib |
| `sent_at` | timestamptz | nullable |
| `acknowledged_at` | timestamptz | nullable |
| `acknowledgement_note` | text | nullable |

Unique `(incident_id, user_id)` untuk satu penerima per akun. Penerima ditentukan dari duty session aktif ketika transaksi urgent dibuat. Perangkat offline tetap tercatat sebagai penerima dan akan mengambil insiden melalui pull ketika online.

### `incident_actions`

- `id UUID PK`
- `incident_id UUID FK incidents.id`
- `performed_by_user_id UUID FK users.id`
- `action_type varchar(40)` — verification, assignment, note, resolve, close, reopen, priority_change
- `description text`
- `from_status varchar(24) nullable`
- `to_status varchar(24) nullable`
- `metadata jsonb nullable`
- `created_at timestamptz`

Tabel ini append-only. Perubahan status harus menghasilkan action.

### `document_sequences`

- `id UUID PK`
- `document_type varchar(40)`
- `period_key varchar(20)`
- `last_value bigint`
- Unique `(document_type, period_key)`.

Nomor dokumen diberikan dalam transaksi dengan row lock agar tidak bentrok.

### `incident_documents`

- `id UUID PK`
- `incident_id UUID FK incidents.id`
- `document_number varchar(60)` unique
- `current_version integer`
- `status varchar(20)` — draft, issued, superseded
- `created_by_user_id UUID FK users.id`
- `created_at`, `updated_at`

### `incident_document_versions`

- `id UUID PK`
- `incident_document_id UUID FK incident_documents.id`
- `version integer`
- `media_asset_id UUID FK media_assets.id`
- `content_snapshot jsonb`
- `sha256 char(64)`
- `issued_by_user_id UUID FK users.id`
- `issued_at timestamptz`
- Unique `(incident_document_id, version)`.

Dokumen yang telah diterbitkan tidak ditimpa. Revisi membuat versi baru.

---

## 3.8 Sync dan audit

### `sync_receipts`

Catatan penerimaan event dari perangkat.

| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | UUID | PK |
| `event_id` | UUID | unique; sama dengan ID event mobile |
| `device_id` | UUID | FK `devices.id` |
| `local_sequence` | bigint | urutan instalasi |
| `payload_hash` | char(64) | wajib |
| `result` | varchar(20) | `accepted`, `duplicate`, `rejected` |
| `error_code` | varchar(60) | nullable |
| `received_at` | timestamptz | wajib |

Unique `(device_id, local_sequence)`.

### `sync_changes`

Feed perubahan server untuk ditarik perangkat.

| Kolom | Tipe | Aturan |
|---|---|---|
| `change_id` | bigint generated always as identity | PK/cursor monotonik |
| `entity_type` | varchar(60) | jenis resource |
| `entity_id` | UUID | ID resource |
| `operation` | varchar(20) | `upsert`, `delete` |
| `payload` | jsonb | payload sinkronisasi yang aman untuk mobile |
| `created_at` | timestamptz | wajib |

Jangan memasukkan data biometrik, password, token, atau informasi supervisor yang tidak perlu ke payload sync.

### `device_sync_cursors`

- `id UUID PK`
- `device_id UUID FK devices.id`
- `last_pulled_change_id bigint default 0`
- `last_successful_sync_at timestamptz nullable`
- `updated_at timestamptz`
- Unique `device_id`.

### `audit_logs`

- `id UUID PK`
- `actor_user_id UUID nullable FK users.id`
- `device_id UUID nullable FK devices.id`
- `action varchar(100)`
- `subject_type varchar(80)`
- `subject_id UUID nullable`
- `before_data jsonb nullable`
- `after_data jsonb nullable`
- `ip_address inet nullable`
- `user_agent text nullable`
- `created_at timestamptz`

Audit log tidak boleh menyimpan password, token, embedding wajah, atau data sensitif yang tidak diperlukan.

---

## 4. Index dan constraint prioritas

Minimal index yang harus dibuat sebelum pilot:

| Tabel | Index/constraint | Tujuan |
|---|---|---|
| `users` | unique `username`; unique `email` jika tidak null | Login |
| `devices` | unique `installation_id`; partial unique user aktif | Device binding |
| `zones` | unique `(building_id, code)` | Kode zona |
| `checkpoints` | unique `code`; index `zone_id, is_active` | Lookup checkpoint |
| `patrol_route_checkpoints` | unique `(route_id, checkpoint_id)` dan `(route_id, sequence_no)` | Integritas rute |
| `schedule_assignments` | index `(guard_id, planned_start_at)` | Jadwal satpam |
| `duty_sessions` | partial unique `guard_id WHERE status='active'` | Satu shift aktif |
| `patrol_sessions` | index `(guard_id, started_at_server)` | Histori patroli |
| `patrol_events` | unique `(device_id, local_sequence)`; index session dan received time | Idempotensi dan histori |
| `incidents` | unique `report_number`; index `(priority, status, reported_at_server)` | Inbox supervisor |
| `incident_recipients` | unique `(incident_id, user_id)`; index `(user_id, acknowledged_at)` | Broadcast dan acknowledgement |
| `sync_receipts` | unique `event_id`; unique `(device_id, local_sequence)` | Deduplication |
| `sync_changes` | PK `change_id`; index `created_at` bila diperlukan | Pull cursor |
| `audit_logs` | index `(subject_type, subject_id, created_at)` | Audit per entitas |

Jangan membuat index pada setiap kolom. Ukur query yang benar-benar digunakan, lalu tambahkan index setelah memeriksa `EXPLAIN ANALYZE`.

---

## 5. Database lokal Flutter (Drift/SQLite)

Database lokal bukan salinan seluruh PostgreSQL. Simpan hanya data yang diperlukan perangkat untuk menjalankan tugas, membaca status, dan menyinkronkan aktivitas.

### 5.1 Tabel lokal

| Tabel lokal | Tujuan |
|---|---|
| `local_profile` | ID user, nama tampilan, role, masa berlaku offline lease |
| `local_device` | ID perangkat dan instalasi |
| `cached_schedules` | Jadwal yang sudah diunduh |
| `cached_assignments` | Assignment milik satpam |
| `cached_shifts` | Definisi shift |
| `cached_routes` | Metadata route dan versi |
| `cached_route_checkpoints` | Snapshot checkpoint per route |
| `cached_buildings` | Master gedung |
| `cached_zones` | Master zona |
| `cached_checkpoints` | Data QR dan aturan checkpoint |
| `cached_qr_keys` | Public key untuk QR validation |
| `local_duty_sessions` | Shift yang dimulai pada perangkat |
| `local_patrol_sessions` | Sesi patroli lokal |
| `local_session_checkpoints` | Snapshot checklist sesi |
| `local_events` | Event lokal append-only |
| `local_media` | Metadata file foto lokal |
| `outbox_events` | Antrean event ke server |
| `outbox_uploads` | Antrean file/media |
| `inbox_incidents` | Laporan server, khususnya urgent |
| `inbox_recipients` | Status acknowledgement |
| `sync_state` | Cursor dan timestamp sync |
| `local_face_templates` | Referensi template terenkripsi, bukan plaintext |

### 5.2 File lokal

Foto disimpan dalam direktori privat aplikasi. Database menyimpan path relatif, hash, ukuran, dan status upload.

Contoh:

```text
app-private/
├── evidence/
│   ├── patrol/{patrol_session_id}/{media_id}.jpg
│   └── incidents/{incident_id}/{media_id}.jpg
├── biometric/
│   └── encrypted-template.bin
├── temp/
└── logs/
```

Jangan menyimpan file ke public gallery secara default. Jangan menyimpan template wajah sebagai JSON plaintext.

### 5.3 Versi schema lokal

Drift schema harus memiliki migration version. Setiap perubahan tabel lokal harus memiliki migrasi yang diuji pada database lama yang berisi antrean belum tersinkron. Jangan menghapus atau mereset database saat upgrade aplikasi.

---

## 6. Aturan integritas lintas domain

1. Satpam hanya dapat memiliki satu duty session aktif di server.
2. Satu duty session dapat memiliki beberapa patrol session berurutan.
3. Satu patrol session hanya menggunakan satu snapshot route.
4. Fixed route memvalidasi urutan; flexible route memvalidasi kelengkapan checkpoint wajib.
5. Scan QR yang sama berulang tidak otomatis dihitung sebagai kunjungan baru; aturan repeat visit harus eksplisit.
6. Laporan dapat dibuat di dalam atau di luar patrol session.
7. Broadcast urgent menggunakan snapshot penerima dari duty session aktif saat laporan diterima server.
8. Acknowledgement tidak mengubah status penyelesaian incident.
9. Foto lokal tidak dihapus sampai server mengonfirmasi hash dan penyimpanan file.
10. Event yang sudah diterima tidak diedit; koreksi dicatat sebagai event/action baru.
11. Semua perubahan status incident menghasilkan `incident_actions` dan audit log.
12. Semua dokumen yang diterbitkan mempunyai versi immutable.

---

## 7. Urutan migration Laravel

Migration dibuat dalam urutan yang menghormati foreign key:

1. Laravel framework tables: `cache`, `jobs`, `failed_jobs`, `personal_access_tokens` bila digunakan.
2. `users`.
3. `guards`, `devices`, `device_sessions`.
4. `buildings`, `zones`, `checkpoints`, `qr_signing_keys`.
5. `patrol_routes`, `patrol_route_checkpoints`.
6. `shifts`, `patrol_schedules`, `schedule_assignments`.
7. `duty_sessions`, `patrol_sessions`, `patrol_session_checkpoints`.
8. `patrol_events`.
9. `media_assets`, `patrol_event_media`.
10. `face_verifications`.
11. `incidents`, `incident_recipients`, `incident_actions`.
12. `document_sequences`, `incident_documents`, `incident_document_versions`.
13. `sync_receipts`, `sync_changes`, `device_sync_cursors`.
14. `audit_logs`.

Setiap migration wajib memiliki index dan constraint yang relevan. Partial index PostgreSQL dapat dibuat melalui raw SQL pada migration Laravel jika schema builder tidak mengekspresikannya dengan tepat.

---

## 8. Seed data dan environment

Seed awal:

- Satu akun supervisor awal dengan password yang wajib diganti saat deployment.
- Role/permission default bila dipakai.
- Contoh shift, bukan data operasional permanen.
- Kategori incident dan konfigurasi priority.
- Konfigurasi satu site/kompleks.

Jangan commit password, private key QR, FCM credential, atau storage secret ke repository. Gunakan environment secret pada server.

---

## 9. Backup, retensi, dan privasi

- Backup PostgreSQL harian dan uji restore berkala.
- Object storage harus memiliki lifecycle/backup tersendiri.
- Simpan hash file untuk pemeriksaan integritas.
- Atur retensi bukti foto, dokumen, audit log, dan metadata biometrik secara terpisah.
- Face template tetap lokal dan memiliki prosedur penghapusan saat satpam keluar atau perangkat dicabut.
- Retensi final harus disetujui pemilik proses dan disesuaikan dengan kebijakan organisasi serta UU PDP.

---

## 10. Acceptance criteria fondasi database

Fondasi database dianggap siap ketika:

- [ ] Semua tabel domain utama telah dimigrasikan.
- [ ] Foreign key, unique constraint, check constraint dan index telah diuji.
- [ ] Tidak ada cascade delete yang menghapus histori penting.
- [ ] Satu guard tidak dapat memiliki dua duty session aktif.
- [ ] Satu device tidak dapat diikat ke lebih dari satu akun aktif bila kebijakan satu perangkat dipakai.
- [ ] Snapshot route tersimpan saat patrol session dibuat.
- [ ] Event dan sync receipt memiliki unique constraint idempotensi.
- [ ] Incident urgent memiliki snapshot recipient.
- [ ] Dokumen PDF mendukung versioning immutable.
- [ ] Schema Drift memiliki versi dan migration test.
- [ ] Backup dan restore PostgreSQL serta object storage sudah diuji.
- [ ] Tidak ada face embedding/template pada tabel server.

---

## 11. Keputusan yang perlu dikunci sebelum migration final

1. Apakah satu satpam benar-benar dibatasi satu HP aktif, atau boleh dua perangkat dengan mekanisme primary device?
2. Apakah semua checkpoint wajib foto, atau hanya checkpoint tertentu? Desain mendukung konfigurasi per checkpoint.
3. Apakah satpam dapat memulai patroli ad-hoc tanpa assignment? Rancangan mengizinkan `assignment_id` nullable, tetapi harus disepakati.
4. Berapa lama offline lease berlaku? Default usulan 24 jam, perlu diuji.
5. Berapa lama foto dan laporan disimpan? Perlu keputusan kebijakan retensi.
6. Apakah supervisor boleh membuka kembali incident yang sudah closed? Rancangan mendukung melalui action audit.

