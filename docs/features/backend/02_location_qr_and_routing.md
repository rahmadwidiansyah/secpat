# Backend 02 — Location Master, QR Signing & Routing

**Platform:** Backend API (`apps/server/` — Laravel 13 + PostgreSQL)  
**Domain Modules:** `app/Domain/Location/`, `app/Domain/Scheduling/` (route master)  
**Dokumen Acuan:** [01 — Fondasi Database](../../database/01_DATABASE_FOUNDATION_PLAN.md) | [ERD](../../database/ERD.md)

---

## 1. Ringkasan & Tujuan
Menyediakan pengelolaan master lokasi (gedung, zona, checkpoint, item checklist), penerbitan dan rotasi QR Code bertanda tangan digital asimetris (Ed25519/ECDSA), serta konfigurasi rute patroli **Fixed** dan **Flexible** beserta parameter frekuensi *random selfie*.

---

## 2. Aturan Bisnis & Keamanan
1. **Hirarki Lokasi:** `buildings` → `zones` (`UNIQUE(building_id, code)`) → `checkpoints` (`code` unik).
2. **Konfigurasi Foto & GPS per Checkpoint:**
   - Setiap checkpoint memiliki flag `requires_photo` (mengikuti keputusan bahwa foto lokasi bergantung pada konfigurasi masing-masing checkpoint).
   - Koordinat `latitude`/`longitude` dan `gps_radius_m` boleh `NULL` untuk titik *indoor* yang tidak memiliki sinyal GPS stabil.
3. **Signed QR & Key Rotation (`qr_signing_keys` & `checkpoint_qr_codes`):**
   - Private signing key disimpan eksklusif di secret manager / environment server (`QR_SIGNING_PRIVATE_KEY_PATH`), **tidak pernah** disimpan di tabel database maupun dikirim ke mobile.
   - Server menandatangani payload QR `{v, site_id, checkpoint_id, checkpoint_code, key_id, not_after, signature}` (v2) saat QR diterbitkan. `not_after` diisi dari `grace_until` bila QR memiliki masa berlaku, sehingga perangkat offline tetap dapat memvalidasi QR selama masa transisi.
   - Saat QR baru diterbitkan, QR aktif sebelumnya berubah menjadi `superseded` dan tetap diterima sampai `grace_until`. Admin menentukan `validity_days` (kapan rotasi dimulai) dan `grace_days` (masa tenggang) saat menerbitkan QR.
   - Daftar *public key* (`qr_signing_keys`) didistribusikan ke mobile melalui `/bootstrap` dan `/checkpoints/qr-keys` dengan masa *overlap* rotasi agar perangkat offline tidak gagal memvalidasi QR lama saat masa transisi.
4. **Konfigurasi Rute (`patrol_routes` & `patrol_route_checkpoints`):**
   - `sequence_mode`: `fixed` atau `flexible`.
   - Setiap perubahan susunan titik/aturan pada rute menaikkan `patrol_routes.version` dan menerbitkan *sync change* ke `sync_changes`.
   - `photo_required` pada `patrol_route_checkpoints` dapat mewarisi atau meng-override `checkpoints.requires_photo`.
   - `selfie_min` & `selfie_max` (`selfie_min <= selfie_max`) menentukan batas jumlah tantangan *random selfie* dalam satu sesi patroli.
5. **Non-Destructive Deactivation:** Master lokasi atau rute yang pernah digunakan transaksi tidak boleh di-*hard delete* (`ON DELETE RESTRICT`); gunakan `is_active = false`.

---

## 3. Komponen Kode, Tabel & Endpoint
- **Domain & HTTP:** `app/Domain/Location/`, `app/Http/Controllers/Api/V1/Admin/`
- **Tabel PostgreSQL:** `buildings`, `zones`, `checkpoints`, `checkpoint_qr_codes`, `qr_signing_keys`, `checkpoint_checklist_items`, `patrol_routes`, `patrol_route_checkpoints`.
- **Endpoint API:**
  - Admin CRUD: `/api/v1/admin/buildings`, `/api/v1/admin/zones`, `/api/v1/admin/checkpoints`, `/api/v1/admin/routes`
  - QR Management: `POST /api/v1/admin/checkpoints/{id}/qr-codes`, `POST /api/v1/admin/qr-codes/{id}/revoke`
  - Mobile Read: `GET /api/v1/checkpoints`, `GET /api/v1/checkpoints/qr-keys`, `GET /api/v1/routes/{id}`

---

## 4. Acceptance Criteria
- [ ] Private signing key QR tidak pernah terekspos pada respons API, log, maupun tabel database.
- [ ] Route `patrol_route_checkpoints` menolak duplikasi `checkpoint_id` maupun `sequence_order` dalam rute yang sama.
- [ ] Mengedit master rute menaikkan kolom `version` dan tetap menjaga histori sesi lama tidak berubah.
- [ ] Menghapus paksa gedung/checkpoint yang memiliki histori transaksi ditolak oleh constraint `ON DELETE RESTRICT`.
