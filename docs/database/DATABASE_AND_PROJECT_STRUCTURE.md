# Security Patrol Management System — Database Plan & Project Directory Blueprint v1.0

**Status:** Design baseline sebelum implementasi  
**Platform:** Android (Flutter) + Laravel API + Vue 3 Web Dashboard (Monorepo)  
**Database Server:** PostgreSQL  
**Offline Database:** SQLite melalui Drift  
**Model Operasional:** Satu kompleks kantor, 2–3 gedung, patroli individu, satu supervisor pusat, rute fixed/flexible, laporan urgent untuk semua satpam yang sedang bertugas.  
**Dokumen Terkait:** [PROJECT_PLAN.md](../prd/PROJECT_PLAN.md) | [ERD.md](./ERD.md)

---

## 1. Keputusan Arsitektur

### 1.1 Bentuk Repository (Monorepo)

Gunakan **monorepo dengan tiga aplikasi yang dapat dibangun dan dirilis secara independen**. Monorepo dipilih agar kontrak API, dokumentasi, dan keputusan data tidak menyimpang antara backend, mobile, dan dashboard.

```text
security-patrol/
├── apps/
│   ├── server/                 # Laravel REST API + worker
│   ├── mobile/                 # Flutter Android app
│   └── dashboard/              # Vue 3 supervisor web app (SPA)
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

**Alasan pemisahan tiga aplikasi:**
- Flutter dapat dibangun dan dirilis tanpa membangun dashboard.
- Dashboard mempunyai siklus pengembangan sendiri.
- Laravel menjadi satu-satunya pemilik business logic dan sumber data utama.
- Kontrak API berada di lokasi bersama dan menjadi acuan semua aplikasi.
- Ketiga aplikasi tetap berada dalam satu Git repository.

> **Keputusan Frontend Dashboard:** Blueprint ini menggunakan **Vue 3 SPA + TypeScript + Vite** (bukan Inertia), sehingga `apps/dashboard` menjadi proyek independen dengan autentikasi **Sanctum SPA cookie/session + CSRF**.

### 1.2 Batas Tanggung Jawab

| Komponen | Tanggung Jawab | Tidak Boleh Menjadi Pemilik |
| :--- | :--- | :--- |
| **Laravel server** | Validasi final, autentikasi, otorisasi, jadwal, status laporan, broadcast, nomor dokumen, sinkronisasi, audit | Template wajah lokal atau state UI |
| **Flutter** | UI satpam, scan QR, kamera, GPS, verifikasi wajah on-device, database lokal, antrean offline | Keputusan final status server atau daftar penerima broadcast |
| **Web dashboard** | Mengelola master data, jadwal, patroli, insiden, tindak lanjut, dokumen dan laporan | Business rules yang hanya berlaku di browser |
| **PostgreSQL** | Sumber data operasional utama dan audit | Foto binary berukuran besar atau embedding wajah |
| **Object storage** | File foto dan PDF | Metadata relasional operasional |
| **API contracts** | Definisi request, response, event dan error | Implementasi business logic |

### 1.3 Alur Data Tingkat Tinggi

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
```

**Aturan inti:** PostgreSQL adalah sumber data server. Saat offline, database lokal menjadi sumber data operasional sementara di perangkat. Repository Flutter menyembunyikan perbedaan sumber lokal dan remote dari UI.

---

## 2. Standar Database

### 2.1 Database Server (PostgreSQL)
- **Engine & Schema:** PostgreSQL, schema `public`.
- **Primary Key:** UUID (v4/v7; dibuat di perangkat saat offline) untuk seluruh record bisnis.
- **Cursor Sinkronisasi:** `BIGINT` monotonik dari server (`sync_changes.cursor`).
- **Waktu:** `TIMESTAMPTZ` disimpan dalam UTC; tampilan menggunakan `Asia/Jakarta`.
- **Koordinat:** `NUMERIC(10,7)` untuk latitude/longitude dan `NUMERIC(8,2)` untuk akurasi meter.
- **Metadata Terstruktur:** `JSONB` hanya untuk payload event atau snapshot yang bervariasi.
- **Status:** `VARCHAR` dengan `CHECK` constraint (bukan PostgreSQL ENUM) agar perubahan status lebih fleksibel via migration.
- **Penghapusan & Relasi:** Master data dinonaktifkan (`is_active`/`status`), transaksi/audit menggunakan `ON DELETE RESTRICT`.

### 2.2 Aturan Waktu
Simpan dua kelompok waktu jika aktivitas dapat terjadi offline:
- `*_at_device`: waktu yang dicatat perangkat ketika aktivitas terjadi.
- `*_at_server` atau `received_at_server`: waktu yang diterima/dicatat server (digunakan untuk mendeteksi selisih waktu perangkat yang tidak wajar).

### 2.3 Konvensi Penamaan
- Tabel dan kolom: `snake_case`, plural untuk tabel.
- Boolean: awalan `is_`, `has_`, atau `requires_`.
- Timestamp: akhiran `_at`.
- Foreign key: `<singular_entity>_id` (misalnya `guard_user_id`).

### 2.4 Kebijakan Soft Delete & Audit
- **Tidak ada soft delete** untuk event patroli, bukti, laporan insiden, acknowledgement, dokumen, atau audit log.
- Master data yang sudah digunakan dinonaktifkan dengan `is_active = false` atau `status = 'inactive'`.
- Koreksi data operasional dilakukan melalui action/event koreksi beralasan.
- Dokumen yang sudah dipublikasikan bersifat *immutable*; revisi menghasilkan versi baru.

---

## 3. Rencana Database PostgreSQL

### 3.1 Identity & Perangkat

#### `users`
| Kolom | Tipe | Aturan / Tujuan |
| :--- | :--- | :--- |
| `id` | `UUID PK` | ID akun |
| `name` | `VARCHAR(150)` | Nama lengkap |
| `username` | `VARCHAR(80) UNIQUE` | Login ID utama (cocok untuk petugas tanpa email kantor) |
| `email` | `VARCHAR(190) NULL UNIQUE` | Email opsional |
| `phone` | `VARCHAR(30) NULL` | Nomor kontak |
| `password` | `VARCHAR(255)` | Password hash Laravel |
| `role` | `VARCHAR(30)` | `supervisor` atau `guard` pada MVP |
| `status` | `VARCHAR(30)` | `active`, `inactive`, `suspended` |
| `last_login_at` | `TIMESTAMPTZ NULL` | Audit login |
| `created_at`, `updated_at` | `TIMESTAMPTZ` | Timestamps |

#### `guards`
| Kolom | Tipe | Aturan / Tujuan |
| :--- | :--- | :--- |
| `id` | `UUID PK` | ID profil satpam |
| `user_id` | `UUID FK UNIQUE` | Relasi satu profil per akun |
| `employee_number` | `VARCHAR(50) UNIQUE` | Nomor pegawai internal |
| `hired_at` | `DATE NULL` | Tanggal mulai bertugas |
| `notes` | `TEXT NULL` | Catatan administratif non-sensitif |
| `created_at`, `updated_at` | `TIMESTAMPTZ` | Timestamps |

#### `devices`
| Kolom | Tipe | Aturan / Tujuan |
| :--- | :--- | :--- |
| `id` | `UUID PK` | ID perangkat di server |
| `user_id` | `UUID FK` | Pemilik akun |
| `device_uuid` | `UUID UNIQUE` | ID instalasi/perangkat yang dibuat aplikasi |
| `device_name` | `VARCHAR(120)` | Label perangkat |
| `platform` | `VARCHAR(20)` | MVP: `android` |
| `manufacturer`, `model` | `VARCHAR(100) NULL` | Vendor dan model HP |
| `app_version` | `VARCHAR(40) NULL` | Versi aplikasi |
| `public_key` | `TEXT NULL` | Public key perangkat (jika device key-pair diterapkan) |
| `key_fingerprint` | `VARCHAR(128) NULL` | Fingerprint public key |
| `fcm_token` | `TEXT NULL` | Token push terkini (rahasia) |
| `status` | `VARCHAR(20)` | `pending`, `active`, `revoked` |
| `last_seen_at` | `TIMESTAMPTZ NULL` | Aktivitas terakhir |
| `registered_at`, `revoked_at` | `TIMESTAMPTZ` | Waktu registrasi & pencabutan |

> **Constraint:** Maksimal satu perangkat `active` per user menggunakan partial unique index `UNIQUE(user_id) WHERE status = 'active'`. Tabel standar Laravel (`personal_access_tokens`, `password_reset_tokens`, `sessions`) juga digunakan.

### 3.2 Lokasi & Checkpoint
- **`buildings`**: `id UUID PK`, `code VARCHAR(30) UNIQUE`, `name VARCHAR(120)`, `description TEXT NULL`, `is_active BOOLEAN`, timestamps.
- **`zones`**: `id UUID PK`, `building_id UUID FK`, `code VARCHAR(30)`, `name VARCHAR(120)`, `floor_label VARCHAR(40) NULL`, `description TEXT NULL`, `is_active BOOLEAN`, timestamps. Constraint: `UNIQUE(building_id, code)`.
- **`checkpoints`**: `id UUID PK`, `zone_id UUID FK`, `code VARCHAR(40) UNIQUE`, `name VARCHAR(150)`, `location_description TEXT NULL`, `latitude`/`longitude NUMERIC(10,7) NULL`, `gps_radius_m NUMERIC(8,2) NULL`, `requires_photo BOOLEAN`, `is_active BOOLEAN`, timestamps.
- **`checkpoint_qr_codes`**: `id UUID PK`, `checkpoint_id UUID FK`, `public_id VARCHAR(100) UNIQUE`, `key_id VARCHAR(50)`, `version INTEGER`, `status VARCHAR(20)`, `issued_by_user_id UUID FK`, `activated_at TIMESTAMPTZ`, `revoked_at TIMESTAMPTZ NULL`, timestamps. *(Private signing key hanya di backend/secret manager; public key di aplikasi mobile).*
- **`checkpoint_checklist_items`**: `id UUID PK`, `checkpoint_id UUID FK`, `item_key VARCHAR(60)`, `label VARCHAR(180)`, `description TEXT NULL`, `is_required BOOLEAN`, `sort_order INTEGER`, `is_active BOOLEAN`, timestamps. Constraint: `UNIQUE(checkpoint_id, item_key)`.

### 3.3 Rute & Jadwal
- **`patrol_routes`**: `id UUID PK`, `code VARCHAR(40) UNIQUE`, `name VARCHAR(150)`, `description TEXT NULL`, `sequence_mode VARCHAR(20)` (`fixed` / `flexible`), `version INTEGER DEFAULT 1`, `selfie_min INTEGER DEFAULT 0`, `selfie_max INTEGER DEFAULT 0`, `is_active BOOLEAN`, `created_by_user_id UUID FK`, timestamps.
- **`patrol_route_checkpoints`**: `id UUID PK`, `route_id UUID FK`, `checkpoint_id UUID FK`, `sequence_order INTEGER`, `is_required BOOLEAN`, `photo_required BOOLEAN`, `minimum_dwell_seconds INTEGER DEFAULT 0`, timestamps. Constraint: `UNIQUE(route_id, checkpoint_id)` dan `UNIQUE(route_id, sequence_order)`.
- **`shifts`**: `id UUID PK`, `code VARCHAR(30) UNIQUE`, `name VARCHAR(100)`, `starts_at TIME`, `ends_at TIME`, `crosses_midnight BOOLEAN`, `is_active BOOLEAN`, timestamps.
- **`patrol_schedules`**: `id UUID PK`, `shift_id UUID FK`, `created_by_user_id UUID FK`, `duty_date DATE`, `starts_at TIMESTAMPTZ`, `ends_at TIMESTAMPTZ`, `check_in_opens_at TIMESTAMPTZ NULL`, `early_start_minutes INTEGER`, `late_grace_minutes INTEGER`, `status VARCHAR(20)`, `notes TEXT NULL`, timestamps.
- **`schedule_assignments`**: `id UUID PK`, `schedule_id UUID FK`, `guard_user_id UUID FK`, `route_id UUID FK`, `expected_patrol_count INTEGER`, `status VARCHAR(20)`, timestamps. Constraint: `UNIQUE(schedule_id, guard_user_id)`.

### 3.4 Shift Duty & Pelaksanaan Patroli
- **`duty_sessions`**: `id UUID PK`, `assignment_id UUID FK UNIQUE`, `guard_user_id UUID FK`, `device_id UUID FK`, `check_in_at_device`, `check_in_at_server`, `check_out_at_device`, `check_out_at_server`, `status` (`active`, `completed`, `exception`), `exception_note TEXT NULL`, timestamps. Constraint: partial unique `UNIQUE(guard_user_id) WHERE status = 'active'`.
- **`patrol_sessions`**: `id UUID PK`, `duty_session_id UUID FK`, `route_id UUID FK`, `route_version_snapshot INTEGER`, `run_number INTEGER`, `sequence_mode_snapshot VARCHAR(20)`, `started_at_device`, `started_at_server`, `completed_at_device`, `completed_at_server`, `status VARCHAR(20)`, `completion_summary JSONB NULL`, timestamps. Constraint: `UNIQUE(duty_session_id, run_number)` dan maksimal satu `in_progress` per `duty_session_id`.
- **`patrol_session_checkpoints`**: Snapshot checkpoint saat sesi dimulai (`id`, `patrol_session_id`, `checkpoint_id`, `source_route_checkpoint_id`, `checkpoint_code_snapshot`, `checkpoint_name_snapshot`, `zone_name_snapshot`, `building_name_snapshot`, `planned_order`, `is_required`, `photo_required`, `minimum_dwell_seconds`, `status`, `visited_at_device`, timestamps). Constraint: `UNIQUE(patrol_session_id, checkpoint_id)`.
- **`patrol_events`**: Append-only log (`id UUID PK`, `patrol_session_id`, `session_checkpoint_id`, `actor_user_id`, `device_id`, `local_sequence BIGINT`, `event_type VARCHAR(50)`, `validation_status VARCHAR(30)`, `validation_reason TEXT NULL`, `occurred_at_device`, `received_at_server`, `latitude`, `longitude`, `gps_accuracy_m`, `payload JSONB NULL`, `created_at`). Constraint: `UNIQUE(device_id, local_sequence)`.
- **`patrol_checklist_results`**: `id UUID PK`, `session_checkpoint_id UUID FK`, `checklist_item_id UUID FK NULL`, `item_key_snapshot VARCHAR(60)`, `label_snapshot VARCHAR(180)`, `result VARCHAR(30)` (`pass`, `fail`, `not_applicable`), `note TEXT NULL`, `checked_at_device`, timestamps.

### 3.5 Media & Biometrik
- **`media_assets`**: `id UUID PK`, `uploaded_by_user_id UUID FK`, `device_id UUID FK`, `storage_disk VARCHAR(40)`, `storage_key TEXT`, `original_filename VARCHAR(255)`, `mime_type VARCHAR(100)`, `size_bytes BIGINT`, `sha256 CHAR(64)`, `source VARCHAR(30)`, `latitude`, `longitude`, `gps_accuracy_m`, `captured_at_device`, `received_at_server`, `storage_status VARCHAR(20)`, timestamps. File binary di *private object storage*, akses via *presigned URL*.
- **Tabel relasi media:** `patrol_event_media`, `incident_attachments`, `incident_action_media` (dengan unique constraint pada pasangan FK agar tidak terhubung ganda).
- **`face_verifications`**: `id UUID PK`, `guard_user_id`, `device_id`, `duty_session_id`, `patrol_session_id`, `patrol_event_id`, `purpose`, `result`, `liveness_result`, `model_version`, `threshold_profile`, `performed_at_device`, `received_at_server`, timestamps. **Tidak ada kolom embedding/template/foto wajah mentah** (`similarity_score` tidak dikirim secara default).

### 3.6 Incident Management & Penomoran
- **`incident_categories`**: `id UUID PK`, `code VARCHAR(40) UNIQUE`, `name VARCHAR(120)`, `description TEXT NULL`, `is_active BOOLEAN`, timestamps.
- **`incident_priorities`**: `id UUID PK`, `code VARCHAR(30) UNIQUE` (`INFO`, `NORMAL`, `IMPORTANT`, `URGENT`), `name VARCHAR(80)`, `severity_order SMALLINT`, `broadcast_to_on_duty BOOLEAN`, `requires_acknowledgement BOOLEAN`, `is_active BOOLEAN`, timestamps.
- **`incidents`**: `id UUID PK`, `report_number VARCHAR(60) UNIQUE NULL` (diisi server saat sync), `reporter_user_id`, `duty_session_id`, `patrol_session_id`, `category_id`, `priority_id`, `building_id`, `zone_id`, `checkpoint_id`, `title`, `description`, `status`, `occurred_at_device`, `reported_at_device`, `received_at_server`, `latitude`, `longitude`, `gps_accuracy_m`, `resolved_at`, `closed_at`, timestamps.
- **`incident_recipients`**: `id UUID PK`, `incident_id`, `user_id`, `duty_session_id`, `notification_status`, `provider_message_id`, `queued_at`, `sent_at`, `acknowledged_at`, `last_error TEXT NULL`, timestamps. Constraint: `UNIQUE(incident_id, user_id)`.
- **`incident_assignments`**: `id UUID PK`, `incident_id`, `assigned_to_user_id`, `assigned_by_user_id`, `status`, `assigned_at`, `completed_at`, `notes TEXT NULL`, timestamps.
- **`incident_actions`**: `id UUID PK`, `incident_id`, `actor_user_id`, `action_type`, `note`, `metadata JSONB`, `created_at`.
- **`incident_documents`**: `id UUID PK`, `incident_id`, `generated_by_user_id`, `media_asset_id`, `supersedes_document_id`, `document_number VARCHAR(80) UNIQUE`, `version INTEGER`, `content_snapshot JSONB`, `sha256 CHAR(64)`, `status`, `generated_at`, timestamps. Constraint: `UNIQUE(incident_id, version)`.
- **`document_sequences`**: `id UUID PK`, `sequence_key VARCHAR(80) UNIQUE`, `period_key VARCHAR(20)`, `last_number BIGINT`, `updated_at TIMESTAMPTZ` (penomoran transaksi aman di server).

### 3.7 Sinkronisasi & Audit
- **`sync_receipts`**: `id UUID PK`, `device_id`, `client_event_uuid`, `local_sequence BIGINT`, `entity_type`, `result_code`, `payload_sha256 CHAR(64)`, `received_at`. Constraint: `UNIQUE(device_id, client_event_uuid)` dan `UNIQUE(device_id, local_sequence)`.
- **`sync_changes`**: `cursor BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY`, `entity_type VARCHAR(60)`, `entity_id UUID`, `change_type VARCHAR(30)`, `payload JSONB`, `created_at TIMESTAMPTZ` (change feed monotonik untuk *pull sync*).
- **`device_sync_cursors`**: `id UUID PK`, `device_id UUID FK UNIQUE`, `last_pull_cursor BIGINT DEFAULT 0`, `last_successful_sync_at TIMESTAMPTZ NULL`, `updated_at TIMESTAMPTZ`.
- **`audit_logs`**: `id UUID PK`, `actor_user_id`, `device_id`, `action`, `subject_type`, `subject_id`, `before_values JSONB`, `after_values JSONB`, `request_id`, `ip_address INET`, `created_at`. *(Tanpa password, token, private key, embedding, atau foto mentah).*

---

## 4. Constraint, Index PostgreSQL & Delete Policy

| Tabel | Constraint / Index Wajib |
| :--- | :--- |
| `users` | Unique `username`; unique nullable `email` |
| `guards` | Unique `user_id`, unique `employee_number` |
| `devices` | Unique `device_uuid`; partial unique `WHERE status = 'active'` per `user_id` |
| `zones` | Unique `(building_id, code)` |
| `checkpoints` | Unique `code`; index `zone_id`, `is_active` |
| `checkpoint_qr_codes` | Unique `public_id`; index `(checkpoint_id, status)` |
| `patrol_route_checkpoints` | Unique `(route_id, checkpoint_id)` dan `(route_id, sequence_order)` |
| `schedule_assignments` | Unique `(schedule_id, guard_user_id)`; index `guard_user_id` |
| `duty_sessions` | Unique `assignment_id`; partial unique `WHERE status = 'active'` per `guard_user_id` |
| `patrol_sessions` | Unique `(duty_session_id, run_number)`; partial unique `WHERE status = 'in_progress'` per `duty_session_id` |
| `patrol_session_checkpoints` | Unique `(patrol_session_id, checkpoint_id)` |
| `patrol_events` | Unique `(device_id, local_sequence)`; index `(patrol_session_id, occurred_at_device)` |
| `incident_recipients` | Unique `(incident_id, user_id)`; index `(user_id, acknowledged_at)` |
| `incidents` | Unique nullable `report_number`; index `(status, priority_id, received_at_server)` |
| `incident_documents` | Unique `(incident_id, version)` dan unique `document_number` |
| `sync_receipts` | Unique `(device_id, client_event_uuid)` dan `(device_id, local_sequence)` |
| `sync_changes` | Primary cursor (`BIGINT IDENTITY`); index `(entity_type, entity_id)` |
| `audit_logs` | Index `(subject_type, subject_id, created_at)` dan `(actor_user_id, created_at)` |

**Foreign key delete policy:** `ON DELETE RESTRICT` untuk master data yang sudah dipakai dan seluruh catatan operasional/audit. Gunakan `is_active = false` untuk menonaktifkan master data. Untuk MVP belum diperlukan Redis, Kafka, Elasticsearch, PostGIS, atau TimescaleDB.

---

## 5. Database Lokal Flutter (Drift / SQLite)

### 5.1 Kelompok Tabel Lokal
- **Master cache (12 tabel):** `cached_buildings`, `cached_zones`, `cached_checkpoints`, `cached_checkpoint_qr_keys`, `cached_checkpoint_checklist_items`, `cached_patrol_routes`, `cached_route_checkpoints`, `cached_shifts`, `cached_patrol_schedules`, `cached_schedule_assignments`, `cached_incident_categories`, `cached_incident_priorities`.
- **Operasional lokal (8 tabel):** `local_duty_sessions`, `local_patrol_sessions`, `local_patrol_session_checkpoints`, `local_patrol_events`, `local_checklist_results`, `local_incidents`, `local_incident_acknowledgements`, `local_media_assets`.
- **Sinkronisasi lokal (4 tabel):** `outbox_operations` (`operation_id`, `entity_type`, `entity_id`, `operation_type`, `payload_json`, `local_sequence`, `status`, `attempt_count`, `next_retry_at`, `last_error`, `created_at`), `sync_metadata`, `sync_conflicts`, `cached_urgent_incidents`.

### 5.2 Pengecualian & Keamanan Lokal
- **Face template/embedding:** disimpan terenkripsi terpisah dengan kunci Android Keystore (bukan kolom Drift biasa).
- **Bearer token:** disimpan di `flutter_secure_storage` (bukan SQLite atau `SharedPreferences`).
- **Offline permit:** tiket lokal bertanda tangan server dengan masa berlaku baseline **24 jam** setelah login online, registrasi perangkat valid, dan unduhan data bootstrap selesai.

### 5.3 Local Sync State Machine

```text
pending -> syncing -> synced
              |
              +-> retry_wait -> syncing
              |
              +-> rejected -> needs_review
```

- File lokal di app-private storage tidak boleh dihapus sebelum server mengonfirmasi upload media dan checksum.
- `sync_metadata` (cursor pull lokal) hanya boleh dimajukan setelah seluruh batch pull berhasil diterapkan ke Drift.

---

## 6. API Contract & Sinkronisasi (`packages/api-contracts/`)

| Method | Endpoint | Kegunaan |
| :--- | :--- | :--- |
| `POST` | `/api/v1/auth/login` | Login mobile |
| `POST` | `/api/v1/auth/logout` | Logout mobile |
| `GET` | `/api/v1/auth/me` | Profil dan hak akses |
| `POST` | `/api/v1/devices/register` | Registrasi perangkat |
| `POST` | `/api/v1/duty-sessions/start` | Check-in shift |
| `POST` | `/api/v1/duty-sessions/{id}/end` | Check-out shift |
| `POST` | `/api/v1/patrol-sessions` | Mulai patroli |
| `POST` | `/api/v1/sync/push` | Push batch event/outbox (`accepted`, `duplicate`, `rejected`, `needs_review`) |
| `GET` | `/api/v1/sync/pull?cursor={cursor}` | Pull perubahan server berbasis `sync_changes` + `next_cursor` |
| `POST` | `/api/v1/media/upload-intents` | Membuat upload intent ke S3 |
| `POST` | `/api/v1/media/{id}/complete` | Konfirmasi upload & verifikasi SHA-256 |
| `POST` | `/api/v1/incidents` | Membuat laporan insiden |
| `GET` | `/api/v1/incidents/urgent` | Daftar laporan urgent aktif |
| `POST` | `/api/v1/incidents/{id}/acknowledge` | Konfirmasi baca laporan urgent |

*(Route supervisor dipisahkan di prefix `/api/v1/admin` dengan middleware permission khusus).*

---

## 7. Blueprint Struktur Direktori Monorepo

### 7.1 Backend Laravel (`apps/server/`)

```text
apps/server/
├── app/
│   ├── Domain/
│   │   ├── Identity/      (Actions, DTOs, Enums, Models, Policies, Services)
│   │   ├── Device/        (Actions, Models, Policies, Services)
│   │   ├── Location/      (Actions, Models, Queries, Services)
│   │   ├── Scheduling/    (Actions, DTOs, Enums, Models, Queries, Services)
│   │   ├── Patrol/        (Actions, DTOs, Enums, Events, Models, Policies, Queries, Services)
│   │   ├── Evidence/      (Actions, Models, Services)
│   │   ├── Biometric/     (DTOs, Models, Services)
│   │   ├── Incident/      (Actions, DTOs, Enums, Events, Models, Policies, Queries, Services)
│   │   ├── Reporting/     (Actions, Documents, Exports, Services)
│   │   └── Sync/          (Actions, DTOs, Enums, Jobs, Models, Services)
│   ├── Http/
│   │   ├── Controllers/Api/V1/ (Auth, Device, Mobile, Admin)
│   │   ├── Middleware/
│   │   ├── Requests/Api/V1/    (Auth, Patrol, Incident, Sync)
│   │   └── Resources/Api/V1/   (MasterData, Patrol, Incident, Sync)
│   ├── Jobs/
│   ├── Notifications/
│   ├── Observers/
│   ├── Providers/
│   └── Support/           (Clock, Idempotency, Geo, Storage, UUID)
├── database/
│   ├── factories/
│   ├── migrations/        # Diurutkan 1..16 sesuai dependency tabel
│   └── seeders/           (DatabaseSeeder, SupervisorSeeder, IncidentCategorySeeder, IncidentPrioritySeeder, DemoLocationSeeder)
├── routes/api/v1/         (auth, devices, master-data, schedules, duty, patrol, evidence, incidents, sync, admin)
└── tests/
    ├── Feature/Api/V1/    (Authentication, Device, Scheduling, Patrol, Incident, Sync)
    ├── Unit/Domain/       (Patrol, Incident, Sync)
    └── Architecture/
```

### 7.2 Mobile Flutter (`apps/mobile/`)

```text
apps/mobile/
├── assets/
│   ├── images/ icons/ animations/
│   ├── qr_public_keys/
│   └── ml/ (face_embedding/, liveness/)
├── lib/
│   ├── main.dart, bootstrap.dart
│   ├── app/ (app.dart, router.dart, app_theme.dart, app_providers.dart)
│   ├── core/
│   │   ├── config/ constants/ logging/ utils/
│   │   ├── database/ (app_database.dart, tables/, daos/, migrations/)
│   │   ├── network/  (dio_client.dart, interceptors/, api_errors.dart, connectivity_monitor.dart)
│   │   ├── sync/     (sync_engine.dart, sync_scheduler.dart, outbox_processor.dart, pull_processor.dart, sync_models.dart, conflict_resolver.dart)
│   │   ├── security/ (secure_storage_service.dart, offline_permit_service.dart, device_identity_service.dart, crypto_service.dart)
│   │   ├── camera/ location/ notifications/ file_storage/ background/
│   ├── features/
│   │   ├── authentication/ device_registration/ dashboard/ duty/ schedule/
│   │   ├── patrol/ checkpoint/ checklist/ evidence/ face_verification/ incident/ profile/
│   └── shared/ (widgets/, models/, extensions/, validation/)
└── test/ (unit/, widget/, integration/, fixtures/) & integration_test/
```

### 7.3 Web Supervisor Dashboard (`apps/dashboard/`)
Stack: **Vue 3 + TypeScript + Vite + Vue Router + Pinia + TanStack Query + Axios** (Sanctum SPA cookie/session + CSRF, tanpa menyimpan token di `localStorage`).

```text
apps/dashboard/src/
├── main.ts, App.vue
├── app/        (router.ts, route_guards.ts, providers.ts, app_config.ts)
├── api/        (http_client.ts, csrf.ts, endpoints/, queries/, mutations/)
├── components/ (ui/, layout/, data-table/, maps/, forms/, feedback/)
├── features/
│   ├── authentication/ overview/ guards/ devices/ buildings/ zones/ checkpoints/
│   ├── routes/ schedules/ duty-monitoring/ patrol-monitoring/ incidents/
│   └── evidence/ documents/ reports/ audit-logs/
├── layouts/ pages/ stores/ composables/ utils/ styles/
└── types/ (generated/, app/)
```

### 7.4 Shared Contracts, Docs & Infra
- **`packages/api-contracts/`**: `openapi/openapi.yaml`, `schemas/` (`common`, `auth`, `master-data`, `patrol`, `evidence`, `incident`, `sync`), `events/`, `generated/` (`dart/`, `typescript/`).
- **`docs/`**: `prd/`, `architecture/`, `database/`, `api/`, `mobile/`, `operations/`, `adr/` (`0001-monorepo.md` s/d `0004-dashboard-spa.md`).
- **`infra/`**: `docker/` (`compose.yaml` PostgreSQL + MinIO untuk lokal), `reverse-proxy/nginx/`, `deployment/` (`server`, `dashboard`, `worker`), `backup/` (`database-backup.sh`, `object-storage-backup.sh`, `restore-test.sh`), `monitoring/`.

---

## 8. Strategi Pengujian & Urutan Implementasi

### 8.1 Cakupan Pengujian Wajib
- **Server (`tests/`):** Auth/device binding & revoke, RBAC, partial unique index (`active` device & `duty_session`), validasi *fixed/flexible* & *snapshot* rute, idempotency UUID + `payload_sha256` mismatch rejection, snapshot penerima *urgent*, PDF versioning immutable, akses media privat.
- **Flutter (`test/`):** Verifikasi QR offline, write-local-first ke Drift, *force close* recovery saat upload pending, retry tanpa duplikasi, pull cursor tidak maju jika batch gagal, masa berlaku *offline permit*, fallback *face verification*.
- **Dashboard (`tests/`):** Role guard, CRUD master & jadwal, monitoring patroli/duty, perubahan prioritas beralasan, acknowledgement, generate/revisi PDF, audit log read-only.
- **Pilot Lapangan:** Minimal 3 HP Android berbeda di kondisi sinyal stabil, lambat, mode pesawat, *force close*, baterai rendah, GPS indoor, dan saat laporan urgent dibuat ketika sebagian petugas offline.

### 8.2 Urutan Implementasi (11 Langkah)
1. **Freeze schema v1** (nama tabel, status, FK, UUID, timestamp, constraint).
2. **Laravel database foundation** (migrations berurutan 1–16, models, factories, seeders, index & partial constraints).
3. **OpenAPI contract** (`packages/api-contracts` + codegen tipe Dart & TypeScript).
4. **Server master data** (user/device, lokasi, QR, rute, jadwal).
5. **Dashboard master data** (Vue 3 SPA + Sanctum cookie auth).
6. **Flutter local foundation** (Drift + SQLCipher, secure storage, device registration, offline permit).
7. **Patrol core** (duty session, patrol session, QR, foto, checklist, outbox).
8. **Sync protocol** (push/pull via `sync_changes` cursor, idempotency, presigned media upload, retry).
9. **Incident workflow** (urgent broadcast, acknowledgement, tindak lanjut, `document_sequences` + PDF).
10. **Face verification** (enrollment terenkripsi, LiteRT on-device matching, liveness, audit metadata).
11. **Pilot, security review (OWASP MASVS) & backup/restore test.**

---

## 9. Keputusan Terbuka Sebelum Migration Production
1. Apakah 1 satpam mutlak 1 HP aktif atau diizinkan HP cadangan?
2. Apakah semua checkpoint wajib difoto atau dikonfigurasi per checkpoint?
3. Apakah *check-in* shift manual atau otomatis mengikuti jadwal?
4. Ketika laporan `URGENT` dibuat offline, apakah server hanya menargetkan `duty_sessions` aktif yang sudah tersinkron, atau termasuk `schedule_assignments` berjalan yang check-in-nya belum tersinkron?
5. Masa berlaku final *offline permit* (baseline awal: 24 jam).
6. Apakah supervisor membutuhkan *live map* atau cukup status patroli & lokasi event berbasis *polling*?
7. Kebijakan masa retensi foto, laporan, audit log, dan template wajah lokal (kepatuhan UU PDP).
