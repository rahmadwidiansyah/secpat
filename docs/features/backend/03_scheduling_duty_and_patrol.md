# Backend 03 — Scheduling, Duty & Patrol Sessions

**Platform:** Backend API (`apps/server/` — Laravel 13 + PostgreSQL)  
**Domain Modules:** `app/Domain/Scheduling/`, `app/Domain/Patrol/`  
**Dokumen Acuan:** [01 — Fondasi Database](../../database/01_DATABASE_FOUNDATION_PLAN.md) | [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)

---

## 1. Ringkasan & Tujuan
Mengelola template *shift*, penjadwalan harian (`patrol_schedules`), penugasan individu (`schedule_assignments`), siklus `duty_sessions`, inisiasi `patrol_sessions` beserta pembuatan *snapshot* `patrol_session_checkpoints`, serta proyeksi state patroli berdasarkan event yang diterima server.

---

## 2. Aturan Bisnis & Validasi
1. **Penjadwalan & Penugasan Individu:**
   - `shifts` menyimpan template jam kerja (termasuk `crosses_midnight`).
   - `patrol_schedules` menyimpan tanggal dan waktu aktual (`starts_at`, `ends_at`, `early_start_minutes`, `late_grace_minutes`).
   - `schedule_assignments` mengikat 1 satpam (`guard_user_id`) ke 1 jadwal (`schedule_id`) dan 1 rute (`route_id`) beserta `expected_patrol_count`.
   - Penugasan yang tumpang tindih untuk satpam yang sama ditolak keras. Backend memeriksa lebih dulu, lalu PostgreSQL `EXCLUDE USING gist` menjadi pengaman terakhir. Penugasan berstatus `cancelled` tidak menghalangi penugasan baru pada window yang sama.
2. **Duty Session (Online Start Required):**
   - `POST /api/v1/duty-sessions/start` memvalidasi perangkat aktif, penugasan sah, dan menegakkan maksimal **1 `duty_sessions` aktif** per satpam via partial unique index PostgreSQL (`WHERE status = 'active'`).
   - Status `active` mencakup seluruh periode shift termasuk saat satpam istirahat—menjadi acuan penerima broadcast `URGENT`.
3. **Patrol Session & Route Snapshot (Online Start Required):**
   - Saat `POST /api/v1/patrol-sessions` dipanggil online, server memvalidasi `duty_session` aktif dan tidak ada `patrol_session` lain yang `in_progress`.
   - Server menyalin titik rute aktif ke `patrol_session_checkpoints` (kode, nama, zona, gedung, `planned_order`, `is_required`, `photo_required`, `minimum_dwell_seconds`) dan menghasilkan daftar tantangan *random selfie* sesuai `selfie_min`/`selfie_max` sehingga dapat dieksekusi meskipun perangkat kemudian menjadi **offline**.
4. **Validasi Penyelesaian Rute:**
   - **Fixed Route:** Server memeriksa urutan kunjungan event `patrol.checkpoint_scanned` dan memastikan setiap titik yang terlewat memiliki alasan pengecualian (`patrol.checkpoint_skipped`).
   - **Flexible Route:** Server memastikan seluruh titik dengan `is_required = true` telah berstatus `visited` (atau memiliki alasan skip sah) sebelum memproyeksikan status `completed`.

---

## 3. Komponen Kode, Tabel & Endpoint
- **Domain & HTTP:** `app/Domain/Scheduling/`, `app/Domain/Patrol/`, `app/Http/Controllers/Api/V1/Mobile/`, `app/Http/Controllers/Api/V1/Admin/`.
- **Tabel PostgreSQL:** `shifts`, `patrol_schedules`, `schedule_assignments`, `duty_sessions`, `patrol_sessions`, `patrol_session_checkpoints`, `patrol_events`, `patrol_checklist_results`.
- **Endpoint API:**
  - `GET /api/v1/schedules`
  - `POST /api/v1/duty-sessions/start`, `POST /api/v1/duty-sessions/{id}/end`
  - `POST /api/v1/patrol-sessions`, `GET /api/v1/patrol-sessions/{id}`, `POST /api/v1/patrol-sessions/{id}/events`, `POST /api/v1/patrol-sessions/{id}/complete`
  - Admin: CRUD `/api/v1/admin/shifts`, `/api/v1/admin/schedules`, `/api/v1/admin/assignments`, monitoring `/api/v1/admin/duty-sessions`, `/api/v1/admin/patrol-sessions`.

---

## 4. Acceptance Criteria
- [ ] Partial unique index menolak pembukaan 2 `duty_sessions` aktif sekaligus untuk satpam yang sama.
- [ ] Perubahan master rute setelah `patrol_sessions` dimulai tidak mengubah `patrol_session_checkpoints` sesi berjalan.
- [ ] *Fixed route* yang melompati titik tanpa event `patrol.checkpoint_skipped` ditandai sebagai pelanggaran urutan (`warning`/`incomplete`).
- [ ] Satu `duty_session` dapat menampung beberapa `patrol_sessions` berurutan (`run_number` 1, 2, dst.).
