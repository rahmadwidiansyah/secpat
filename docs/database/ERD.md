# Security Patrol Management System — ERD v1.0

**Status:** Draft untuk baseline implementasi  
**Platform:** Flutter Android + Laravel API + PostgreSQL  
**Model operasional:** Satu kompleks kantor, 2–3 gedung, patroli individu, satu supervisor pusat, fixed/flexible route, offline-first.  
**Dokumen terkait:** [PROJECT_PLAN.md](../prd/PROJECT_PLAN.md) | [DATABASE_AND_PROJECT_STRUCTURE.md](./DATABASE_AND_PROJECT_STRUCTURE.md)

---

## 1. Keputusan Pemodelan

1. `users` menyimpan semua akun. `guards` adalah profil tambahan khusus satpam. Supervisor disimpan sebagai `users` dengan role `supervisor`.
2. Satu `schedule_assignment` mengikat satu satpam ke satu jadwal dan satu route. Patroli bersifat individu.
3. `duty_sessions` mencatat kehadiran selama shift. `patrol_sessions` mencatat satu putaran patroli. Satu duty session dapat memiliki beberapa patrol session.
4. Saat patrol session dimulai, daftar checkpoint rute disalin ke `patrol_session_checkpoints`. Snapshot ini mempertahankan aturan rute walaupun admin mengubah master route ketika patroli sedang berjalan/offline.
5. `patrol_events` bersifat append-only untuk audit aktivitas. Status kunjungan pada snapshot checkpoint adalah proyeksi operasional, bukan pengganti event log.
6. File fisik disimpan di object storage. `media_assets` menyimpan metadata dan lokasi file; tabel relasi menghubungkan file dengan event, insiden, atau tindakan penyelesaian.
7. Template wajah/embedding **tidak disimpan di PostgreSQL dan tidak disinkronkan**. Template tetap terenkripsi di perangkat. Server hanya menerima hasil verifikasi dan metadata minimum.
8. Foto selfie untuk face matching diproses lokal dan tidak disimpan/diunggah secara default. Simpan bukti verifikasi berupa hasil, model version, dan waktu. Kebijakan retensi dapat ditinjau terpisah.
9. Untuk laporan urgent, server membuat snapshot penerima dari duty session yang aktif ketika laporan pertama kali diterima server. Jika laporan dibuat offline, broadcast baru dapat dilakukan setelah laporan tersinkron.
10. Semua ID utama menggunakan UUID agar record dapat dibuat di perangkat sebelum tersambung ke server. Timestamp perangkat dan timestamp penerimaan server disimpan terpisah.

---

## 2. ERD — Master Data, Jadwal, dan Penugasan

```mermaid
erDiagram
    USERS ||--o| GUARDS : has_profile
    USERS ||--o{ DEVICES : registers
    USERS ||--o{ PATROL_SCHEDULES : creates
    USERS ||--o{ SCHEDULE_ASSIGNMENTS : assigned_guard
    BUILDINGS ||--o{ ZONES : contains
    ZONES ||--o{ CHECKPOINTS : contains
    CHECKPOINTS ||--o{ CHECKPOINT_QR_CODES : has_codes
    USERS ||--o{ CHECKPOINT_QR_CODES : issues
    PATROL_ROUTES ||--o{ PATROL_ROUTE_CHECKPOINTS : contains
    CHECKPOINTS ||--o{ PATROL_ROUTE_CHECKPOINTS : included_in
    SHIFTS ||--o{ PATROL_SCHEDULES : defines
    PATROL_SCHEDULES ||--o{ SCHEDULE_ASSIGNMENTS : has
    PATROL_ROUTES ||--o{ SCHEDULE_ASSIGNMENTS : assigned_route
    SCHEDULE_ASSIGNMENTS ||--o| DUTY_SESSIONS : starts
    USERS ||--o{ DUTY_SESSIONS : performs
    DEVICES ||--o{ DUTY_SESSIONS : checks_in_from

    USERS {
      uuid id PK
      string name
      string username UK
      string email UK
      string password_hash
      string role
      string status
      string phone
      timestamptz last_login_at
      timestamptz created_at
      timestamptz updated_at
    }
    GUARDS {
      uuid id PK
      uuid user_id FK,UK
      string employee_number UK
      date hired_at
      text notes
      timestamptz created_at
      timestamptz updated_at
    }
    DEVICES {
      uuid id PK
      uuid user_id FK
      string device_uuid UK
      string device_name
      string platform
      string manufacturer
      string model
      string app_version
      text public_key
      string key_fingerprint
      string status
      string fcm_token
      timestamptz last_seen_at
      timestamptz registered_at
      timestamptz revoked_at
    }
    BUILDINGS {
      uuid id PK
      string code UK
      string name
      text description
      boolean is_active
    }
    ZONES {
      uuid id PK
      uuid building_id FK
      string code
      string name
      string floor_label
      text description
      boolean is_active
    }
    CHECKPOINTS {
      uuid id PK
      uuid zone_id FK
      string code UK
      string name
      text location_description
      decimal latitude
      decimal longitude
      decimal gps_radius_m
      boolean requires_photo
      boolean is_active
    }
    CHECKPOINT_QR_CODES {
      uuid id PK
      uuid checkpoint_id FK
      uuid issued_by_user_id FK
      string public_id UK
      string key_id
      integer version
      string status
      timestamptz activated_at
      timestamptz revoked_at
    }
    PATROL_ROUTES {
      uuid id PK
      string code UK
      string name
      string sequence_mode
      integer version
      integer selfie_min
      integer selfie_max
      boolean is_active
      uuid created_by_user_id FK
      text description
    }
    PATROL_ROUTE_CHECKPOINTS {
      uuid id PK
      uuid route_id FK
      uuid checkpoint_id FK
      integer sequence_order
      boolean is_required
      boolean photo_required
      integer minimum_dwell_seconds
    }
    SHIFTS {
      uuid id PK
      string code UK
      string name
      time starts_at
      time ends_at
      boolean crosses_midnight
      boolean is_active
    }
    PATROL_SCHEDULES {
      uuid id PK
      uuid shift_id FK
      uuid created_by_user_id FK
      date duty_date
      timestamptz starts_at
      timestamptz ends_at
      integer early_start_minutes
      integer late_grace_minutes
      string status
      text notes
    }
    SCHEDULE_ASSIGNMENTS {
      uuid id PK
      uuid schedule_id FK
      uuid guard_user_id FK
      uuid route_id FK
      integer expected_patrol_count
      string status
    }
    DUTY_SESSIONS {
      uuid id PK
      uuid assignment_id FK,UK
      uuid guard_user_id FK
      uuid device_id FK
      timestamptz check_in_device_at
      timestamptz check_in_server_at
      timestamptz check_out_device_at
      timestamptz check_out_server_at
      string status
    }
```

---

## 3. ERD — Pelaksanaan Patroli, Checklist, Bukti, dan Verifikasi

```mermaid
erDiagram
    DUTY_SESSIONS ||--o{ PATROL_SESSIONS : contains
    PATROL_ROUTES ||--o{ PATROL_SESSIONS : source_route
    PATROL_SESSIONS ||--|{ PATROL_SESSION_CHECKPOINTS : snapshots
    CHECKPOINTS ||--o{ PATROL_SESSION_CHECKPOINTS : visited_point
    PATROL_SESSION_CHECKPOINTS ||--o{ PATROL_EVENTS : records
    PATROL_SESSIONS ||--o{ PATROL_EVENTS : logs
    USERS ||--o{ PATROL_EVENTS : actor
    DEVICES ||--o{ PATROL_EVENTS : generated_on
    CHECKPOINTS ||--o{ CHECKPOINT_CHECKLIST_ITEMS : defines
    PATROL_SESSION_CHECKPOINTS ||--o{ PATROL_CHECKLIST_RESULTS : has_results
    CHECKPOINT_CHECKLIST_ITEMS ||--o{ PATROL_CHECKLIST_RESULTS : source_item
    PATROL_EVENTS ||--o{ PATROL_EVENT_MEDIA : attaches
    MEDIA_ASSETS ||--o{ PATROL_EVENT_MEDIA : referenced_by
    USERS ||--o{ MEDIA_ASSETS : uploads
    DEVICES ||--o{ MEDIA_ASSETS : captured_on
    PATROL_SESSIONS ||--o{ FACE_VERIFICATIONS : verifies_during
    DUTY_SESSIONS ||--o{ FACE_VERIFICATIONS : verifies_during
    PATROL_EVENTS ||--o{ FACE_VERIFICATIONS : result_event

    PATROL_SESSIONS {
      uuid id PK
      uuid duty_session_id FK
      uuid route_id FK
      integer route_version_snapshot
      integer run_number
      string sequence_mode_snapshot
      timestamptz started_at_device
      timestamptz started_at_server
      timestamptz completed_at_device
      timestamptz completed_at_server
      string status
      jsonb completion_summary
    }
    PATROL_SESSION_CHECKPOINTS {
      uuid id PK
      uuid patrol_session_id FK
      uuid checkpoint_id FK
      uuid source_route_checkpoint_id FK
      string checkpoint_code_snapshot
      string checkpoint_name_snapshot
      string zone_name_snapshot
      string building_name_snapshot
      integer planned_order
      boolean is_required
      boolean photo_required
      integer minimum_dwell_seconds
      string status
      timestamptz visited_at_device
    }
    PATROL_EVENTS {
      uuid id PK
      uuid patrol_session_id FK
      uuid session_checkpoint_id FK
      uuid actor_user_id FK
      uuid device_id FK
      bigint local_sequence
      string event_type
      string validation_status
      string validation_reason
      timestamptz occurred_at_device
      timestamptz received_at_server
      decimal latitude
      decimal longitude
      decimal gps_accuracy_m
      jsonb payload
    }
    CHECKPOINT_CHECKLIST_ITEMS {
      uuid id PK
      uuid checkpoint_id FK
      string item_key
      string label
      text description
      boolean is_required
      integer sort_order
      boolean is_active
    }
    PATROL_CHECKLIST_RESULTS {
      uuid id PK
      uuid session_checkpoint_id FK
      uuid checklist_item_id FK
      string item_key_snapshot
      string label_snapshot
      string result
      text note
      timestamptz checked_at_device
    }
    MEDIA_ASSETS {
      uuid id PK
      uuid uploaded_by_user_id FK
      uuid device_id FK
      string storage_disk
      string storage_key
      string original_filename
      string mime_type
      bigint size_bytes
      string sha256
      string source
      decimal latitude
      decimal longitude
      decimal gps_accuracy_m
      timestamptz captured_at_device
      timestamptz received_at_server
      string storage_status
    }
    PATROL_EVENT_MEDIA {
      uuid id PK
      uuid patrol_event_id FK
      uuid media_asset_id FK
      string media_role
      text caption
    }
    FACE_VERIFICATIONS {
      uuid id PK
      uuid guard_user_id FK
      uuid device_id FK
      uuid duty_session_id FK
      uuid patrol_session_id FK
      uuid patrol_event_id FK
      string purpose
      string result
      string liveness_result
      string model_version
      string threshold_profile
      decimal similarity_score
      timestamptz performed_at_device
      timestamptz received_at_server
    }
```

---

## 4. ERD — Laporan Insiden, Broadcast, Tindak Lanjut, dan Dokumen

```mermaid
erDiagram
    USERS ||--o{ INCIDENTS : reports
    DUTY_SESSIONS ||--o{ INCIDENTS : reported_during
    PATROL_SESSIONS ||--o{ INCIDENTS : discovered_during
    INCIDENT_CATEGORIES ||--o{ INCIDENTS : categorizes
    INCIDENT_PRIORITIES ||--o{ INCIDENTS : prioritizes
    BUILDINGS ||--o{ INCIDENTS : occurs_at
    ZONES ||--o{ INCIDENTS : occurs_at
    CHECKPOINTS ||--o{ INCIDENTS : occurs_at
    INCIDENTS ||--o{ INCIDENT_ATTACHMENTS : has
    MEDIA_ASSETS ||--o{ INCIDENT_ATTACHMENTS : attached
    INCIDENTS ||--o{ INCIDENT_RECIPIENTS : broadcasts_to
    USERS ||--o{ INCIDENT_RECIPIENTS : receives
    DUTY_SESSIONS ||--o{ INCIDENT_RECIPIENTS : recipient_duty
    INCIDENTS ||--o{ INCIDENT_ASSIGNMENTS : assigns
    USERS ||--o{ INCIDENT_ASSIGNMENTS : assigned_guard
    USERS ||--o{ INCIDENT_ASSIGNMENTS : assigned_by
    INCIDENTS ||--o{ INCIDENT_ACTIONS : has_actions
    USERS ||--o{ INCIDENT_ACTIONS : performs
    INCIDENT_ACTIONS ||--o{ INCIDENT_ACTION_MEDIA : attaches
    MEDIA_ASSETS ||--o{ INCIDENT_ACTION_MEDIA : referenced_by
    INCIDENTS ||--o{ INCIDENT_DOCUMENTS : produces
    USERS ||--o{ INCIDENT_DOCUMENTS : generates
    MEDIA_ASSETS ||--o{ INCIDENT_DOCUMENTS : pdf_file

    INCIDENT_CATEGORIES {
      uuid id PK
      string code UK
      string name
      text description
      boolean is_active
    }
    INCIDENT_PRIORITIES {
      uuid id PK
      string code UK
      string name
      integer severity_order
      boolean broadcast_to_on_duty
      boolean requires_acknowledgement
      boolean is_active
    }
    INCIDENTS {
      uuid id PK
      string report_number UK
      uuid reporter_user_id FK
      uuid duty_session_id FK
      uuid patrol_session_id FK
      uuid category_id FK
      uuid priority_id FK
      uuid building_id FK
      uuid zone_id FK
      uuid checkpoint_id FK
      string title
      text description
      string status
      timestamptz occurred_at_device
      timestamptz reported_at_device
      timestamptz received_at_server
      decimal latitude
      decimal longitude
      decimal gps_accuracy_m
      timestamptz resolved_at
      timestamptz closed_at
    }
    INCIDENT_ATTACHMENTS {
      uuid id PK
      uuid incident_id FK
      uuid media_asset_id FK
      string attachment_type
      text caption
    }
    INCIDENT_RECIPIENTS {
      uuid id PK
      uuid incident_id FK
      uuid user_id FK
      uuid duty_session_id FK
      string notification_status
      string provider_message_id
      timestamptz queued_at
      timestamptz sent_at
      timestamptz acknowledged_at
    }
    INCIDENT_ASSIGNMENTS {
      uuid id PK
      uuid incident_id FK
      uuid assigned_to_user_id FK
      uuid assigned_by_user_id FK
      string status
      timestamptz assigned_at
      timestamptz completed_at
    }
    INCIDENT_ACTIONS {
      uuid id PK
      uuid incident_id FK
      uuid actor_user_id FK
      string action_type
      text note
      jsonb metadata
      timestamptz created_at
    }
    INCIDENT_ACTION_MEDIA {
      uuid id PK
      uuid incident_action_id FK
      uuid media_asset_id FK
      string media_role
    }
    INCIDENT_DOCUMENTS {
      uuid id PK
      uuid incident_id FK
      uuid generated_by_user_id FK
      uuid media_asset_id FK
      uuid supersedes_document_id FK
      string document_number UK
      integer version
      jsonb content_snapshot
      string sha256
      string status
      timestamptz generated_at
    }
    DOCUMENT_SEQUENCES {
      uuid id PK
      string sequence_key UK
      string period_key
      bigint last_number
      timestamptz updated_at
    }
```

---

## 5. ERD — Sinkronisasi dan Audit

```mermaid
erDiagram
    DEVICES ||--o{ SYNC_RECEIPTS : submits
    DEVICES ||--o| DEVICE_SYNC_CURSORS : has_cursor
    USERS ||--o{ AUDIT_LOGS : acts
    DEVICES ||--o{ AUDIT_LOGS : originates

    SYNC_RECEIPTS {
      uuid id PK
      uuid device_id FK
      uuid client_event_uuid UK
      bigint local_sequence
      string entity_type
      string result_code
      string payload_sha256
      timestamptz received_at
    }
    SYNC_CHANGES {
      bigint cursor PK
      string entity_type
      uuid entity_id
      string change_type
      jsonb payload
      timestamptz created_at
    }
    DEVICE_SYNC_CURSORS {
      uuid id PK
      uuid device_id FK,UK
      bigint last_pull_cursor
      timestamptz last_successful_sync_at
      timestamptz updated_at
    }
    AUDIT_LOGS {
      uuid id PK
      uuid actor_user_id FK
      uuid device_id FK
      string action
      string subject_type
      uuid subject_id
      jsonb before_values
      jsonb after_values
      string request_id
      string ip_address
      timestamptz created_at
    }
```

---

## 6. Data Dictionary dan Aturan Tabel

### 6.1 Master Data dan Akun

| Tabel | Kolom Penting | Aturan |
| :--- | :--- | :--- |
| `users` | `id`, `name`, `email`, `password_hash`, `role`, `status` | `role`: `supervisor` atau `guard`; email unik. Password disimpan sebagai hash. |
| `guards` | `user_id`, `employee_number`, `hired_at` | Satu profil satpam per user; `user_id` dan nomor pegawai unik. |
| `devices` | `user_id`, `device_uuid`, `status`, `fcm_token` | Device UUID unik. Maksimal satu perangkat aktif per pengguna pada MVP; gunakan partial unique index PostgreSQL untuk `status = 'active'`. Token FCM dapat berubah. |
| `buildings` | `code`, `name`, `is_active` | Kode gedung unik. |
| `zones` | `building_id`, `code`, `name`, `floor_label` | `UNIQUE(building_id, code)`. |
| `checkpoints` | `zone_id`, `code`, `latitude`, `longitude`, `gps_radius_m` | Koordinat boleh null untuk titik indoor yang GPS-nya tidak dapat diandalkan. QR tetap menjadi bukti utama kunjungan. |
| `checkpoint_qr_codes` | `checkpoint_id`, `public_id`, `key_id`, `version`, `status` | Public ID unik. Private signing key tidak disimpan di tabel ini. Pencabutan QR mempertahankan histori versi. |

### 6.2 Rute dan Jadwal

| Tabel | Kolom Penting | Aturan |
| :--- | :--- | :--- |
| `patrol_routes` | `code`, `name`, `sequence_mode`, `selfie_min`, `selfie_max` | `sequence_mode`: `fixed` atau `flexible`. Validasi `selfie_min <= selfie_max`. |
| `patrol_route_checkpoints` | `route_id`, `checkpoint_id`, `sequence_order`, `is_required`, `photo_required` | `UNIQUE(route_id, checkpoint_id)` dan `UNIQUE(route_id, sequence_order)`. |
| `shifts` | `code`, `starts_at`, `ends_at`, `crosses_midnight` | Template shift, bukan kehadiran aktual. |
| `patrol_schedules` | `shift_id`, `duty_date`, `starts_at`, `ends_at`, `status` | Satu record mewakili satu kejadian jadwal operasional pada tanggal tertentu. |
| `schedule_assignments` | `schedule_id`, `guard_user_id`, `route_id`, `expected_patrol_count` | Satu assignment untuk satu satpam. `UNIQUE(schedule_id, guard_user_id)`. |
| `duty_sessions` | `assignment_id`, `guard_user_id`, `device_id`, check-in/out timestamps | Maksimal satu duty session per assignment. Partial unique index menjaga satu duty session aktif per satpam. |

### 6.3 Pelaksanaan Patroli

| Tabel | Kolom Penting | Aturan |
| :--- | :--- | :--- |
| `patrol_sessions` | `duty_session_id`, `route_id`, `run_number`, `sequence_mode_snapshot`, `status` | Satu duty session dapat memiliki beberapa putaran. `UNIQUE(duty_session_id, run_number)`. |
| `patrol_session_checkpoints` | `patrol_session_id`, `checkpoint_id`, `planned_order`, `is_required`, `photo_required`, `status` | Snapshot rute pada saat patroli dimulai. Jangan mengubah snapshot ketika master route diedit. |
| `patrol_events` | `event_type`, `validation_status`, `occurred_at_device`, `received_at_server`, `local_sequence`, `payload` | Append-only. `UNIQUE(device_id, local_sequence)` dan UUID event unik. Server memvalidasi ulang semua event ketika sync. |
| `checkpoint_checklist_items` | `checkpoint_id`, `item_key`, `label`, `is_required` | Checklist template pada checkpoint. |
| `patrol_checklist_results` | `session_checkpoint_id`, `checklist_item_id`, `label_snapshot`, `result` | Simpan label snapshot agar hasil lama tidak berubah ketika template diedit. |

### 6.4 Foto dan Verifikasi

| Tabel | Kolom Penting | Aturan |
| :--- | :--- | :--- |
| `media_assets` | `storage_key`, `mime_type`, `size_bytes`, `sha256`, metadata GPS dan capture time | File private. Gunakan hash untuk pemeriksaan integritas, bukan sebagai bukti tunggal keaslian foto. |
| `patrol_event_media` | `patrol_event_id`, `media_asset_id`, `media_role` | Menghubungkan foto lokasi dengan event yang sesuai. |
| `face_verifications` | `guard_user_id`, `device_id`, `purpose`, `result`, `liveness_result`, `model_version` | Hanya metadata hasil verifikasi. Tidak ada embedding atau template wajah di server. |

### 6.5 Laporan Insiden

| Tabel | Kolom Penting | Aturan |
| :--- | :--- | :--- |
| `incident_categories` | `code`, `name`, `is_active` | Kategori dapat dikelola supervisor. |
| `incident_priorities` | `code`, `severity_order`, `broadcast_to_on_duty`, `requires_acknowledgement` | Aturan broadcast ditentukan konfigurasi prioritas di server, bukan dipercaya dari aplikasi satpam. |
| `incidents` | `report_number`, reporter, category, priority, location, `status`, timestamps | `report_number` dibuat server ketika pertama kali diterima. Offline incident menggunakan UUID lokal sampai mendapat nomor resmi server. |
| `incident_attachments` | `incident_id`, `media_asset_id`, `attachment_type` | Lampiran foto kejadian. |
| `incident_recipients` | `incident_id`, `user_id`, `duty_session_id`, notification status, `acknowledged_at` | Snapshot penerima urgent pada saat server menerima laporan. Satu laporan hanya satu recipient row per user. |
| `incident_assignments` | `incident_id`, `assigned_to_user_id`, `assigned_by_user_id`, `status` | Penugasan tindak lanjut. Riwayat penugasan tidak ditimpa. |
| `incident_actions` | `incident_id`, `actor_user_id`, `action_type`, `note` | Catatan proses, verifikasi, perubahan status dan penyelesaian. |
| `incident_action_media` | `incident_action_id`, `media_asset_id`, `media_role` | Foto bukti tindak lanjut/penyelesaian. |
| `incident_documents` | `document_number`, `version`, `content_snapshot`, `sha256`, `media_asset_id` | PDF immutable per versi. Revisi menghasilkan record baru dan dapat menunjuk versi sebelumnya melalui `supersedes_document_id`. |

### 6.6 Sinkronisasi dan Audit

| Tabel | Kolom Penting | Aturan |
| :--- | :--- | :--- |
| `sync_receipts` | `device_id`, `client_event_uuid`, `local_sequence`, `entity_type`, `result_code`, `payload_sha256` | Idempotency receipt untuk mencegah event yang sama diproses dua kali. `UNIQUE(device_id, client_event_uuid)` dan `UNIQUE(device_id, local_sequence)`. |
| `sync_changes` | `cursor` (BIGINT IDENTITY), `entity_type`, `entity_id`, `change_type`, `payload` | Change feed monotonik untuk *mobile pull sync* (lebih aman dibanding filter `updated_at`). |
| `device_sync_cursors` | `device_id`, `last_pull_cursor`, `last_successful_sync_at` | Menyimpan posisi pull per perangkat. Cursor server bersifat monotonik. |
| `document_sequences` | `sequence_key`, `period_key`, `last_number` | Penerbitan nomor laporan/dokumen resmi secara transaksional aman di server. |
| `audit_logs` | actor, device, action, subject, before/after JSON, request ID | Append-only. Akses dan retensi dibatasi. Hindari menyimpan password, token, template wajah, atau data rahasia ke JSON audit. |

---

## 7. Enum dan Nilai Status yang Disarankan

Nilai berikut dapat diwujudkan sebagai PostgreSQL enum atau `varchar` dengan `CHECK` constraint. Untuk MVP, `varchar + CHECK` lebih mudah diubah melalui migration.

| Field | Nilai |
| :--- | :--- |
| `users.role` | `supervisor`, `guard` |
| `users.status` | `active`, `inactive`, `suspended` |
| `devices.status` | `pending`, `active`, `revoked` |
| `patrol_routes.sequence_mode` | `fixed`, `flexible` |
| `patrol_schedules.status` | `draft`, `published`, `cancelled`, `completed` |
| `schedule_assignments.status` | `assigned`, `accepted`, `cancelled`, `completed` |
| `duty_sessions.status` | `active`, `completed`, `exception` |
| `patrol_sessions.status` | `in_progress`, `completed`, `incomplete`, `cancelled` |
| `patrol_session_checkpoints.status` | `pending`, `visited`, `skipped`, `exception` |
| `patrol_events.event_type` | `patrol_started`, `qr_scanned`, `checkpoint_photo_captured`, `checklist_submitted`, `selfie_challenge`, `face_verified`, `face_verification_failed`, `checkpoint_skipped`, `patrol_completed`, `exception_recorded` |
| `patrol_events.validation_status` | `valid`, `warning`, `rejected`, `pending_server_validation` |
| `patrol_checklist_results.result` | `pass`, `fail`, `not_applicable` |
| `media_assets.storage_status` | `pending`, `stored`, `quarantined`, `deleted` |
| `face_verifications.result` | `passed`, `failed`, `manual_review`, `unavailable` |
| `face_verifications.liveness_result` | `passed`, `failed`, `inconclusive`, `not_checked` |
| `incidents.status` | `submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected` |
| `incident_recipients.notification_status` | `queued`, `sent`, `failed` |
| `incident_assignments.status` | `assigned`, `accepted`, `in_progress`, `completed`, `cancelled` |
| `incident_documents.status` | `generated`, `published`, `superseded`, `voided` |

---

## 8. Constraint dan Index Penting PostgreSQL

Implementasi migration perlu memasang constraint berikut:

1. `guards.user_id` unique.
2. `devices.device_uuid` unique.
3. Maksimal satu perangkat `active` per `user_id` pada MVP: partial unique index `WHERE status = 'active'`.
4. `zones`: unique `(building_id, code)`.
5. `patrol_route_checkpoints`: unique `(route_id, checkpoint_id)` dan `(route_id, sequence_order)`.
6. `schedule_assignments`: unique `(schedule_id, guard_user_id)`.
7. `duty_sessions.assignment_id` unique.
8. Maksimal satu duty session aktif per satpam: partial unique index `WHERE status = 'active'`.
9. `patrol_sessions`: unique `(duty_session_id, run_number)`.
10. `patrol_session_checkpoints`: unique `(patrol_session_id, checkpoint_id)`.
11. `patrol_events`: unique `(device_id, local_sequence)` dan unique UUID event.
12. `incident_recipients`: unique `(incident_id, user_id)`.
13. `incident_documents`: unique `(incident_id, version)` dan unique `document_number`.
14. `sync_receipts.client_event_uuid` unique.
15. Index pencarian pada `patrol_events(patrol_session_id, occurred_at_device)`, `incidents(status, priority_id, received_at_server)`, `duty_sessions(guard_user_id, status)`, dan `media_assets(sha256)`.
16. Gunakan `ON DELETE RESTRICT` untuk data operasional dan audit yang sudah direferensikan. Nonaktifkan master data dengan `is_active` atau `status`, jangan menghapusnya secara fisik.

> Untuk unique index bersyarat, gunakan partial index PostgreSQL, bukan hanya validasi di Laravel. Validasi aplikasi tetap diperlukan untuk pesan error yang ramah pengguna.

---

## 9. Kebijakan Sinkronisasi yang Terkait ERD

### 9.1 Identitas dan Idempotency
- UUID record patroli, event, incident, dan attachment dibuat di perangkat saat offline.
- Ketika push, server mencatat `sync_receipts` sebelum/bersamaan dengan pemrosesan transaksi.
- Jika UUID yang sama dikirim ulang dengan payload hash yang sama (`payload_sha256`), server mengembalikan hasil penerimaan sebelumnya.
- Jika UUID sama datang dengan payload hash berbeda, server menolak dan membuat audit/security event; jangan menimpa record sebelumnya.

### 9.2 Waktu
Untuk aktivitas yang dibuat offline, simpan setidaknya:
- `occurred_at_device`: waktu menurut perangkat.
- `received_at_server`: waktu server menerima event.

Jangan menganggap timestamp perangkat sepenuhnya tepercaya. Server dapat menandai selisih waktu yang tidak wajar untuk ditinjau.

### 9.3 Urutan Event
`local_sequence` meningkat pada setiap perangkat. Jika terdapat gap, server dapat menandai sync belum lengkap. Namun event yang datang terlambat tidak boleh dibuang hanya karena urutannya lebih kecil; masukkan event dan tandai keterlambatan.

### 9.4 File Foto
Metadata event dan incident dapat diterima lebih dahulu. File binary dikirim terpisah. `media_assets.storage_status` berubah menjadi `stored` setelah server memverifikasi upload dan checksum. Aplikasi hanya menandai file lokal sebagai aman dihapus setelah konfirmasi final.

### 9.5 Broadcast Urgent
Saat incident urgent diterima server:
1. Simpan incident dan timestamp server.
2. Ambil duty session yang `active` pada saat penerimaan.
3. Buat `incident_recipients` untuk setiap satpam aktif, kecuali pelapor bila kebijakan operasional memilih mengecualikannya.
4. Kirim FCM ke perangkat aktif milik penerima.
5. Catat status pengiriman dan acknowledgement terpisah.

Laporan urgent yang dibuat offline baru dapat dibroadcast ketika sudah diterima server. Pada saat itu, snapshot penerima mengikuti duty session aktif ketika laporan diterima server. Ini perlu ditampilkan jelas sebagai `occurred_at_device` berbeda dengan `received_at_server`.

---

## 10. Hal yang Sengaja Tidak Dimasukkan ke Database Server

| Data | Lokasi | Alasan |
| :--- | :--- | :--- |
| Face embedding/template | Encrypted local storage di HP | Minimisasi data biometrik dan verifikasi in-device. |
| Foto frame sementara saat face matching | Memori proses lokal | Tidak perlu dipertahankan jika tidak menjadi bukti dokumentasi yang diminta. |
| Sync outbox lengkap | Database lokal Drift | Antrean lokal adalah tanggung jawab perangkat; server menyimpan receipt dan hasil penerimaan. |
| Password plaintext | Tidak disimpan | Hanya password hash. |
| Private signing key QR | Secret management backend | Tidak boleh berada di database operasional atau aplikasi mobile. |

---

## 11. Catatan Implementasi dan Keputusan Lanjutan

ERD ini adalah **logical ERD v1.0**, belum migration SQL final. Sebelum migration dibuat, keputusan berikut perlu difinalkan dalam API/technical specification:

1. Apakah satu satpam boleh memiliki lebih dari satu HP aktif. Baseline saat ini: satu HP aktif.
2. Pelapor yang masih berstatus on-duty ikut masuk snapshot penerima urgent; aplikasi boleh menampilkan laporan sebagai laporan miliknya tanpa membuat notifikasi duplikat yang mengganggu.
3. Durasi retensi foto, laporan, audit, dan hasil verifikasi wajah.
4. Frekuensi dan metode pre-generation selfie challenge agar tetap dapat diverifikasi saat patroli dimulai offline.
5. Definisi tepat status `on duty` ketika satpam sedang istirahat dalam shift.
6. Apakah nomor laporan mengikuti format administrasi kantor yang sudah ada.

**Saran urutan migration:**  
`akun/perangkat` → `lokasi` → `rute/jadwal` → `duty/patrol` → `media/verifikasi` → `incident` → `sync/audit`.  
Jangan membuat seluruh migration sekaligus tanpa feature tests untuk unique constraints, transaksi sync, dan pengiriman ulang event.
