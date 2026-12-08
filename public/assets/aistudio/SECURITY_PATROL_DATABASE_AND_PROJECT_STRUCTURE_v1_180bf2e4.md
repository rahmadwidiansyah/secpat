# Security Patrol Management System
## Database Plan & Project Directory Blueprint v1.0

**Status:** Design baseline sebelum implementasi  
**Platform:** Android (Flutter) + Laravel API + Vue 3 Web Dashboard  
**Database server:** PostgreSQL  
**Offline database:** SQLite melalui Drift  
**Model operasional:** Satu kompleks kantor, 2–3 gedung, patroli individu, satu supervisor pusat, rute fixed/flexible, laporan urgent untuk semua satpam yang sedang bertugas.

---

# 1. Keputusan arsitektur

## 1.1 Bentuk repository

Gunakan **monorepo dengan tiga aplikasi yang dapat dibangun dan dirilis secara independen**. Monorepo dipilih agar kontrak API, dokumentasi, dan keputusan data tidak menyimpang antara backend, mobile, dan dashboard.

```text
security-patrol/
├── apps/
│   ├── server/                 # Laravel REST API + worker
│   ├── mobile/                 # Flutter Android app
│   └── dashboard/              # Vue 3 supervisor web app
├── packages/
│   └── api-contracts/          # OpenAPI, JSON schemas, generated types
├── docs/                       # PRD, ERD, API, ADR, runbook
├── infra/                      # Docker, reverse proxy, deployment, backup
├── scripts/                    # Developer and maintenance scripts
├── .editorconfig
├── .gitignore
├── README.md
└── Makefile                    # Optional command shortcuts
```

### Kenapa tiga aplikasi dipisahkan?

- Flutter dapat dibangun dan dirilis tanpa membangun dashboard.
- Dashboard mempunyai siklus pengembangan sendiri.
- Laravel menjadi satu-satunya pemilik business logic dan sumber data utama.
- Kontrak API berada di lokasi bersama dan menjadi acuan semua aplikasi.
- Ketiga aplikasi tetap dapat berada dalam satu Git repository.

**Pilihan frontend dashboard pada blueprint ini adalah Vue 3 SPA + TypeScript + Vite**, bukan Inertia. Ini membuat `apps/dashboard` benar-benar menjadi project terpisah. Jika nantinya diputuskan tetap menggunakan Inertia, dashboard tidak lagi menjadi aplikasi independen: sumber Vue akan dipindahkan ke `apps/server/resources/js` dan dikelola oleh build Laravel.

## 1.2 Batas tanggung jawab

| Komponen | Tanggung jawab | Tidak boleh menjadi pemilik |
|---|---|---|
| Laravel server | Validasi final, autentikasi, otorisasi, jadwal, status laporan, broadcast, nomor dokumen, sinkronisasi, audit | Template wajah lokal atau state UI |
| Flutter | UI satpam, scan QR, kamera, GPS, verifikasi wajah on-device, database lokal, antrean offline | Keputusan final status server atau daftar penerima broadcast |
| Web dashboard | Mengelola master data, jadwal, patroli, insiden, tindak lanjut, dokumen dan laporan | Business rules yang hanya berlaku di browser |
| PostgreSQL | Sumber data operasional utama dan audit | Foto binary berukuran besar atau embedding wajah |
| Object storage | File foto dan PDF | Metadata relasional operasional |
| API contracts | Definisi request, response, event dan error | Implementasi business logic |

## 1.3 Alur data tingkat tinggi

```mermaid
flowchart TB
    M[Flutter Android] -->|REST API / Sync| API[Laravel API]
    D[Vue Supervisor Dashboard] -->|HTTPS / Sanctum SPA Session| API
    M <--> L[(Drift / SQLite lokal)]
    API --> DB[(PostgreSQL)]
    API --> S3[(Private Object Storage)]
    API --> Q[Laravel Queue Worker]
    Q --> FCM[Firebase Cloud Messaging]
    Q --> S3
    API --> DB
```

**Aturan inti:** PostgreSQL adalah sumber data server. Saat offline, database lokal menjadi sumber data operasional sementara di perangkat. Repository Flutter menyembunyikan perbedaan sumber lokal dan remote dari UI. Pola ini mengikuti panduan offline-first Flutter dan Android: data layer menggabungkan local data source dan network data source, sementara operasi penting harus tetap dapat berjalan tanpa jaringan.

---

# 2. Standar database

## 2.1 Database server

- Engine: PostgreSQL.
- Schema default: `public`.
- Primary key: UUID untuk seluruh record bisnis yang dibuat aplikasi.
- Cursor sinkronisasi: `BIGINT` monotonik dari server.
- Waktu: `TIMESTAMPTZ`, disimpan dalam UTC; tampilan menggunakan `Asia/Jakarta`.
- Koordinat: `NUMERIC(10,7)` untuk latitude/longitude dan `NUMERIC(8,2)` untuk akurasi meter.
- Metadata terstruktur: `JSONB` hanya untuk payload event atau snapshot yang memang bervariasi, bukan untuk menggantikan kolom relasional utama.
- Status: `VARCHAR` dengan `CHECK` constraint, bukan PostgreSQL ENUM, agar perubahan status lebih mudah melalui migration.
- Penghapusan: master data dinonaktifkan (`is_active`/`status`), bukan dihapus jika sudah dipakai transaksi.
- Relasi transaksi dan audit: utamakan `ON DELETE RESTRICT`.

## 2.2 Aturan waktu

Simpan dua kelompok waktu jika aktivitas dapat terjadi offline:

- `*_at_device`: waktu yang dicatat perangkat ketika aktivitas terjadi.
- `*_at_server` atau `received_at_server`: waktu yang diterima/dicatat server.

Waktu perangkat berguna untuk kronologi, tetapi tidak boleh dianggap sebagai waktu yang sepenuhnya tepercaya. Server perlu dapat menandai perbedaan waktu yang tidak wajar.

## 2.3 Penamaan

- Tabel dan kolom: `snake_case`, plural untuk tabel.
- UUID lokal dan server: format UUID v4/v7; UUID dari perangkat dibuat sebelum sync.
- Boolean: awalan `is_`, `has_`, atau `requires_`.
- Timestamp: akhiran `_at`.
- Foreign key: `<singular_entity>_id`, misalnya `guard_user_id` bila perlu membedakan dari user lain.

## 2.4 Soft delete dan audit

- Jangan menggunakan soft delete untuk event patroli, bukti, laporan insiden, acknowledgement, dokumen, atau audit log.
- Untuk master data yang sudah digunakan, gunakan `is_active=false` atau status `inactive`.
- Koreksi data operasional dilakukan melalui action/event koreksi dengan actor, waktu, alasan, dan referensi record asal.
- Dokumen yang sudah dipublikasikan immutable; revisi menghasilkan versi baru.

---

# 3. Rencana database PostgreSQL

Tabel dikelompokkan berdasarkan domain. Nama berikut menjadi baseline; ERD v1 perlu diselaraskan dengan daftar ini sebelum migration dibuat.

## 3.1 Identity dan perangkat

### `users`

| Kolom | Tipe | Aturan / tujuan |
|---|---|---|
| `id` | UUID PK | ID akun |
| `name` | VARCHAR(150) | Nama lengkap |
| `username` | VARCHAR(80) UNIQUE | Login ID utama; cocok untuk petugas yang tidak memiliki email kantor |
| `email` | VARCHAR(190) NULL UNIQUE | Email opsional |
| `phone` | VARCHAR(30) NULL | Nomor kontak |
| `password` | VARCHAR(255) | Password hash Laravel, bukan plaintext |
| `role` | VARCHAR(30) | `supervisor` atau `guard` pada MVP |
| `status` | VARCHAR(30) | `active`, `inactive`, `suspended` |
| `last_login_at` | TIMESTAMPTZ NULL | Audit login |
| `created_at`, `updated_at` | TIMESTAMPTZ | Timestamps |

### `guards`

| Kolom | Tipe | Aturan / tujuan |
|---|---|---|
| `id` | UUID PK | ID profil satpam |
| `user_id` | UUID FK UNIQUE | Relasi satu profil per akun |
| `employee_number` | VARCHAR(50) UNIQUE | Nomor pegawai internal |
| `hired_at` | DATE NULL | Tanggal mulai bertugas |
| `notes` | TEXT NULL | Catatan administratif non-sensitif |
| `created_at`, `updated_at` | TIMESTAMPTZ | Timestamps |

### `devices`

| Kolom | Tipe | Aturan / tujuan |
|---|---|---|
| `id` | UUID PK | ID perangkat di server |
| `user_id` | UUID FK | Pemilik akun |
| `device_uuid` | UUID UNIQUE | ID instalasi/perangkat yang dibuat aplikasi |
| `device_name` | VARCHAR(120) | Label yang dikenali pengguna |
| `platform` | VARCHAR(20) | MVP: `android` |
| `manufacturer` | VARCHAR(100) NULL | Vendor |
| `model` | VARCHAR(100) NULL | Model HP |
| `app_version` | VARCHAR(40) NULL | Versi aplikasi |
| `public_key` | TEXT NULL | Public key perangkat jika device key-pair diterapkan |
| `key_fingerprint` | VARCHAR(128) NULL | Fingerprint public key |
| `fcm_token` | TEXT NULL | Token push terkini; perlakukan sebagai rahasia |
| `status` | VARCHAR(20) | `pending`, `active`, `revoked` |
| `last_seen_at` | TIMESTAMPTZ NULL | Aktivitas terakhir yang diketahui server |
| `registered_at` | TIMESTAMPTZ | Waktu registrasi |
| `revoked_at` | TIMESTAMPTZ NULL | Waktu pencabutan |

**Constraint penting:** untuk MVP, maksimal satu perangkat berstatus `active` per user. Gunakan PostgreSQL partial unique index `UNIQUE(user_id) WHERE status = 'active'`. Jika kebijakan BYOD nantinya mengizinkan dua HP, constraint ini dapat diubah.

Tabel standar Laravel yang juga digunakan:

- `personal_access_tokens`: token Sanctum untuk aplikasi mobile.
- `password_reset_tokens`: reset password bila fitur email diaktifkan.
- `sessions`: session web dashboard jika menggunakan Sanctum SPA cookie authentication.

## 3.2 Lokasi dan checkpoint

### `buildings`

`id UUID PK`, `code VARCHAR(30) UNIQUE`, `name VARCHAR(120)`, `description TEXT NULL`, `is_active BOOLEAN`, timestamps.

### `zones`

`id UUID PK`, `building_id UUID FK`, `code VARCHAR(30)`, `name VARCHAR(120)`, `floor_label VARCHAR(40) NULL`, `description TEXT NULL`, `is_active BOOLEAN`, timestamps.

Constraint: `UNIQUE(building_id, code)`.

### `checkpoints`

| Kolom | Tipe | Aturan / tujuan |
|---|---|---|
| `id` | UUID PK | ID checkpoint |
| `zone_id` | UUID FK | Zona lokasi |
| `code` | VARCHAR(40) UNIQUE | Kode checkpoint |
| `name` | VARCHAR(150) | Nama tampilan |
| `location_description` | TEXT NULL | Petunjuk lokasi |
| `latitude`, `longitude` | NUMERIC(10,7) NULL | Koordinat referensi, boleh null untuk indoor |
| `gps_radius_m` | NUMERIC(8,2) NULL | Radius toleransi jika GPS layak digunakan |
| `requires_photo` | BOOLEAN | Default dokumentasi lokasi |
| `is_active` | BOOLEAN | Status penggunaan |
| `created_at`, `updated_at` | TIMESTAMPTZ | Timestamps |

### `checkpoint_qr_codes`

`id UUID PK`, `checkpoint_id UUID FK`, `public_id VARCHAR(100) UNIQUE`, `key_id VARCHAR(50)`, `version INTEGER`, `status VARCHAR(20)`, `issued_by_user_id UUID FK`, `activated_at TIMESTAMPTZ`, `revoked_at TIMESTAMPTZ NULL`, timestamps.

Catatan keamanan:

- Private signing key hanya di backend/secret manager.
- Aplikasi mobile menyimpan public key untuk verifikasi offline.
- QR memuat identitas checkpoint, versi, key ID dan signature.
- QR statis tetap dapat difoto/disalin; signature menjamin integritas payload, bukan kehadiran fisik. Gabungkan dengan GPS yang layak, bukti kamera, rute dan audit.

### `checkpoint_checklist_items`

`id UUID PK`, `checkpoint_id UUID FK`, `item_key VARCHAR(60)`, `label VARCHAR(180)`, `description TEXT NULL`, `is_required BOOLEAN`, `sort_order INTEGER`, `is_active BOOLEAN`, timestamps.

Constraint: `UNIQUE(checkpoint_id, item_key)`.

## 3.3 Rute dan jadwal

### `patrol_routes`

`id UUID PK`, `code VARCHAR(40) UNIQUE`, `name VARCHAR(150)`, `description TEXT NULL`, `sequence_mode VARCHAR(20)`, `version INTEGER DEFAULT 1`, `selfie_min INTEGER DEFAULT 0`, `selfie_max INTEGER DEFAULT 0`, `is_active BOOLEAN`, `created_by_user_id UUID FK`, timestamps.

Nilai `sequence_mode`: `fixed` atau `flexible`. `selfie_min` dan `selfie_max` hanya menjadi konfigurasi frekuensi permintaan selfie. Jadwal random yang sebenarnya dibuat/ditentukan dengan mekanisme yang tervalidasi, bukan angka probabilitas yang dihitung UI.

### `patrol_route_checkpoints`

`id UUID PK`, `route_id UUID FK`, `checkpoint_id UUID FK`, `sequence_order INTEGER`, `is_required BOOLEAN`, `photo_required BOOLEAN`, `minimum_dwell_seconds INTEGER DEFAULT 0`, timestamps.

Constraint: `UNIQUE(route_id, checkpoint_id)` dan `UNIQUE(route_id, sequence_order)`.

### `shifts`

`id UUID PK`, `code VARCHAR(30) UNIQUE`, `name VARCHAR(100)`, `starts_at TIME`, `ends_at TIME`, `crosses_midnight BOOLEAN`, `is_active BOOLEAN`, timestamps.

### `patrol_schedules`

`id UUID PK`, `shift_id UUID FK`, `created_by_user_id UUID FK`, `duty_date DATE`, `starts_at TIMESTAMPTZ`, `ends_at TIMESTAMPTZ`, `check_in_opens_at TIMESTAMPTZ NULL`, `early_start_minutes INTEGER`, `late_grace_minutes INTEGER`, `status VARCHAR(20)`, `notes TEXT NULL`, timestamps.

Jadwal menyimpan waktu aktual bertanggal. `shifts` hanya template jam kerja.

### `schedule_assignments`

`id UUID PK`, `schedule_id UUID FK`, `guard_user_id UUID FK`, `route_id UUID FK`, `expected_patrol_count INTEGER`, `status VARCHAR(20)`, `created_at`, `updated_at`.

Constraint: `UNIQUE(schedule_id, guard_user_id)`. Satu assignment menunjuk satu satpam karena patroli dilakukan individu.

## 3.4 Shift duty dan pelaksanaan patroli

### `duty_sessions`

| Kolom | Tipe | Aturan / tujuan |
|---|---|---|
| `id` | UUID PK | ID kehadiran shift |
| `assignment_id` | UUID FK UNIQUE | Sumber penugasan |
| `guard_user_id` | UUID FK | Satpam yang check-in |
| `device_id` | UUID FK | Perangkat saat check-in |
| `check_in_at_device` | TIMESTAMPTZ | Waktu HP |
| `check_in_at_server` | TIMESTAMPTZ NULL | Diisi ketika server menerima |
| `check_out_at_device` | TIMESTAMPTZ NULL | Waktu HP |
| `check_out_at_server` | TIMESTAMPTZ NULL | Waktu server |
| `status` | VARCHAR(20) | `active`, `completed`, `exception` |
| `exception_note` | TEXT NULL | Alasan khusus |
| `created_at`, `updated_at` | TIMESTAMPTZ | Timestamps |

Constraint: satu duty session aktif per satpam melalui partial unique index `UNIQUE(guard_user_id) WHERE status = 'active'`.

### `patrol_sessions`

`id UUID PK`, `duty_session_id UUID FK`, `route_id UUID FK`, `route_version_snapshot INTEGER`, `run_number INTEGER`, `sequence_mode_snapshot VARCHAR(20)`, `started_at_device TIMESTAMPTZ`, `started_at_server TIMESTAMPTZ NULL`, `completed_at_device TIMESTAMPTZ NULL`, `completed_at_server TIMESTAMPTZ NULL`, `status VARCHAR(20)`, `completion_summary JSONB NULL`, timestamps.

Constraint: `UNIQUE(duty_session_id, run_number)` dan maksimal satu sesi patroli `in_progress` per duty session melalui partial unique index.

### `patrol_session_checkpoints`

Tabel snapshot checkpoint saat sesi dimulai. Simpan paling sedikit:

- `id UUID PK`
- `patrol_session_id UUID FK`
- `checkpoint_id UUID FK`
- `source_route_checkpoint_id UUID NULL`
- `checkpoint_code_snapshot VARCHAR(40)`
- `checkpoint_name_snapshot VARCHAR(150)`
- `zone_name_snapshot VARCHAR(120) NULL`
- `building_name_snapshot VARCHAR(120) NULL`
- `planned_order INTEGER`
- `is_required BOOLEAN`
- `photo_required BOOLEAN`
- `minimum_dwell_seconds INTEGER`
- `status VARCHAR(20)`
- `visited_at_device TIMESTAMPTZ NULL`
- timestamps

Constraint: `UNIQUE(patrol_session_id, checkpoint_id)`. Snapshot memastikan perubahan master route/checkpoint tidak merusak histori sesi yang sudah dimulai.

### `patrol_events`

| Kolom | Tipe | Aturan / tujuan |
|---|---|---|
| `id` | UUID PK | ID event dibuat di perangkat |
| `patrol_session_id` | UUID FK | Sesi patroli |
| `session_checkpoint_id` | UUID FK NULL | Checkpoint terkait |
| `actor_user_id` | UUID FK | Satpam |
| `device_id` | UUID FK | Perangkat pembuat event |
| `local_sequence` | BIGINT | Nomor urut event per perangkat |
| `event_type` | VARCHAR(50) | Jenis aktivitas |
| `validation_status` | VARCHAR(30) | Hasil validasi server |
| `validation_reason` | TEXT NULL | Alasan warning/reject |
| `occurred_at_device` | TIMESTAMPTZ | Waktu perangkat |
| `received_at_server` | TIMESTAMPTZ NULL | Waktu diterima |
| `latitude`, `longitude` | NUMERIC(10,7) NULL | Posisi event |
| `gps_accuracy_m` | NUMERIC(8,2) NULL | Akurasi GPS |
| `payload` | JSONB NULL | Detail event yang spesifik |
| `created_at` | TIMESTAMPTZ | Waktu record server |

Constraint: `UNIQUE(device_id, local_sequence)`. Event bersifat append-only. Jangan mengubah event asli untuk memperbaiki kesalahan; buat event koreksi dengan alasan.

Jenis event baseline: `patrol_started`, `qr_scanned`, `checkpoint_photo_captured`, `checklist_submitted`, `selfie_challenge`, `face_verified`, `face_verification_failed`, `checkpoint_skipped`, `exception_recorded`, `patrol_completed`.

### `patrol_checklist_results`

`id UUID PK`, `session_checkpoint_id UUID FK`, `checklist_item_id UUID FK NULL`, `item_key_snapshot VARCHAR(60)`, `label_snapshot VARCHAR(180)`, `result VARCHAR(30)`, `note TEXT NULL`, `checked_at_device TIMESTAMPTZ`, timestamps.

Nilai result: `pass`, `fail`, `not_applicable`.

## 3.5 Media dan biometrik

### `media_assets`

`id UUID PK`, `uploaded_by_user_id UUID FK`, `device_id UUID FK`, `storage_disk VARCHAR(40)`, `storage_key TEXT`, `original_filename VARCHAR(255)`, `mime_type VARCHAR(100)`, `size_bytes BIGINT`, `sha256 CHAR(64)`, `source VARCHAR(30)`, `latitude NUMERIC(10,7) NULL`, `longitude NUMERIC(10,7) NULL`, `gps_accuracy_m NUMERIC(8,2) NULL`, `captured_at_device TIMESTAMPTZ NULL`, `received_at_server TIMESTAMPTZ NULL`, `storage_status VARCHAR(20)`, timestamps.

File binary disimpan di private object storage, bukan PostgreSQL. `storage_key` tidak boleh berupa URL publik permanen. Gunakan URL sementara/presigned URL untuk akses berizin.

### Tabel relasi media

- `patrol_event_media`: `id`, `patrol_event_id`, `media_asset_id`, `media_role`, `caption`.
- `incident_attachments`: `id`, `incident_id`, `media_asset_id`, `attachment_type`, `caption`.
- `incident_action_media`: `id`, `incident_action_id`, `media_asset_id`, `media_role`.

Pada ketiga tabel tersebut, pasang unique constraint pada pasangan FK agar file tidak terhubung dua kali secara tidak sengaja.

### `face_verifications`

`id UUID PK`, `guard_user_id UUID FK`, `device_id UUID FK`, `duty_session_id UUID FK NULL`, `patrol_session_id UUID FK NULL`, `patrol_event_id UUID FK NULL`, `purpose VARCHAR(30)`, `result VARCHAR(20)`, `liveness_result VARCHAR(20)`, `model_version VARCHAR(80)`, `threshold_profile VARCHAR(60)`, `performed_at_device TIMESTAMPTZ`, `received_at_server TIMESTAMPTZ NULL`, timestamps.

**Tidak ada kolom embedding, template, atau foto wajah mentah.** Face template tetap di penyimpanan lokal terenkripsi perangkat. Server hanya menerima hasil dan metadata minimum. `similarity_score` sebaiknya tidak dikirim secara default; bila benar-benar diperlukan untuk evaluasi model, lakukan penilaian privasi/retensi terlebih dahulu.

## 3.6 Incident management

### `incident_categories`

`id UUID PK`, `code VARCHAR(40) UNIQUE`, `name VARCHAR(120)`, `description TEXT NULL`, `is_active BOOLEAN`, timestamps.

Contoh kategori: fasilitas, akses/pintu, kebakaran, keselamatan, aktivitas mencurigakan, kehilangan, lainnya.

### `incident_priorities`

`id UUID PK`, `code VARCHAR(30) UNIQUE`, `name VARCHAR(80)`, `severity_order SMALLINT`, `broadcast_to_on_duty BOOLEAN`, `requires_acknowledgement BOOLEAN`, `is_active BOOLEAN`, timestamps.

Baseline: `INFO`, `NORMAL`, `IMPORTANT`, `URGENT`. Server menentukan kebijakan broadcast; aplikasi satpam tidak boleh menentukan penerima.

### `incidents`

`id UUID PK`, `report_number VARCHAR(60) UNIQUE NULL`, `reporter_user_id UUID FK`, `duty_session_id UUID FK NULL`, `patrol_session_id UUID FK NULL`, `category_id UUID FK`, `priority_id UUID FK`, `building_id UUID FK NULL`, `zone_id UUID FK NULL`, `checkpoint_id UUID FK NULL`, `title VARCHAR(180)`, `description TEXT`, `status VARCHAR(30)`, `occurred_at_device TIMESTAMPTZ NULL`, `reported_at_device TIMESTAMPTZ`, `received_at_server TIMESTAMPTZ NULL`, `latitude NUMERIC(10,7) NULL`, `longitude NUMERIC(10,7) NULL`, `gps_accuracy_m NUMERIC(8,2) NULL`, `resolved_at TIMESTAMPTZ NULL`, `closed_at TIMESTAMPTZ NULL`, timestamps.

`report_number` boleh NULL saat laporan masih offline. Server menerbitkan nomor resmi saat laporan pertama diterima. UUID tetap menjadi identitas stabil sebelum dan sesudah sync.

### `incident_recipients`

`id UUID PK`, `incident_id UUID FK`, `user_id UUID FK`, `duty_session_id UUID FK`, `notification_status VARCHAR(20)`, `provider_message_id VARCHAR(150) NULL`, `queued_at TIMESTAMPTZ NULL`, `sent_at TIMESTAMPTZ NULL`, `acknowledged_at TIMESTAMPTZ NULL`, `last_error TEXT NULL`, timestamps.

Constraint: `UNIQUE(incident_id, user_id)`. Baris penerima adalah snapshot siapa yang ditargetkan saat laporan urgent diterima server. Status terkirim dan acknowledgement adalah dua hal berbeda.

### `incident_assignments`

`id UUID PK`, `incident_id UUID FK`, `assigned_to_user_id UUID FK`, `assigned_by_user_id UUID FK`, `status VARCHAR(30)`, `assigned_at TIMESTAMPTZ`, `completed_at TIMESTAMPTZ NULL`, `notes TEXT NULL`, timestamps.

Riwayat penugasan baru ditambahkan; jangan menimpa assignment lama tanpa audit.

### `incident_actions`

`id UUID PK`, `incident_id UUID FK`, `actor_user_id UUID FK`, `action_type VARCHAR(40)`, `note TEXT NULL`, `metadata JSONB NULL`, `created_at TIMESTAMPTZ`.

Contoh action: `verified`, `priority_changed`, `assigned`, `status_changed`, `resolution_recorded`, `closed`, `reopened`.

### `incident_documents`

`id UUID PK`, `incident_id UUID FK`, `generated_by_user_id UUID FK`, `media_asset_id UUID FK`, `supersedes_document_id UUID FK NULL`, `document_number VARCHAR(80) UNIQUE`, `version INTEGER`, `content_snapshot JSONB`, `sha256 CHAR(64)`, `status VARCHAR(20)`, `generated_at TIMESTAMPTZ`, timestamps.

Constraint: `UNIQUE(incident_id, version)`. Setiap revisi PDF menjadi record baru dan menunjuk dokumen sebelumnya melalui `supersedes_document_id`.

### `document_sequences`

`id UUID PK`, `sequence_key VARCHAR(80) UNIQUE`, `period_key VARCHAR(20)`, `last_number BIGINT`, `updated_at TIMESTAMPTZ`.

Dipakai untuk menerbitkan nomor laporan/dokumen secara aman dengan transaksi database. Jangan membuat nomor resmi memakai counter lokal HP.

## 3.7 Sinkronisasi dan audit

### `sync_receipts`

`id UUID PK`, `device_id UUID FK`, `client_event_uuid UUID`, `local_sequence BIGINT`, `entity_type VARCHAR(60)`, `result_code VARCHAR(30)`, `payload_sha256 CHAR(64)`, `received_at TIMESTAMPTZ`.

Constraint: `UNIQUE(device_id, client_event_uuid)` dan `UNIQUE(device_id, local_sequence)`. Bila UUID yang sama dikirim ulang dengan hash sama, kembalikan ACK sebelumnya. Bila hash berbeda, reject dan catat security/audit event.

### `sync_changes`

`cursor BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY`, `entity_type VARCHAR(60)`, `entity_id UUID`, `change_type VARCHAR(30)`, `payload JSONB`, `created_at TIMESTAMPTZ`.

Tabel ini menjadi change feed untuk mobile pull sync. Cursor monotonik lebih aman daripada hanya mengandalkan filter `updated_at`, karena beberapa perubahan dapat mempunyai timestamp yang sama. Payload hanya berisi field yang boleh dikonsumsi mobile.

### `device_sync_cursors`

`id UUID PK`, `device_id UUID FK UNIQUE`, `last_pull_cursor BIGINT DEFAULT 0`, `last_successful_sync_at TIMESTAMPTZ NULL`, `updated_at TIMESTAMPTZ`.

### `audit_logs`

`id UUID PK`, `actor_user_id UUID FK NULL`, `device_id UUID FK NULL`, `action VARCHAR(100)`, `subject_type VARCHAR(100)`, `subject_id UUID NULL`, `before_values JSONB NULL`, `after_values JSONB NULL`, `request_id VARCHAR(100) NULL`, `ip_address INET NULL`, `created_at TIMESTAMPTZ`.

Jangan menyimpan password, bearer token, FCM token, secret QR private key, embedding atau foto mentah dalam audit JSON.

---

# 4. Constraint dan index PostgreSQL wajib

| Tabel | Constraint / index |
|---|---|
| `users` | Unique `username`; unique nullable `email` |
| `guards` | Unique `user_id`, unique `employee_number` |
| `devices` | Unique `device_uuid`; partial unique active device per `user_id` |
| `zones` | Unique `(building_id, code)` |
| `checkpoints` | Unique `code`; index `zone_id`, `is_active` |
| `checkpoint_qr_codes` | Unique `public_id`; index `(checkpoint_id, status)` |
| `patrol_route_checkpoints` | Unique `(route_id, checkpoint_id)` dan `(route_id, sequence_order)` |
| `schedule_assignments` | Unique `(schedule_id, guard_user_id)`; index `guard_user_id` |
| `duty_sessions` | Unique `assignment_id`; partial unique active session per guard |
| `patrol_sessions` | Unique `(duty_session_id, run_number)`; partial unique in-progress session per duty |
| `patrol_session_checkpoints` | Unique `(patrol_session_id, checkpoint_id)` |
| `patrol_events` | Unique `(device_id, local_sequence)`; index `(patrol_session_id, occurred_at_device)` |
| `incident_recipients` | Unique `(incident_id, user_id)`; index `(user_id, acknowledged_at)` |
| `incidents` | Unique nullable `report_number`; index `(status, priority_id, received_at_server)` |
| `incident_documents` | Unique `(incident_id, version)` dan unique `document_number` |
| `sync_receipts` | Unique `(device_id, client_event_uuid)` dan `(device_id, local_sequence)` |
| `sync_changes` | Primary cursor; index `(entity_type, entity_id)` |
| `audit_logs` | Index `(subject_type, subject_id, created_at)` dan `(actor_user_id, created_at)` |

Gunakan partial unique index PostgreSQL untuk batasan yang hanya berlaku pada row aktif. Validasi Laravel tetap dilakukan agar pesan ke pengguna jelas, tetapi constraint database menjadi penjaga konsistensi terakhir.

## 4.1 Foreign key delete policy

- Master data yang sudah digunakan: `RESTRICT` dan nonaktifkan record.
- Event patroli, laporan, dokumen, audit: jangan hard delete melalui aplikasi operasional.
- Relasi tabel penghubung yang hanya boleh ada selama parent draft masih ada dapat memakai `CASCADE` secara selektif.
- Penghapusan media harus melalui proses retensi yang memeriksa semua referensi dan mencatat audit.

## 4.2 Database yang tidak perlu untuk MVP

Belum perlu Redis, Kafka, Elasticsearch, PostGIS, TimescaleDB, atau microservices. Koordinat GPS sederhana cukup disimpan sebagai numeric. Mulai dari PostgreSQL + Laravel database queue + private object storage. Tambahkan komponen lain hanya jika metrik penggunaan membuktikan kebutuhan.

---

# 5. Database lokal Flutter (Drift / SQLite)

Database lokal bukan salinan seluruh PostgreSQL. Isinya hanya data yang dibutuhkan petugas untuk tetap bekerja offline.

## 5.1 Kelompok tabel lokal

### Master cache

- `cached_buildings`
- `cached_zones`
- `cached_checkpoints`
- `cached_checkpoint_qr_keys`
- `cached_checkpoint_checklist_items`
- `cached_patrol_routes`
- `cached_route_checkpoints`
- `cached_shifts`
- `cached_patrol_schedules`
- `cached_schedule_assignments`
- `cached_incident_categories`
- `cached_incident_priorities`

Setiap master cache minimal mempunyai `server_id`, `version` atau `updated_at_server`, dan `is_active`. Aplikasi perlu tahu kapan data master terakhir diperbarui.

### Data operasional lokal

- `local_duty_sessions`
- `local_patrol_sessions`
- `local_patrol_session_checkpoints`
- `local_patrol_events`
- `local_checklist_results`
- `local_incidents`
- `local_incident_acknowledgements`
- `local_media_assets`

### Sinkronisasi lokal

- `outbox_operations`
- `sync_metadata`
- `sync_conflicts`
- `cached_urgent_incidents`

`outbox_operations` menyimpan `operation_id`, `entity_type`, `entity_id`, `operation_type`, `payload_json`, `local_sequence`, `status`, `attempt_count`, `next_retry_at`, `last_error`, `created_at`. Payload sensitif harus diminimalkan dan dienkripsi sesuai kebutuhan.

`local_media_assets` menyimpan `media_id`, `local_file_path`, `mime_type`, `size_bytes`, `sha256`, `capture_metadata_json`, `upload_status`, `retry_count`. File foto berada di direktori privat aplikasi, bukan public gallery.

## 5.2 Data yang tidak disimpan di database lokal biasa

- Face embedding/template tidak disimpan sebagai kolom Drift biasa.
- Simpan template wajah dalam file terenkripsi terpisah atau secure storage dengan kunci yang dilindungi Android Keystore.
- Bearer token disimpan melalui secure storage, bukan SQLite atau SharedPreferences.
- Signing private key perangkat tidak pernah diekspor dari Android Keystore.

## 5.3 Offline bootstrap dan masa berlaku

Aplikasi baru dapat menjalankan patroli offline setelah:

1. Satpam berhasil login online setidaknya sekali.
2. Perangkat terdaftar dan belum dicabut.
3. Jadwal, rute, checkpoint, QR public key, dan konfigurasi yang diperlukan sudah tersimpan lokal.
4. Server menerbitkan offline permit/tiket lokal bertanda tangan yang terikat ke user, device, dan masa berlaku.

Baseline awal masa berlaku offline permit: **24 jam**, dapat diubah setelah uji operasional. Setelah permit kedaluwarsa, aplikasi tidak boleh menganggap akun masih sah hanya karena cache lama tersedia. Aktivitas lokal yang sudah dibuat tetap disimpan untuk proses pemulihan/sync.

## 5.4 Local sync state machine

```text
pending -> syncing -> synced
              |
              +-> retry_wait -> syncing
              |
              +-> rejected -> needs_review
```

- `synced`: server telah memberikan ACK.
- `retry_wait`: error sementara seperti timeout atau koneksi.
- `rejected`: error permanen/validasi yang membutuhkan tindakan.
- Jangan menghapus file lokal sebelum server mengonfirmasi file tersimpan dan terverifikasi.

## 5.5 Konflik dan urutan

- Semua event memiliki UUID yang dibuat client.
- `local_sequence` meningkat pada setiap event di satu device.
- Event terlambat tetap diterima jika valid; jangan dibuang hanya karena nomor urut lebih kecil.
- Rute yang sudah menjadi snapshot sesi tidak berubah ketika master route diedit.
- Status laporan akhir ditentukan server. Local status hanya dapat menunjukkan `pending_sync` sampai server memberi hasil.
- Jika laporan urgent dibuat offline, broadcast baru terjadi saat server menerima laporan. Aplikasi lain tidak dapat menerima notifikasi ketika tidak ada koneksi.

---

# 6. API contract dan sinkronisasi

Dokumentasi kontrak disimpan di `packages/api-contracts` dan bukan ditulis terpisah secara manual oleh tiap frontend.

## 6.1 Endpoint utama

| Method | Endpoint | Kegunaan |
|---|---|---|
| POST | `/api/v1/auth/login` | Login mobile |
| POST | `/api/v1/auth/logout` | Logout mobile |
| GET | `/api/v1/auth/me` | Profil dan hak akses |
| POST | `/api/v1/devices/register` | Registrasi perangkat |
| POST | `/api/v1/duty-sessions/start` | Check-in shift |
| POST | `/api/v1/duty-sessions/{id}/end` | Check-out shift |
| POST | `/api/v1/patrol-sessions` | Mulai patroli |
| POST | `/api/v1/sync/push` | Push batch event/outbox |
| GET | `/api/v1/sync/pull?cursor={cursor}` | Pull perubahan server |
| POST | `/api/v1/media/upload-intents` | Membuat upload intent |
| POST | `/api/v1/media/{id}/complete` | Konfirmasi upload |
| POST | `/api/v1/incidents` | Membuat insiden |
| GET | `/api/v1/incidents/urgent` | Laporan urgent aktif |
| POST | `/api/v1/incidents/{id}/acknowledge` | Konfirmasi baca |

Route supervisor dipisahkan dengan prefix `/api/v1/admin` atau middleware permission khusus.

## 6.2 Aturan push

Push mengirim event/operasi yang telah disimpan lokal. Server:

1. Memeriksa token dan status device.
2. Memvalidasi UUID event dan idempotency receipt.
3. Memverifikasi bahwa user berhak membuat event untuk sesi terkait.
4. Memvalidasi payload, rute snapshot, QR signature, dan metadata yang tersedia.
5. Menyimpan event/incident beserta receipt dalam transaksi.
6. Mengembalikan hasil per event: `accepted`, `duplicate`, `rejected`, atau `needs_review`.

Jangan membuat satu push request raksasa yang berisi semua foto binary. Metadata dikirim melalui API; file di-upload terpisah.

## 6.3 Aturan pull

- Server mengembalikan perubahan dengan cursor lebih besar dari cursor terakhir.
- Response mengandung `next_cursor`.
- Perangkat menyimpan cursor hanya setelah batch diterapkan secara lokal.
- Jika gagal menerapkan batch, cursor tidak boleh maju.
- Pull meliputi jadwal, rute, checkpoint, konfigurasi, laporan urgent, status acknowledgement, dan perubahan yang berhak dilihat user.

## 6.4 Broadcast urgent

Ketika server menerima incident urgent:

1. Incident disimpan.
2. Server mengambil duty session yang statusnya aktif dan diketahui server pada waktu penerimaan.
3. Server membuat snapshot `incident_recipients`.
4. Job queue mengirim FCM ke perangkat penerima yang masih aktif.
5. Acknowledgement disimpan terpisah dari delivery status.
6. Saat perangkat online kembali, ia pull semua incident urgent yang masih relevan dan belum di-acknowledge.

**Batas operasional:** satpam yang benar-benar offline tidak dapat menerima broadcast secara real-time. Untuk insiden yang tidak boleh menunggu koneksi, aplikasi perlu menampilkan tombol telepon ke nomor darurat/internal yang ditentukan kantor.

---

# 7. Struktur direktori Laravel server

Project: `apps/server/`  
Stack: Laravel API, PostgreSQL, Sanctum, Queue Worker, private object storage.

```text
apps/server/
├── app/
│   ├── Domain/
│   │   ├── Identity/
│   │   │   ├── Actions/
│   │   │   ├── DTOs/
│   │   │   ├── Enums/
│   │   │   ├── Models/
│   │   │   ├── Policies/
│   │   │   └── Services/
│   │   ├── Device/
│   │   │   ├── Actions/
│   │   │   ├── Models/
│   │   │   ├── Policies/
│   │   │   └── Services/
│   │   ├── Location/
│   │   │   ├── Actions/
│   │   │   ├── Models/
│   │   │   ├── Queries/
│   │   │   └── Services/
│   │   ├── Scheduling/
│   │   │   ├── Actions/
│   │   │   ├── DTOs/
│   │   │   ├── Enums/
│   │   │   ├── Models/
│   │   │   ├── Queries/
│   │   │   └── Services/
│   │   ├── Patrol/
│   │   │   ├── Actions/
│   │   │   ├── DTOs/
│   │   │   ├── Enums/
│   │   │   ├── Events/
│   │   │   ├── Models/
│   │   │   ├── Policies/
│   │   │   ├── Queries/
│   │   │   └── Services/
│   │   ├── Evidence/
│   │   │   ├── Actions/
│   │   │   ├── Models/
│   │   │   └── Services/
│   │   ├── Biometric/
│   │   │   ├── DTOs/
│   │   │   ├── Models/
│   │   │   └── Services/
│   │   ├── Incident/
│   │   │   ├── Actions/
│   │   │   ├── DTOs/
│   │   │   ├── Enums/
│   │   │   ├── Events/
│   │   │   ├── Models/
│   │   │   ├── Policies/
│   │   │   ├── Queries/
│   │   │   └── Services/
│   │   ├── Reporting/
│   │   │   ├── Actions/
│   │   │   ├── Documents/
│   │   │   ├── Exports/
│   │   │   └── Services/
│   │   └── Sync/
│   │       ├── Actions/
│   │       ├── DTOs/
│   │       ├── Enums/
│   │       ├── Jobs/
│   │       ├── Models/
│   │       └── Services/
│   ├── Http/
│   │   ├── Controllers/
│   │   │   └── Api/V1/
│   │   │       ├── Auth/
│   │   │       ├── Device/
│   │   │       ├── Mobile/
│   │   │       └── Admin/
│   │   ├── Middleware/
│   │   ├── Requests/Api/V1/
│   │   │   ├── Auth/
│   │   │   ├── Patrol/
│   │   │   ├── Incident/
│   │   │   └── Sync/
│   │   └── Resources/Api/V1/
│   │       ├── MasterData/
│   │       ├── Patrol/
│   │       ├── Incident/
│   │       └── Sync/
│   ├── Jobs/
│   ├── Notifications/
│   ├── Observers/
│   ├── Providers/
│   └── Support/
│       ├── Clock/
│       ├── Idempotency/
│       ├── Geo/
│       ├── Storage/
│       └── UUID/
├── bootstrap/
├── config/
├── database/
│   ├── factories/
│   ├── migrations/
│   └── seeders/
│       ├── DatabaseSeeder.php
│       ├── SupervisorSeeder.php
│       ├── IncidentCategorySeeder.php
│       ├── IncidentPrioritySeeder.php
│       └── DemoLocationSeeder.php
├── routes/
│   ├── api.php
│   └── api/
│       └── v1/
│           ├── auth.php
│           ├── devices.php
│           ├── master-data.php
│           ├── schedules.php
│           ├── duty.php
│           ├── patrol.php
│           ├── evidence.php
│           ├── incidents.php
│           ├── sync.php
│           └── admin.php
├── storage/
├── tests/
│   ├── Feature/Api/V1/
│   │   ├── Authentication/
│   │   ├── Device/
│   │   ├── Scheduling/
│   │   ├── Patrol/
│   │   ├── Incident/
│   │   └── Sync/
│   ├── Unit/Domain/
│   │   ├── Patrol/
│   │   ├── Incident/
│   │   └── Sync/
│   └── Architecture/
├── .env.example
├── artisan
├── composer.json
├── phpunit.xml
└── README.md
```

## 7.1 Aturan isi folder server

| Folder | Isi |
|---|---|
| `Domain/*/Models` | Eloquent model milik domain terkait |
| `Domain/*/Actions` | Satu tindakan bisnis yang dapat diuji, misalnya `StartPatrolSession` |
| `Domain/*/Services` | Layanan domain yang dipakai beberapa action |
| `Domain/*/Queries` | Query baca kompleks dan terfokus |
| `Domain/*/DTOs` | Objek data internal antar-layer |
| `Http/Controllers` | Terima request, panggil action, kembalikan resource; jangan menaruh business logic panjang |
| `Http/Requests` | Validasi request dan otorisasi awal |
| `Http/Resources` | Format response API yang stabil |
| `Jobs` | Pekerjaan async seperti FCM, generate PDF, dan cleanup |
| `Notifications` | Format notifikasi Laravel/FCM |
| `Support` | Utilitas lintas domain yang benar-benar umum |
| `database/migrations` | Perubahan schema yang versioned |
| `tests/Feature` | Uji endpoint, middleware, transaksi dan integrasi |
| `tests/Unit` | Uji business rule tanpa HTTP |

Jangan membuat `BaseRepository`, `BaseService`, atau generic CRUD abstraction untuk semua model sejak awal. Buat abstraksi saat ada pola nyata yang berulang.

## 7.2 Daftar migration server

Urutkan migration menurut dependency:

1. `users`, `guards`, `devices`.
2. `buildings`, `zones`, `checkpoints`, `checkpoint_qr_codes`.
3. `checkpoint_checklist_items`.
4. `shifts`, `patrol_routes`, `patrol_route_checkpoints`.
5. `patrol_schedules`, `schedule_assignments`.
6. `duty_sessions`.
7. `patrol_sessions`, `patrol_session_checkpoints`.
8. `patrol_events`, `patrol_checklist_results`.
9. `media_assets`, tabel relasi media.
10. `face_verifications`.
11. `incident_categories`, `incident_priorities`, `incidents`.
12. `incident_recipients`, `incident_assignments`, `incident_actions`.
13. `document_sequences`, `incident_documents`.
14. `sync_receipts`, `sync_changes`, `device_sync_cursors`.
15. `audit_logs`.
16. Tabel bawaan queue/session/cache sesuai driver yang dipakai.

Buat migration kecil dan fokus. Jangan membuat satu migration raksasa untuk seluruh database.

## 7.3 Server environment variables

`.env.example` harus mencakup nama variabel, bukan secret produksi:

```dotenv
APP_NAME="Security Patrol API"
APP_ENV=local
APP_KEY=
APP_DEBUG=true
APP_URL=http://localhost:8000
APP_TIMEZONE=UTC

DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=5432
DB_DATABASE=security_patrol
DB_USERNAME=security_patrol
DB_PASSWORD=

QUEUE_CONNECTION=database
CACHE_STORE=database
SESSION_DRIVER=database

FILESYSTEM_DISK=private_s3
AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_DEFAULT_REGION=
AWS_BUCKET=
AWS_ENDPOINT=
AWS_USE_PATH_STYLE_ENDPOINT=true

FCM_PROJECT_ID=
FCM_CREDENTIALS_FILE=

QR_SIGNING_KEY_ID=
QR_SIGNING_PRIVATE_KEY_PATH=
QR_PUBLIC_KEY_SET_PATH=
```

Secret produksi tidak disimpan dalam Git. Gunakan file environment di server, secret manager, atau deployment secret.

---

# 8. Struktur direktori Flutter Android

Project: `apps/mobile/`  
Stack: Flutter, Dart, Riverpod, GoRouter, Drift, Dio, camera, mobile_scanner, geolocator, Firebase Messaging, LiteRT.

```text
apps/mobile/
├── android/
│   ├── app/
│   │   └── src/main/
│   └── gradle/
├── assets/
│   ├── images/
│   ├── icons/
│   ├── animations/
│   ├── qr_public_keys/
│   └── ml/
│       ├── face_embedding/
│       └── liveness/
├── lib/
│   ├── main.dart
│   ├── bootstrap.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── router.dart
│   │   ├── app_theme.dart
│   │   └── app_providers.dart
│   ├── core/
│   │   ├── config/
│   │   ├── constants/
│   │   ├── database/
│   │   │   ├── app_database.dart
│   │   │   ├── tables/
│   │   │   ├── daos/
│   │   │   └── migrations/
│   │   ├── network/
│   │   │   ├── dio_client.dart
│   │   │   ├── interceptors/
│   │   │   ├── api_errors.dart
│   │   │   └── connectivity_monitor.dart
│   │   ├── sync/
│   │   │   ├── sync_engine.dart
│   │   │   ├── sync_scheduler.dart
│   │   │   ├── outbox_processor.dart
│   │   │   ├── pull_processor.dart
│   │   │   ├── sync_models.dart
│   │   │   └── conflict_resolver.dart
│   │   ├── security/
│   │   │   ├── secure_storage_service.dart
│   │   │   ├── offline_permit_service.dart
│   │   │   ├── device_identity_service.dart
│   │   │   └── crypto_service.dart
│   │   ├── camera/
│   │   ├── location/
│   │   ├── notifications/
│   │   ├── file_storage/
│   │   ├── background/
│   │   ├── logging/
│   │   └── utils/
│   ├── features/
│   │   ├── authentication/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   ├── device_registration/
│   │   ├── dashboard/
│   │   ├── duty/
│   │   ├── schedule/
│   │   ├── patrol/
│   │   ├── checkpoint/
│   │   ├── checklist/
│   │   ├── evidence/
│   │   ├── face_verification/
│   │   ├── incident/
│   │   └── profile/
│   └── shared/
│       ├── widgets/
│       ├── models/
│       ├── extensions/
│       └── validation/
├── test/
│   ├── unit/
│   │   ├── sync/
│   │   ├── patrol/
│   │   └── validation/
│   ├── widget/
│   ├── integration/
│   └── fixtures/
├── integration_test/
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

## 8.1 Isi feature Flutter

Setiap feature mengikuti pembagian ringan:

```text
features/patrol/
├── data/
│   ├── datasources/
│   │   ├── patrol_local_datasource.dart
│   │   └── patrol_remote_datasource.dart
│   ├── models/
│   └── repositories/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
└── presentation/
    ├── providers/
    ├── screens/
    └── widgets/
```

Contoh pembagian tanggung jawab:

- `patrol/domain/usecases/start_patrol.dart`: aturan memulai patrol session.
- `patrol/data/datasources/patrol_local_datasource.dart`: tulis sesi ke Drift.
- `patrol/data/datasources/patrol_remote_datasource.dart`: endpoint server.
- `patrol/data/repositories/patrol_repository_impl.dart`: memilih sumber data dan menjaga local-first.
- `patrol/presentation/screens/patrol_active_screen.dart`: UI dan interaksi saja.

## 8.2 Database Drift

Kelompok file:

```text
core/database/
├── app_database.dart
├── tables/
│   ├── cached_buildings.dart
│   ├── cached_zones.dart
│   ├── cached_checkpoints.dart
│   ├── cached_routes.dart
│   ├── cached_schedules.dart
│   ├── local_duty_sessions.dart
│   ├── local_patrol_sessions.dart
│   ├── local_patrol_events.dart
│   ├── local_incidents.dart
│   ├── local_media_assets.dart
│   └── outbox_operations.dart
├── daos/
│   ├── master_data_dao.dart
│   ├── patrol_dao.dart
│   ├── incident_dao.dart
│   ├── media_dao.dart
│   └── outbox_dao.dart
└── migrations/
```

Generated Drift files ditempatkan sesuai konvensi generator dan tidak diedit manual.

## 8.3 Face verification module

```text
features/face_verification/
├── data/
│   ├── local_template_store.dart
│   ├── face_model_loader.dart
│   └── verification_result_datasource.dart
├── domain/
│   ├── face_embedding.dart
│   ├── face_match_result.dart
│   ├── liveness_result.dart
│   └── usecases/
└── presentation/
    ├── enrollment_screen.dart
    ├── verification_screen.dart
    └── widgets/
```

Model inference harus tersedia lokal. Data template tidak dikirim ke sync outbox. Event hasil verifikasi boleh disinkronkan, tetapi tetap diperlakukan server sebagai klaim hasil dari perangkat dan bukan bukti kriptografis mutlak.

## 8.4 Aturan implementasi Flutter

- UI membaca data dari repository, bukan langsung dari Dio atau Drift.
- Tulis aktivitas kritis ke database lokal dalam satu transaksi sebelum memicu sync.
- `outbox_processor` hanya mengirim operasi yang belum ACK.
- Kamera checkpoint hanya menerima capture langsung dari kamera aplikasi sesuai kebijakan produk.
- File disimpan di app-private directory; jangan bergantung pada path temporary cache.
- Gunakan secure storage/Android Keystore untuk token dan kunci enkripsi.
- Database lokal terenkripsi; lakukan uji recovery saat proses aplikasi dihentikan paksa.
- Worker background bukan satu-satunya pemicu sync. Sync juga berjalan ketika aplikasi dibuka dan koneksi kembali tersedia.

---

# 9. Struktur direktori Web Supervisor Dashboard

Project: `apps/dashboard/`  
Stack: Vue 3, TypeScript, Vite, Vue Router, Pinia, TanStack Query for Vue, Axios.

```text
apps/dashboard/
├── public/
├── src/
│   ├── main.ts
│   ├── App.vue
│   ├── app/
│   │   ├── router.ts
│   │   ├── route_guards.ts
│   │   ├── providers.ts
│   │   └── app_config.ts
│   ├── api/
│   │   ├── http_client.ts
│   │   ├── csrf.ts
│   │   ├── endpoints/
│   │   ├── queries/
│   │   └── mutations/
│   ├── assets/
│   ├── components/
│   │   ├── ui/
│   │   ├── layout/
│   │   ├── data-table/
│   │   ├── maps/
│   │   ├── forms/
│   │   └── feedback/
│   ├── features/
│   │   ├── authentication/
│   │   ├── overview/
│   │   ├── guards/
│   │   ├── devices/
│   │   ├── buildings/
│   │   ├── zones/
│   │   ├── checkpoints/
│   │   ├── routes/
│   │   ├── schedules/
│   │   ├── duty-monitoring/
│   │   ├── patrol-monitoring/
│   │   ├── incidents/
│   │   ├── evidence/
│   │   ├── documents/
│   │   ├── reports/
│   │   └── audit-logs/
│   ├── layouts/
│   ├── pages/
│   ├── stores/
│   ├── composables/
│   ├── types/
│   │   ├── generated/
│   │   └── app/
│   ├── utils/
│   └── styles/
├── tests/
│   ├── unit/
│   └── e2e/
├── .env.example
├── index.html
├── package.json
├── tsconfig.json
├── vite.config.ts
└── README.md
```

## 9.1 Batas tanggung jawab dashboard

| Feature | Halaman/fungsi |
|---|---|
| `overview` | Statistik patroli, satpam bertugas, laporan urgent |
| `guards` | Profil, status aktif/nonaktif, nomor pegawai |
| `devices` | Perangkat terdaftar, last seen, revoke |
| `buildings` | Master gedung |
| `zones` | Master area dan lantai |
| `checkpoints` | QR, lokasi, foto wajib, checklist |
| `routes` | Fixed/flexible route dan urutan checkpoint |
| `schedules` | Jadwal shift dan assignment satpam |
| `duty-monitoring` | Check-in/check-out dan status bertugas |
| `patrol-monitoring` | Sesi patroli, checkpoint terlewat, bukti |
| `incidents` | Klasifikasi, prioritas, acknowledgement, tindak lanjut |
| `evidence` | Foto, metadata GPS, waktu capture |
| `documents` | Generate, lihat, download, versi PDF |
| `reports` | Rekap harian/mingguan/bulanan |
| `audit-logs` | Histori tindakan penting |

## 9.2 Dashboard state management

- **TanStack Query:** server state, cache query, pagination, invalidation dan polling.
- **Pinia:** state UI lintas halaman seperti menu, filter global atau preferensi tampilan.
- **Vue Router:** navigation dan route guards.
- **Axios:** komunikasi HTTP dan CSRF cookie.

Jangan menyalin seluruh response API ke Pinia secara manual jika TanStack Query sudah mengelola cache server. Jangan menyimpan bearer token dashboard di `localStorage`.

## 9.3 Auth dashboard

Karena dashboard adalah first-party SPA yang memakai Laravel, gunakan **Sanctum SPA cookie/session authentication + CSRF protection**, bukan personal access token di localStorage. Atur domain stateful, CORS credentials, session cookie, HTTPS dan domain cookie dengan benar. Mobile tetap menggunakan Sanctum personal access token per perangkat. Dokumentasi Laravel Sanctum secara eksplisit membedakan SPA cookie auth dari token auth untuk aplikasi mobile.

---

# 10. Shared API contract project

Project: `packages/api-contracts/`

```text
packages/api-contracts/
├── openapi/
│   └── openapi.yaml
├── schemas/
│   ├── common/
│   ├── auth/
│   ├── master-data/
│   ├── patrol/
│   ├── evidence/
│   ├── incident/
│   └── sync/
├── events/
│   ├── patrol-event.schema.json
│   ├── incident-created.schema.json
│   └── sync-result.schema.json
├── generated/
│   ├── dart/
│   └── typescript/
└── README.md
```

Aturan:

- OpenAPI menjadi kontrak request/response HTTP.
- JSON Schema menjadi validasi payload event sync yang fleksibel.
- Tipe Dart dan TypeScript dihasilkan dari kontrak; file generated jangan diedit manual.
- Perubahan endpoint atau enum harus memperbarui kontrak dan tes consumer.
- Laravel tetap menjadi pemilik validasi bisnis final.

---

# 11. Dokumentasi, infra, dan deployment

## 11.1 Direktori docs

```text
docs/
├── prd/
│   └── security-patrol-prd.md
├── architecture/
│   ├── system-overview.md
│   ├── sync-architecture.md
│   ├── security-architecture.md
│   └── offline-behavior.md
├── database/
│   ├── erd.md
│   ├── data-dictionary.md
│   ├── constraints-and-indexes.md
│   └── migration-plan.md
├── api/
│   ├── authentication.md
│   ├── patrol-flow.md
│   ├── incident-flow.md
│   └── sync-protocol.md
├── mobile/
│   ├── local-database.md
│   └── face-verification.md
├── operations/
│   ├── backup-restore.md
│   ├── incident-response.md
│   └── release-checklist.md
└── adr/
    ├── 0001-monorepo.md
    ├── 0002-postgresql.md
    ├── 0003-offline-first.md
    └── 0004-dashboard-spa.md
```

## 11.2 Direktori infra

```text
infra/
├── docker/
│   ├── compose.yaml
│   ├── postgres/
│   └── minio/
├── reverse-proxy/
│   └── nginx/
├── deployment/
│   ├── server/
│   ├── dashboard/
│   └── worker/
├── backup/
│   ├── database-backup.sh
│   ├── object-storage-backup.sh
│   └── restore-test.sh
└── monitoring/
    ├── healthchecks.md
    └── alert-rules.md
```

Untuk development lokal, Docker Compose cukup menjalankan PostgreSQL dan MinIO. Laravel server dapat dijalankan dengan Artisan, dashboard dengan Vite, dan Flutter dengan emulator/HP. Redis tidak wajib pada MVP.

Untuk produksi:

- API dan dashboard dilayani melalui HTTPS.
- PostgreSQL tidak diekspos langsung ke internet.
- Object storage private; akses menggunakan signed URL singkat.
- Queue worker berjalan sebagai proses terpisah dari HTTP server.
- Scheduler Laravel berjalan terjadwal.
- Backup PostgreSQL dan object storage diuji restore secara berkala.
- Simpan secret produksi di environment/secret manager, bukan Git.
- Karena perangkat satpam menggunakan jaringan seluler, API harus dapat dijangkau dari internet melalui domain HTTPS yang stabil.

---

# 12. Testing strategy

## 12.1 Server tests

- Login, token revoke, device binding.
- Role/permission supervisor vs guard.
- Constraint satu device aktif dan satu duty session aktif.
- Fixed route menolak penyelesaian jika checkpoint wajib/urutan belum sesuai.
- Flexible route menerima urutan berbeda selama checkpoint wajib lengkap.
- Route snapshot tidak berubah setelah master route diedit.
- Event idempotency: UUID sama + payload sama menghasilkan ACK yang sama.
- UUID sama + payload berbeda ditolak.
- Incident urgent membuat recipient snapshot dengan benar.
- Acknowledgement tidak mengubah status incident.
- PDF versi baru tidak menimpa PDF lama.
- Media private tidak dapat diakses tanpa otorisasi.

## 12.2 Flutter tests

- Scan QR dan verifikasi signature offline.
- Tulis event ke Drift sebelum sync.
- Force close ketika foto masih pending.
- Reopen app dan lanjutkan antrean.
- Retry koneksi gagal tanpa data duplikat.
- Pull cursor tidak maju ketika batch gagal diterapkan.
- Local media tidak hilang sebelum upload ACK.
- Offline permit kedaluwarsa.
- Face verification gagal/inconclusive menyediakan fallback yang ditentukan.

## 12.3 Dashboard tests

- Role access dan protected route.
- CRUD master data.
- Pembuatan jadwal dan assignment.
- Monitoring duty/patrol.
- Perubahan prioritas dengan alasan.
- Acknowledge recipient.
- Generate dan versioning dokumen PDF.
- Audit log read-only.

## 12.4 Pilot test lapangan

Gunakan sekurang-kurangnya tiga HP Android berbeda. Simulasikan jaringan stabil, jaringan lambat, mode pesawat, force close, baterai rendah, GPS indoor, QR rusak, kamera berkualitas rendah, dan HP yang offline ketika laporan urgent dibuat.

---

# 13. Urutan implementasi yang disarankan

1. **Freeze schema v1:** setujui nama tabel, status, FK, UUID, timestamp, dan constraint.
2. **Laravel database foundation:** migrations, models, factories, seeders, index dan constraints.
3. **OpenAPI contract:** login, bootstrap, duty, patrol, incident dan sync.
4. **Server master data:** user/device, gedung, zona, checkpoint, rute dan jadwal.
5. **Dashboard master data:** kelola seluruh konfigurasi operasional.
6. **Flutter local foundation:** Drift, secure storage, device registration dan offline bootstrap.
7. **Patrol core:** duty session, patrol session, QR, foto, checklist dan local outbox.
8. **Sync protocol:** push/pull, cursor, idempotency, media upload dan retry.
9. **Incident workflow:** urgent broadcast, acknowledgement, action dan PDF.
10. **Face verification:** enrollment, on-device model, liveness dan audit metadata.
11. **Pilot, security review dan backup/restore test.**

Jangan memulai UI lengkap sebelum schema dan kontrak sync disepakati. Kesalahan pada event identity, cursor atau snapshot route akan lebih mahal diperbaiki setelah aplikasi offline dipakai di lapangan.

---

# 14. Keputusan yang perlu dikunci sebelum migration final

Ini bukan penghalang untuk menyiapkan struktur project, tetapi perlu diputuskan sebelum migration production:

1. Apakah satu satpam benar-benar hanya boleh memakai satu HP aktif, atau boleh punya HP cadangan?
2. Apakah semua checkpoint wajib difoto, atau konfigurasi foto berbeda per checkpoint?
3. Apakah satpam harus check-in shift secara manual, atau status bertugas otomatis mengikuti jadwal?
4. Ketika laporan urgent dibuat offline, apakah server menargetkan hanya duty session yang sudah tercatat aktif, atau juga assignment jadwal yang sedang berjalan tetapi check-in-nya belum tersinkron?
5. Berapa lama jadwal dan izin offline boleh dipakai tanpa koneksi? Baseline yang disarankan: offline permit 24 jam.
6. Apakah supervisor membutuhkan dashboard live map, atau cukup status patroli dan lokasi event yang diperbarui melalui polling?
7. Berapa lama foto, laporan, audit log, dan template wajah lokal harus disimpan? Tentukan berdasarkan kebutuhan operasional dan kebijakan perlindungan data.

## Ringkasan keputusan baseline

| Area | Rekomendasi |
|---|---|
| Repository | Monorepo, tiga aplikasi independen |
| Server | Laravel modular monolith, REST API |
| Database | PostgreSQL |
| Mobile | Flutter Android + Riverpod + Drift |
| Offline | Local-first write + outbox + cursor pull |
| Dashboard | Vue 3 SPA + TypeScript + Vite |
| Dashboard auth | Sanctum SPA cookie/session + CSRF |
| Mobile auth | Sanctum personal access token per device |
| Media | Private S3-compatible object storage |
| Push | FCM untuk notifikasi urgent online |
| Queue | Laravel database queue untuk MVP |
| Biometrik | Face template lokal terenkripsi; server hanya metadata hasil |
| Sync idempotency | UUID event + per-device local sequence + sync receipt |
| Server pull cursor | `sync_changes` dengan BIGINT monotonik |
| Deployment | API, dashboard, queue worker, PostgreSQL, object storage private |

**Status dokumen:** blueprint database dan struktur direktori untuk ditinjau sebelum dibuat menjadi migration Laravel, Drift schema, OpenAPI dan implementasi aplikasi.
