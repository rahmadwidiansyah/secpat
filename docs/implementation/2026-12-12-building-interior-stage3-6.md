# Implementasi Tahap 3, 4, dan 6: Denah, Kaitan Lokasi, Sinkronisasi Mobile

**Tanggal:** 12 Desember 2026
**Status:** kode selesai dan diuji; server + dashboard dideploy. APK dibangun, belum dipasang karena tidak ada perangkat terhubung.
**Rujukan:** `docs/analysis/2026-12-12-building-map-plan-review.md`

## Tahap 3 - Geometri ruangan dan denah 2D

- `building_rooms` mendapat `boundary` (JSONB array titik), `center_x`, `center_y`.
- Validasi: boundary minimal 3 titik, maksimal 200, setiap titik wajib `x`/`y` numerik.
- Endpoint `GET /admin/floors/{floor}` untuk membuka denah langsung dari URL.
- Dashboard:
  - Halaman `/admin/directory/:floorId` (tombol **Denah** di direktori).
  - Viewer SVG 2D dengan grid berskala meter, label kode ruangan, dan highlight ruangan terpilih.
  - Pilih ruangan di panel kanan, lalu seret persegi di denah untuk menyimpan batas ruangan.
  - Tombol hapus denah, daftar status "Ada denah"/"Belum", serta ringkasan titik pusat dan luas.
- Geometri disimpan sebagai JSONB. PostGIS sudah aktif tetapi kolom geometri native belum dipakai;
  validasi topologi dilakukan di aplikasi.

## Tahap 4 - Kaitan checkpoint dan insiden ke ruangan

- `checkpoints.room_id` dan `incidents.room_id` (nullable, FK ke `building_rooms`, restrict on delete).
- `patrol_session_checkpoints` mendapat snapshot `floor_name_snapshot` dan `room_name_snapshot`.
- Saat sesi patroli dibuat, snapshot lantai/ruangan diambil dari checkpoint.
- API checkpoint menerima `room_id`; detail mengembalikan `room.floor`.
- API insiden menerima `room_id`; detail mengembalikan `room`.
- Dashboard: form checkpoint punya pemilih ruangan; halaman detail insiden menampilkan ruangan.
- Ruangan yang dipakai checkpoint/insiden tidak bisa dihapus (`422 RESOURCE_IN_USE`).

## Tahap 6 - Sinkronisasi ke mobile

- Bootstrap server mengirim `floors` dan `rooms`; checkpoint membawa `room_id`.
- Mobile Drift naik ke skema **v6**: tabel `building_floors`, `building_rooms`,
  kolom `checkpoints.room_id`, dan `incidents.room_id`; migrasi v5 -> v6.
- `BuildingDirectoryDao` menyediakan baca/tulis lantai dan ruangan.
- `SyncPullProcessor` menerapkan `floor`/`building_floor` dan `room`/`building_room`,
  termasuk delete, serta memetakan `room_id` pada checkpoint.
- Incident entity/params/local datasource/outbox payload/remote datasource membawa `room_id`.
- Form laporan insiden menampilkan pemilih **Lantai** lalu **Ruangan** (opsional) setelah gedung.

## Verifikasi

| Suite | Hasil |
| --- | --- |
| Server (`php artisan test`) | 189 lulus, 953 assertion |
| Dashboard (`npm run test`) | 125 lulus |
| Dashboard build (`vue-tsc` + Vite) | bersih |
| Mobile (`flutter analyze`) | tidak ada isu |
| Mobile (`flutter test`) | 421 lulus |
| APK debug | berhasil dibangun |

Smoke browser sebelumnya untuk denah (tahap 3) berhasil menyimpan batas ruangan dan menampilkan polygon.
Deploy server + dashboard terbaru: container sehat, `api /up` 200, dashboard 200.
APK belum dipasang karena `adb devices` tidak menemukan perangkat.

## Belum termasuk

- Dinding, pintu, jendela, dan viewer 3D.
- Graph konektivitas ruangan dan AI spasial.
- Editor geometri polygon bebas (saat ini persegi hasil seret).
- Sinkronisasi geometri denah ke mobile (hanya direktori nama/kode yang disinkronkan).
