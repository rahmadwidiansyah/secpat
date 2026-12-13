# Desain Perombakan Fungsional Dashboard Supervisor

Tanggal: 2026-12-10
Cakupan: `apps/dashboard` (Vue 3) + kontrak API Laravel yang sudah ada.
Keputusan pengguna: alur kerja lengkap, tanpa manajemen akun supervisor baru, pembatalan (bukan hapus permanen) untuk jadwal & penugasan.

## 1. Masalah yang diselesaikan

| Masalah | Bukti | Dampak |
|---|---|---|
| Tombol Tambah/Edit tidak muncul di Gedung, Zona, Shift | Live browser hanya menampilkan `Hapus`; kode `AdminCrudPage.vue` memakai prop Boolean tanpa default | Data master tidak bisa dikelola dari UI |
| Penugasan meminta UUID manual | Form `Schedule ID`, `Guard user ID`, `Route ID`; tabel menampilkan UUID | Rawan salah, tidak manusiawi |
| Zona meminta `Building ID` | Form generik | Relasi gedung tidak terlihat |
| Laporan meminta `Gedung ID`, `Rute ID`, `Satpam ID` | `ReportsPage.vue` | Filter tidak bisa dipakai tanpa hafal UUID |
| Penugasan insiden meminta `User ID satpam` | `IncidentDetailPage.vue` | Supervisor tidak tahu ID satpam |
| Jadwal hanya bisa Publish | `ScheduleAdmin.vue` | Tidak ada buat/edit/batal; assignment tidak punya konteks jadwal |
| Penugasan tidak bisa edit/batal | `AssignmentAdmin.vue` | Salah input hanya bisa ditambah terus |

## 2. Penyebab tombol hilang

`AdminCrudPage.vue` mendeklarasikan:

```ts
allowCreate?: boolean
allowUpdate?: boolean
```

Vue meng-cast prop Boolean yang tidak dikirim menjadi `false`, sehingga `allowCreate !== false` dan `allowUpdate !== false` selalu gagal. Perbaikan: `withDefaults(..., { allowCreate: true, allowUpdate: true, allowDelete: false })`, lalu tambahkan regression test yang benar-benar me-mount komponen.

## 3. Prinsip UX

1. **Relation-first**: semua relasi dipilih lewat dropdown berlabel nama/kode, bukan UUID.
2. **Satu alur kerja**: buat jadwal → atur penugasan → publish. Tabel dan aksi saling menautkan.
3. **Aksi jelas**: `Tambah`, `Edit`, `Publish`, `Batalkan`, `Hapus` selalu terlihat sesuai izin dan status.
4. **Tidak ada input ID**: ID hanya dipakai internal di payload.
5. **Error dari server ditampilkan**: pesan validasi/konflik (mis. overlap, resource in use) muncul di halaman, bukan gagal senyap.
6. **Pembatalan menjaga riwayat**: penugasan → `cancelled`; jadwal → `cancelled`. Penghapusan permanen hanya untuk master data yang belum dipakai.

## 4. Perubahan per halaman

### 4.1 `AdminCrudPage.vue` (komponen bersama)

- Perbaiki default prop Boolean.
- Field mendukung: `text`, `textarea`, `number`, `date`, `time`, `checkbox`, `select`.
- Field mendukung `options: {value,label,disabled?}[]`, `defaultValue`, `placeholder`, `help`, `min`, `max`, `step`.
- Kolom mendukung string atau objek `{ key, label?, format?(row) }` untuk menampilkan nama relasi/status.
- Payload hanya berisi key field yang dikonfigurasi (tidak mengirim `id`, relasi, timestamp).
- Tampilkan error validasi Laravel per field dan error hapus (mis. `RESOURCE_IN_USE`).
- Konfirmasi hapus tetap ada; sukses/gagal memberi pesan.

Dipakai ulang oleh **Gedung**, **Zona**, dan **Shift**.

### 4.2 Gedung (`BuildingAdmin`)

- Field: `code` (wajib), `name` (wajib), `description` (textarea), `is_active` (checkbox, default aktif).
- Tabel: kode, nama, jumlah zona (`zones_count`), status, aksi Edit/Hapus.
- Hapus gedung yang masih dipakai → server 422, UI menampilkan saran "nonaktifkan saja".

### 4.3 Zona (`ZoneAdmin`)

- Field: `building_id` (select gedung, wajib), `code`, `name`, `floor_label`, `description`, `is_active`.
- Opsi gedung dimuat dari `/admin/buildings?per_page=200`.
- Tabel menampilkan **nama gedung**, bukan UUID.
- Hapus zona yang masih punya checkpoint → pesan server, sarankan nonaktifkan.

### 4.4 Shift (`ShiftAdmin`)

- Field: `code`, `name`, `starts_at` (`time`), `ends_at` (`time`), `crosses_midnight` (checkbox), `is_active`.
- Tabel: kode, nama, jam mulai–selesai, status.
- Validasi klien: jam selesai tidak boleh sama dengan mulai.

### 4.5 Jadwal (`ScheduleAdmin`) — halaman khusus

- Muat jadwal + shift.
- Form **Tambah**:
  - `shift_id` (select shift), `duty_date` (date), `notes`.
  - `starts_at`/`ends_at` opsional (`datetime-local`); kosong = ikuti jam shift.
  - `early_start_minutes`, `late_grace_minutes`.
  - Dibuat sebagai `draft`.
- Form **Edit**:
  - Shift dan tanggal read-only (server tidak mengizinkan ubah).
  - Bisa ubah jam override, toleransi, catatan.
- Tabel: tanggal, shift, jam, jumlah penugasan, status, aksi:
  - `Edit`
  - `Publish` (hanya draft; jika belum ada penugasan server menolak dan pesannya ditampilkan)
  - `Batalkan` (PATCH status `cancelled`, konfirmasi)
  - `Atur penugasan` → `/admin/assignments?schedule_id=<id>`
- Status ditampilkan sebagai chip (`draft`, `published`, `cancelled`, `completed`).

### 4.6 Penugasan (`AssignmentAdmin`) — halaman khusus

- Muat penugasan, jadwal, satpam, rute.
- Form **Tambah**:
  - `schedule_id` (select jadwal non-cancelled; bisa terisi otomatis dari query `schedule_id`).
  - `guard_user_id` (select satpam aktif; opsi nonaktif ditandai).
  - `route_id` (select rute aktif).
  - `expected_patrol_count`.
  - Jendela waktu ditampilkan read-only dari jadwal terpilih (server menurunkan `window_start_at`/`window_end_at`).
- Form **Edit**:
  - Satpam & jadwal read-only.
  - Bisa ubah rute, jumlah patroli.
- Tabel: jadwal (tanggal + shift), satpam (nama), rute (kode — nama), jendela waktu, status, aksi `Edit`/`Batalkan`.
- Filter: jadwal dan status.
- Pesan konflik dipetakan ke bahasa Indonesia:
  - `GUARD_SCHEDULE_OVERLAP` → satpam sudah punya penugasan pada jam itu.
  - `INVALID_GUARD` → pilih satpam aktif.
  - `ROUTE_INACTIVE` → rute tidak aktif.
  - `SCHEDULE_CANCELLED` → jadwal sudah dibatalkan.

### 4.7 Laporan (`ReportsPage`)

- Ganti tiga input UUID dengan select:
  - Gedung: `/admin/buildings`
  - Rute: `/admin/routes`
  - Satpam: `/admin/guards?status=active`
- Setiap select punya opsi `Semua`.
- Filter tetap dikirim sebagai `building_id`, `route_id`, `guard_user_id`.
- Tabel laporan tetap memakai nama yang sudah disediakan API.

### 4.8 Detail insiden (`IncidentDetailPage`)

- Ganti input `User ID satpam` dengan select satpam aktif.
- Tampilkan daftar satpam yang sudah ditugaskan (nama, bukan ID) dan statusnya.
- Cegah menambahkan satpam yang sudah ada di daftar.
- Jika belum ada satpam aktif: tampilkan arahan untuk menambah satpam lebih dulu.

## 5. Kontrak API yang dipakai (tanpa endpoint baru)

| Aksi | Endpoint |
|---|---|
| Master data | `GET/POST/PATCH/DELETE /admin/{buildings,zones,shifts}` |
| Jadwal | `GET/POST /admin/schedules`, `PATCH /admin/schedules/{id}`, `POST /admin/schedules/{id}/publish` |
| Batalkan jadwal | `PATCH /admin/schedules/{id}` body `{status:"cancelled"}` |
| Penugasan | `GET/POST /admin/assignments`, `PATCH /admin/assignments/{id}`, `DELETE /admin/assignments/{id}` (server = cancelled) |
| Opsi relasi | `GET /admin/guards?status=active`, `GET /admin/routes`, `GET /admin/buildings` |
| Insiden | `POST /admin/incidents/{id}/assignments` |

Batasan server yang dihormati:
- Penugasan menurunkan jendela waktu dari jadwal; guard harus aktif; rute harus aktif; overlap ditolak 422.
- Edit penugasan hanya `route_id`, `expected_patrol_count`, `status`.
- Edit jadwal hanya jam/toleransi/catatan/status.
- Hapus master data yang masih direferensikan ditolak 422.

## 6. Perubahan teknis

- `src/api/admin.ts`: tambah helper `createSchedule`, `updateSchedule`, `cancelSchedule`, `createAssignment`, `updateAssignment`, `cancelAssignment`.
- `src/api/errors.ts` (baru): ekstrak pesan error Laravel + pemetaan kode konflik.
- `src/components/admin/AdminCrudPage.vue`: perbaikan + fitur field/kolom.
- Halaman: `BuildingAdmin.vue`, `ZoneAdmin.vue`, `ShiftAdmin.vue`, `ScheduleAdmin.vue`, `AssignmentAdmin.vue`, `ReportsPage.vue`, `IncidentDetailPage.vue`.
- `src/styles.css`: kelas pendukung `form-grid`, `inline-form`, `row-actions`, varian chip status, tanpa dependency baru.

## 7. Rencana pengujian

### Unit/contract test dashboard
- Regression mount `AdminCrudPage`: tanpa prop `allowCreate`/`allowUpdate`, tombol **Tambah** dan **Edit** muncul; `allowCreate=false` menyembunyikannya.
- `AdminCrudPage` mengirim payload hanya dari field (tidak membawa `id`).
- Kontrak halaman:
  - Zona memakai select gedung, bukan `Building ID`.
  - Jadwal punya Tambah/Edit/Batalkan/Publish dan link penugasan.
  - Penugasan memakai tiga select relasi, menampilkan nama, punya Edit/Batalkan.
  - Laporan memakai select gedung/rute/satpam.
  - Detail insiden memakai select satpam, bukan `User ID satpam`.
- API helper baru memanggil endpoint yang benar.
- Semua test lama tetap lulus.

### Verifikasi browser (Playwright, 1440px & 390px)
1. Login supervisor.
2. Gedung: Tambah → Edit → Hapus data uji.
3. Zona: Tambah dengan gedung dari dropdown → Edit → Hapus.
4. Shift: Tambah → Edit → Hapus.
5. Jadwal: Tambah draft → Edit → Atur penugasan → buat penugasan lewat dropdown → Publish → Batalkan.
6. Laporan: filter memakai dropdown dan hasil berubah.
7. Insiden: penugasan satpam lewat dropdown.
8. Tidak ada overflow horizontal; tidak ada tombol utama yang hilang.
9. Data uji dibersihkan/dibatalkan setelah verifikasi.

### Build & deploy
- `npm test -- --run`, `npm run build`.
- Rebuild image dashboard, cek health, login lewat tunnel `https://secpat.widify.cyou`.

## 8. Di luar cakupan

- Manajemen akun supervisor (API/halaman baru) — ditunda sesuai keputusan.
- Perubahan backend selain yang sudah ada.
- Redesign visual menyeluruh; fokus fungsionalitas dan konsistensi komponen.
- Antrean/otomasi penjadwalan berulang.

## 9. Risiko

| Risiko | Mitigasi |
|---|---|
| Data master lama punya relasi nonaktif | Opsi nonaktif tetap ditampilkan dan ditandai; select tidak memaksa ganti |
| Perubahan status jadwal lewat PATCH | Hanya `draft/published/cancelled` yang diekspos; `completed` tidak bisa dipilih manual |
| Uji browser membuat data nyata | Gunakan prefix `UJI-`, lalu hapus/batalkan; tidak menyentuh data demo |
| Komponen generik dipakai halaman lain | Perubahan prop default dan payload diuji regresi; halaman lain hanya menerima field/kolom |

## 10. Hasil verifikasi (2026-12-10)

- Unit test dashboard: `npm test -- --run` → 27 file, 82 test lulus.
- Type check & build: `npm run build` (`vue-tsc --noEmit && vite build`) sukses.
- Acceptance browser (`apps/dashboard/tests/e2e/functional-redesign.mjs`, dashboard container `http://127.0.0.1:5175`): 8 langkah lulus, 0 gagal.
  1. Login supervisor.
  2. Gedung: Tambah → Edit (nama berubah di tabel).
  3. Zona: Tambah dengan dropdown gedung → tabel menampilkan nama gedung, bukan UUID → Hapus.
  4. Shift: Tambah 23:00–23:30 → Edit selesai menjadi 23:45 (bug normalisasi `time` dari API ditemukan lewat uji ini dan diperbaiki).
  5. Jadwal: Tambah draft → Atur penugasan (prefill dari query) → simpan penugasan dengan dropdown satpam/rute → tabel menampilkan nama satpam → Publish → Batalkan.
  6. Laporan: dropdown Gedung/Rute/Satpam terisi dan filter diterapkan tanpa error.
  7. Insiden: seksi Penugasan memakai dropdown satpam aktif dengan opsi `Pilih satpam`.
  8. Tidak ada overflow horizontal di 1440×900 maupun 390×844 pada `/overview`, `/admin/buildings`, `/admin/assignments`, `/admin/schedules`, `/admin/reports`.
- Tunnel publik: login Playwright ke `https://secpat.widify.cyou` berhasil sampai `/overview`.
- Screenshot: `/tmp/opencode/secpat-functional-redesign/*.png`.
- Pembersihan: semua baris `UJI-` (gedung, zona, shift, jadwal, penugasan) dihapus; query hitung mengembalikan 0. Data demo tidak tersentuh.
- Catatan regresi: regression Boolean prop `AdminCrudPage` diuji lewat render SSR karena Vitest berjalan di Node tanpa DOM library dan menambah dependensi dilarang; interaksi klik diverifikasi oleh acceptance Playwright.
