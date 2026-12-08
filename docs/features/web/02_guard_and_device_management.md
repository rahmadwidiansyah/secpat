# Web 02 — Guard & Device Management

**Platform:** Web Supervisor Dashboard (`apps/dashboard/` — Vue 3 SPA + TanStack Query)  
**Feature Modules:** `src/features/guards/`, `src/features/devices/`  
**Dokumen Acuan:** [ERD](../../database/ERD.md) | [01 — Fondasi Database](../../database/01_DATABASE_FOUNDATION_PLAN.md)

---

## 1. Ringkasan & Tujuan
Memungkinkan supervisor mengelola akun serta profil satpam dan mengontrol siklus hidup perangkat Android pribadi (*BYOD*) yang terdaftar, termasuk pencabutan akses perangkat jarak jauh (*revoke*) saat HP hilang, rusak, atau diganti.

---

## 2. Alur Pengguna
1. **Manajemen Satpam (`features/guards`)**
   - Tambah akun satpam baru (`name`, `username`, `email` opsional, `phone`, `password` awal, `employee_number`, `hired_at`).
   - Edit profil dan ubah status akun (`active`, `inactive`, `suspended`).
   - Nonaktifkan satpam keluar tanpa menghapus histori patroli/insiden lamanya.
2. **Manajemen Perangkat (`features/devices`)**
   - Melihat tabel perangkat terdaftar: pemilik (`guard`), `device_name`, `model`, `app_version`, `last_seen_at`, dan `status` (`pending`, `active`, `revoked`).
   - Menyetujui atau mencabut akses perangkat (`Revoke Device` dengan input alasan wajib).
   - Setelah dicabut, perangkat tidak dapat lagi mengakses API maupun menerima push FCM.

---

## 3. Aturan Bisnis & Validasi
- Menampilkan informasi jelas bila akun belum memiliki perangkat aktif atau perangkat sedang berstatus `revoked`.
- Aksi ubah status akun dan pencabutan perangkat wajib mencatat entri ke `audit_logs` di server.

---

## 4. Acceptance Criteria
- [ ] Supervisor dapat membuat, mengedit, dan menonaktifkan akun satpam tanpa kehilangan histori transaksi lama.
- [ ] Daftar perangkat menampilkan `last_seen_at`, versi aplikasi, dan status aktif/dicabut.
- [ ] Aksi *Revoke Device* mewajibkan alasan dan langsung memutus akses API perangkat terkait.
