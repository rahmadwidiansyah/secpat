# Implementasi Tahap 2: Fondasi Lantai & Ruangan

**Tanggal:** 12 Desember 2026
**Status:** selesai dan dideploy ke stack lokal
**Rujukan:** `docs/analysis/2026-12-12-building-map-plan-review.md`

## Yang dibangun

### Database (PostgreSQL + PostGIS)
Migration `2026_12_12_000002_enable_postgis_extension` mengaktifkan PostGIS 3.4.
Migration `2026_12_12_000003_create_building_interior_tables` membuat:

- `building_floors`: `building_id` FK, `floor_code`, `floor_number`, `name`,
  `elevation_m`, `floor_height_m`, `description`, `verification_status`
  (`draft|needs_verification|verified`), `is_active`, timestamps.
  Unique `(building_id, floor_code)` dan `(building_id, floor_number)`.
- `building_rooms`: `floor_id` FK, `room_code`, `name`, `aliases` JSONB,
  `room_type`, `function_description`, dimensi (`length_m`, `width_m`,
  `height_m`, `area_m2`), `is_restricted`, `verification_status`, `is_active`,
  timestamps. Unique `(floor_id, room_code)`.

`zones` tetap dipakai untuk operasional. `checkpoints.zone_id` tetap wajib.
Belum ada kolom geometri; PostGIS disiapkan untuk tahap denah.

### API (supervisor-only, grup `admin` + `role:supervisor`)
- `GET/POST /api/v1/admin/buildings/{building}/floors`
- `PATCH/DELETE /api/v1/admin/floors/{floor}`
- `GET/POST /api/v1/admin/floors/{floor}/rooms`
- `PATCH/DELETE /api/v1/admin/rooms/{room}`

Lantai yang masih memiliki ruangan ditolak dengan `422 RESOURCE_IN_USE`.
Semua perubahan dicatat di audit log (`building_floor.*`, `building_room.*`).

### Dashboard
- Halaman **Direktori** (`/admin/directory`) dan menu sidebar.
- Pilih gedung, lihat daftar lantai, tambah/ubah/hapus lantai.
- Tambah/ubah/hapus ruangan per lantai, status verifikasi, penanda ruangan terbatas.
- Konfirmasi sebelum menghapus.

## Verifikasi
- Server: `php artisan test` → **184 passed**.
- Dashboard: `npm run test` lulus; `vue-tsc` dan build bersih.
- Smoke browser terhadap stack yang berjalan: tambah lantai + ruangan, penghapusan
  lantai berisi ruangan ditolak dengan pesan yang benar, ruangan lalu lantai
  dihapus, tanpa error console.

## Belum termasuk
- Sinkronisasi lantai/ruangan ke mobile (Drift + payload sync).
- Geometri ruangan/denah 2D (tahap 3) dan kaitan checkpoint/insiden ke ruangan.
- Editor denah dan dinding/pintu/jendela.
