# Backend 01 — Auth, Device Binding & RBAC

**Platform:** Backend API (`apps/server/` — Laravel 13 + PostgreSQL + Laravel Sanctum)  
**Domain Modules:** `app/Domain/Identity/`, `app/Domain/Device/`  
**Dokumen Acuan:** [01 — Fondasi Database](../../database/01_DATABASE_FOUNDATION_PLAN.md) | [ERD](../../database/ERD.md)

---

## 1. Ringkasan & Tujuan
Mengelola autentikasi dua saluran (Sanctum Personal Access Token per perangkat untuk Android dan Sanctum SPA Cookie/CSRF untuk Dashboard Web), otorisasi berbasis role (`guard` vs `supervisor`), pengikatan 1 perangkat aktif per satpam, penerbitan *offline lease*, dan pencabutan akses perangkat jarak jauh.

---

## 2. Aturan Bisnis & Keamanan
1. **Dua Mekanisme Autentikasi Terpisah:**
   - **Mobile (`guard`):** `POST /api/v1/auth/login` menerbitkan Sanctum Personal Access Token dengan *abilities* terbatas dan terikat pada `device_id` & `installation_id`.
   - **Web Dashboard (`supervisor`):** Sanctum stateful SPA cookie/session + perlindungan CSRF (tanpa token di browser `localStorage`).
2. **RBAC Dua Role MVP:**
   - `guard`: hanya dapat mengakses data miliknya (`schedules`, `duty-sessions`, `patrol-sessions`, `sync`, `incidents` milik sendiri / `urgent` yang ditujukan padanya).
   - `supervisor`: akses penuh endpoint `/api/v1/admin/*` untuk master data, monitoring, manajemen akun/perangkat, tindak lanjut insiden, PDF, dan `audit_logs`.
3. **1 Perangkat Aktif per Satpam:**
   - Ditegakkan di level database menggunakan PostgreSQL *partial unique index* pada `devices(user_id) WHERE status = 'active'` (atau `revoked_at IS NULL`).
4. **Device Revocation Instan:**
   - Saat supervisor mencabut perangkat (`DELETE /api/v1/admin/devices/{id}`), server mengisi `revoked_at`, mengubah status menjadi `revoked`, dan mencabut seluruh Sanctum token milik perangkat tersebut. Request mobile berikutnya langsung ditolak dengan error code `DEVICE_REVOKED`.
5. **Penerbitan Offline Lease:**
   - Saat login/bootstrap, server menerbitkan objek *offline lease* (`lease_id`, `user_id`, `device_id`, `installation_id`, `issued_at`, `expires_at`, `scopes`, `signature`) yang ditandatangani private key server untuk mendukung kelanjutan sesi yang sudah dimulai saat koneksi terputus.

---

## 3. Komponen Kode, Tabel & Endpoint
- **Domain & HTTP:**
  - `app/Domain/Identity/{Actions,DTOs,Enums,Models,Policies,Services}`
  - `app/Domain/Device/{Actions,Models,Policies,Services}`
  - `app/Http/Controllers/Api/V1/{Auth,Device}/`
- **Tabel PostgreSQL:** `users`, `guards`, `devices`, `device_sessions`, `personal_access_tokens`, `sessions`.
- **Endpoint API:**
  - Bootstrap: `GET /api/v1/setup/status`, `POST /api/v1/setup` (one-time first supervisor)
  - `POST /api/v1/auth/login`, `POST /api/v1/auth/session-login` (dashboard cookie + CSRF), `POST /api/v1/auth/logout`, `GET /api/v1/auth/me`, `PATCH /api/v1/auth/password`
  - `POST /api/v1/devices/register`, `POST /api/v1/devices/refresh-token`, `POST /api/v1/devices/fcm-token`
  - `GET /api/v1/admin/guards`, `POST /api/v1/admin/guards`, `PATCH /api/v1/admin/guards/{id}`, `POST /api/v1/admin/guards/{id}/reset-password`
  - `GET /api/v1/admin/devices`, `DELETE /api/v1/admin/devices/{id}` (revoke)

---

## 4. Penanganan Edge Case
- **Akun Suspended/Inactive:** Login ditolak dan token aktif langsung dinonaktifkan di middleware auth.
- **Guard Mencoba Akses Endpoint `/admin/*`:** Middleware role menolak dengan HTTP `403 Forbidden` dan mencatat percobaan ke log keamanan.

---

## 5. Acceptance Criteria
- [ ] Login dengan `username` & `password` mendukung akun tanpa email perusahaan.
- [ ] Partial unique index PostgreSQL mencegah satu user memiliki 2 perangkat `active` secara bersamaan.
- [ ] Pencabutan perangkat oleh supervisor langsung memblokir token perangkat pada request berikutnya (`DEVICE_REVOKED`).
- [ ] Endpoint admin tidak dapat diakses oleh token milik `guard`.
