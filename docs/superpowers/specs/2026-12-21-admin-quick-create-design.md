# Optimasi Input Master Data: Kode Otomatis, Checkpoint dari Ruangan, Batch Create, dan Info QR

Tanggal: 2026-12-21

## Intent

Alur input master data di dashboard terlalu banyak ketik manual: kode gedung, lantai,
zona, ruangan, checkpoint, rute, dan shift semuanya diisi sendiri. Untuk checkpoint,
admin harus memilih zona lalu ruangan lalu mengetik nama dan kode lagi. Data saat ini
menunjukkan 61 ruangan tetapi baru 8 checkpoint, sehingga 53 ruangan belum punya
checkpoint dan pembuatan satu per satu terasa lambat.

Yang diinginkan:

- Kode terisi otomatis untuk gedung, lantai, zona, ruangan, checkpoint, rute, dan shift.
- Checkpoint dibuat mulai dari memilih ruangan: nama ikut nama ruangan, kode otomatis,
  zona menyesuaikan gedung/lantai ruangan.
- Pembuatan checkpoint massal: ceklis beberapa ruangan, sekali simpan jadi banyak
  checkpoint.
- Halaman QR: ceklis checkpoint untuk terbit batch (sudah ada), tiap baris menampilkan
  versi QR aktif dan tanggal kedaluwarsanya.
- Opsi "wajib foto" dan "izinkan selfie" default aktif saat membuat checkpoint.
- Analisis bagian lain yang masih repetitif dan cocok dijadikan quick action.

## Goals

- Semua form create master data mengisi kode secara otomatis tanpa mengetik manual;
  kode tetap bisa diubah manual dan ada tombol untuk membuat ulang.
- Checkpoint create default "Dari ruangan": pilih ruangan → nama, zona, kode terisi.
  Tetap ada mode "Checkpoint area" tanpa ruangan untuk checkpoint yang mencakup area
  lebih luas (contoh lama: "Kantin & Parkir Barat").
- Modal "Tambah checkpoint massal" dari daftar ruangan dengan ceklis, filter gedung,
  pencarian, dan ringkasan berhasil/gagal per ruangan.
- Daftar ceklis QR menampilkan `vN · exp <tanggal>` (atau "Belum ada QR") per checkpoint
  dan tombol cepat "Pilih yang belum punya QR".
- Form create checkpoint mengirim `requires_photo=true` dan `selfie_eligible=true`
  secara default.
- Dokumen analisis quick action berisi kandidat, manfaat, dan urutan prioritas.

## Non-goals

- Endpoint batch baru atau migrasi database. Batch memakai endpoint yang sudah ada per
  item, seperti batch QR dan `bulkCreateAssignments`.
- Membuat zona otomatis saat zona tidak ditemukan. Jika zona tidak cocok, admin memilih
  zona manual (atau membuat zona dulu).
- Perubahan aplikasi mobile atau format payload QR.
- Bulk edit/hapus checkpoint, bulk publish jadwal, atau implementasi quick action lain
  di luar yang diminta (cukup dianalisis di dokumen terpisah).
- Mengubah perilaku `roomsForZone` yang sudah dipakai untuk membatasi pilihan ruangan
  berdasarkan zona terpilih.

## Constraints

- Kode checkpoint unik global; kode ruangan unik per lantai; kode zona unik per gedung;
  kode gedung, shift, dan rute unik global. Validasi server tetap sumber kebenaran.
- Data ruangan dari `GET /admin/rooms?per_page=500` sudah menyertakan `floor.building`.
- Zona punya `building_id` + `floor_label`; ruangan punya `floor.name` +
  `floor.building`. Pencocokan zona memakai gedung + nama lantai; jika gedung hanya
  punya satu zona, zona itu yang dipakai.
- Halaman QR sudah memuat `/admin/qr-codes/active` (dari fitur QR batch sebelumnya).
- Tidak ada perubahan backend; semua fitur baru ada di dashboard.

## Approaches

### Kode otomatis

- **A. Turunan dari nama + sufiks unik (dipilih).** Pola mengikuti kode yang sudah ada
  (`Z-GPO-L1`, `CP-GPO-LOBBY`, `SH-PAGI`). Kode tetap bisa diedit manual dan dibuat ulang.
  Kelebihan: kode bermakna, mudah dibaca saat cetak/audit. Kekurangan: perlu aturan
  normalisasi dan pemotongan panjang.
- **B. Nomor urut (`BLD-001`, `CP-001`).** Sederhana, tapi tidak informatif dan berbeda
  dari konvensi data yang ada.
- **C. Generate di server saat `code` kosong.** Mengubah validasi dan kontrak API untuk
  semua entitas; tidak perlu karena klien sudah punya daftar kode yang ada.

### Batch create checkpoint

- **A. Loop di klien ke `POST /admin/checkpoints` (dipilih).** Konsisten dengan batch QR
  dan `bulkCreateAssignments`; tidak ada endpoint/migrasi baru; kegagalan satu item tidak
  membatalkan item lain; validasi dan audit server tetap sama. Kekurangan: banyak request
  berurutan (53 ruangan ≈ beberapa detik), ditampilkan progres.
- **B. Endpoint bulk baru.** Lebih cepat dan bisa transaksi, tapi menambah permukaan API
  dan penanganan audit parsial yang belum ada polanya.

### Info versi & kedaluwarsa QR

- **A. Gabungkan dari `/admin/qr-codes/active` yang sudah ada (dipilih).** Tidak ada
  perubahan backend; data sudah memuat `version`, `expires_at`, `grace_until`.
- **B. Tambah field ke daftar checkpoint.** Perlu ubah controller dan tes backend tanpa
  manfaat tambahan.

## Design

### 1. Library kode otomatis (`apps/dashboard/src/lib/codegen.ts`)

Fungsi murni, tanpa Vue:

- `slugifyCode(value, max)` — huruf besar ASCII, buang diakritik, ganti run karakter
  non-alfanumerik menjadi `-`, potong di `max` tanpa `-` di ujung, fallback `BARU`.
- `uniqueCode(base, existing, max)` — kembalikan `base`; jika sudah dipakai, coba
  `base-2`, `base-3`, ... dengan tetap mematuhi `max`.
- `buildingSlug(code)` — buang prefiks `TVRI-` atau `BLD-` untuk dipakai di kode zona dan
  checkpoint (agar `TVRI-GPO` + `Lantai 1` → `Z-GPO-L1` seperti data lama).
- `floorSlug(label)` — `Lantai 1` → `L1`; label lain memakai `slugifyCode`.
- Generator:
  - `buildingCode(name, existing)` → `BLD-<SLUG>` (maks 30)
  - `floorCode(floorNumber, existing)` → `L<N>` (maks 30)
  - `zoneCode(buildingCode, floorLabelOrName, existing)` → `Z-<BUILDING>-<LANTAI>` (maks 30)
  - `roomCode(name, existing)` → `<SLUG>` (maks 40)
  - `checkpointCode({ buildingCode, roomCode?, name }, existing)` →
    `CP-<BUILDING>-<ROOM_CODE>` untuk mode ruangan, atau `CP-<BUILDING>-<SLUG(NAMA)>`
    untuk mode area (maks 40)
  - `shiftCode(name, existing)` → `SH-<SLUG(NAMA tanpa awalan "Shift")>` (maks 30)
  - `routeCode(name, existing)` → `R-<SLUG(NAMA tanpa awalan "Rute")>` (maks 40)

`existing` adalah daftar kode yang sudah dimuat halaman. Jika kode bentrok karena balapan
dengan admin lain, server mengembalikan 422 dan pesan error ditampilkan seperti sekarang.

### 2. Perilaku auto-fill di form

- Form create: kode diperbarui otomatis saat field sumber berubah selama admin belum
  mengetik di field kode (`touched` flag). Begitu admin mengedit kode manual, auto-fill
  berhenti sampai menekan tombol "Buat ulang".
- Tombol "Buat ulang" (ikon `RefreshCw`, `type="button"`) di samping input kode membuat
  ulang kode dari field saat ini.
- Form edit: kode tidak berubah otomatis (identifier stabil); tombol "Buat ulang" tetap
  tersedia jika admin memang ingin mengganti.
- Jika kode kosong saat submit, generate dari field saat itu.
- Halaman yang menerapkan:
  - `BuildingAdmin.vue`: dari `name`.
  - `ZoneAdmin.vue`: dari `building_id`, `floor_label`/`name`.
  - `BuildingDirectoryAdmin.vue`: `floor_code` dari `floor_number`; `room_code` dari nama
    ruangan per lantai.
  - `CheckpointAdmin.vue`: dari ruangan (atau nama + gedung zona pada mode area).
  - `ShiftAdmin.vue`: dari `name`.
  - `RouteAdmin.vue`: dari `name`.

### 3. Form checkpoint dari ruangan (`CheckpointAdmin.vue`)

- Saat create, tampilkan pilihan mode: "Dari ruangan" (default) dan "Checkpoint area".
- Mode "Dari ruangan":
  - Input cari ruangan + `<select>` ruangan dengan `<optgroup>` per gedung dan label
    `Lantai · KODE · Nama`. Daftar ruangan memakai `roomOptions` =
    `roomsForZone(rooms, selectedZone, form.room_id)`; saat zona masih kosong semua
    ruangan tampil.
  - Saat ruangan dipilih: `room_id`, `name = room.name`, `zone_id = zoneForRoom(...)`,
    dan `code = checkpointCode(...)` (selama kode belum disentuh manual).
  - Zona tetap berupa select yang sudah terisi otomatis dan boleh diubah manual. Jika
    admin mengubah zona, `onZoneChange` yang sudah ada tetap berlaku: ruangan yang tidak
    lagi masuk cakupan zona baru dikosongkan dan daftar ruangan menyempit mengikuti
    `roomsForZone`. Ini menjaga `room_id` dan `zone_id` tidak saling bertentangan.
  - Jika tidak ada zona yang cocok, tampilkan petunjuk "Zona belum cocok otomatis; pilih
    manual." dan zona wajib dipilih.
  - Nama dan kode tetap bisa diedit.
- Mode "Checkpoint area": `room_id = null`, ruangan disembunyikan, nama bebas diisi,
  zona dipilih manual, kode otomatis dari gedung zona + nama.
- Default create: `requires_photo = true`, `selfie_eligible = true`,
  `gps_required = false`, `gps_radius_m = 50`, `is_active = true`.
- Edit: data lama dimuat apa adanya. Jika ruangan diganti, `name` dan `zone_id` ikut
  berubah; `code` tidak diubah otomatis.
- Helper `zoneForRoom(room, zones)` di `lib/roomScope.ts`:
  1. Ambil zona dengan `building_id` sama dengan `room.floor.building.id`.
  2. Cocokkan `floor_label` (trim, case-insensitive) dengan `room.floor.name`.
  3. Jika tidak ada dan gedung hanya punya satu zona, pakai zona itu.
  4. Selain itu `null`.
- Helper `checkpointDraft(room, zones, existingCodes)` di
  `lib/checkpointDraft.ts` mengembalikan `{ zone_id, code, name }` untuk dipakai form
  tunggal dan batch.

### 4. Batch create checkpoint (`CheckpointAdmin.vue`)

- Tombol "Tambah massal" di topbar membuka modal.
- Sumber data: `rooms` (dengan `floor.building`), `zones`, dan `checkpoints` yang sudah
  dimuat halaman.
- Daftar ruangan dikelompokkan per gedung → lantai, urut kode gedung, nomor lantai, kode
  ruangan.
- Default hanya menampilkan ruangan yang belum punya checkpoint **aktif**. Toggle
  "Tampilkan ruangan yang sudah punya checkpoint" menampilkan semuanya; ruangan yang
  sudah punya checkpoint aktif diberi badge `Sudah ada: <kode>` dan tetap bisa dipilih
  (misalnya untuk titik kedua di ruangan yang sama; kode otomatis diberi sufiks).
  Ruangan yang hanya punya checkpoint nonaktif tetap tampil di daftar default dengan
  badge `Checkpoint nonaktif: <kode>` dan bisa dipilih untuk dibuatkan pengganti.
- Kontrol: filter gedung, cari ruangan, "Pilih semua" (untuk ruangan yang sedang tampil),
  opsi batch `Wajib foto` (default on) dan `Izinkan selfie` (default on).
- Saat submit, untuk tiap ruangan terpilih berurutan:
  - Hitung draf via `checkpointDraft`, dengan `existingCodes` = kode checkpoint yang ada +
    kode yang sudah dibuat di batch ini (agar unik).
  - Jika zona tidak ditemukan, catat gagal `"Zona untuk lantai ini belum ada."` tanpa
    memanggil API.
  - `POST /admin/checkpoints` dengan payload
    `{ zone_id, room_id, code, name, requires_photo, selfie_eligible, gps_required: false,
    gps_radius_m: 50, is_active: true, checklist_items: [] }`.
  - Tangkap error per item; jangan hentikan item lain. Tampilkan progres
    `Memproses x/N…`.
- Setelah selesai: muat ulang daftar checkpoint, tampilkan ringkasan
  `Berhasil N checkpoint.` dan daftar gagal `KODE (pesan)`. Ruangan yang berhasil
  dihilangkan dari pilihan; yang gagal tetap terceklis untuk dicoba lagi.

### 5. Info QR aktif di daftar ceklis (`QrCodeAdmin.vue` + `lib/qr.ts`)

- `activeByCheckpoint` = map `checkpoint_id` → baris dari `/admin/qr-codes/active`.
- Tiap baris ceklis checkpoint menampilkan:
  - Checkpoint nonaktif: badge `Nonaktif`, ceklis dinonaktifkan (endpoint terbit menolak
    checkpoint nonaktif dengan 422).
  - Ada QR aktif: `vN · exp <tanggal>` (format `id-ID` lewat `formatDateTimeField`);
    jika `expires_at` null: `vN · tanpa kedaluwarsa`; jika sudah lewat: `vN · kedaluwarsa
    <tanggal>` dengan gaya peringatan; jika sisa ≤ 7 hari: gaya peringatan.
  - Tidak ada: `Belum ada QR` (redup).
- Helper `qrStatusLabel(active, now)` di `lib/qr.ts` (fungsi murni, dites unit).
- Tombol cepat di header ceklis: "Pilih semua" (hanya checkpoint aktif), "Pilih yang
  belum punya QR" (hanya checkpoint aktif tanpa QR aktif), "Kosongkan". Setelah
  terbit/cabut, daftar aktif sudah dimuat ulang.

### 6. Analisis quick action

Dokumen terpisah: `docs/superpowers/specs/2026-12-21-admin-quick-actions-analysis.md`,
berisi kandidat (antara lain duplikat jadwal, tambah semua checkpoint ke rute, tambah
banyak ruangan sekaligus, buat zona dari lantai), manfaat, perkiraan usaha, dan urutan
prioritas. Tidak diimplementasikan dalam pekerjaan ini.

### Tes dan verifikasi

- Unit test `codegen.spec.ts`: slug, sufiks unik, batas panjang, semua generator, prefiks
  gedung, awalan "Shift"/"Rute", lantai "Lantai 2" → `L2`.
- Unit test `checkpoint-draft.spec.ts` / `room-scope.spec.ts`: `zoneForRoom` (cocok
  lantai, satu zona, tidak cocok), draf dari ruangan, default foto/selfie, urutan dan
  keunikan kode batch.
- Unit test `qr-batch.spec.ts`: `qrStatusLabel` untuk belum ada, aktif, tanpa
  kedaluwarsa, akan kedaluwarsa ≤ 7 hari, dan sudah lewat.
- Tes kontrak halaman (pola tes yang ada): token UI baru di `CheckpointAdmin.vue`,
  `BuildingAdmin.vue`, `ZoneAdmin.vue`, `ShiftAdmin.vue`, `BuildingDirectoryAdmin.vue`,
  `QrCodeAdmin.vue`.
- Verifikasi browser (Playwright, API dimock): buat gedung → kode terisi; buat checkpoint
  dari ruangan → nama/zona/kode terisi dan foto/selfie tercentang; batch create 2 ruangan
  dengan 1 gagal → ringkasan benar; halaman QR menampilkan versi/exp dan tombol pilih
  belum punya QR.
- `npm test` dan `npm run build` di `apps/dashboard`.
- Regresi backend: `php artisan test --filter='CheckpointManagementTest|QrCodeTest'`
  (tidak ada perubahan backend, hanya memastikan kontrak tetap hijau).

## Risks

- Auto-fill kode bisa bentrok saat dua admin membuat bersamaan; server menolak dengan 422
  dan admin bisa menekan "Buat ulang".
- Kode yang diubah manual bisa menghilangkan makna; tetap diizinkan karena kebutuhan
  integrasi/legacy.
- Batch 50+ ruangan berjalan berurutan; progres ditampilkan agar tidak terkesan macet.
- Pencocokan zona bergantung pada `floor_label` yang sama dengan nama lantai; fallback
  satu zona menutup sebagian besar gedung saat ini, sisanya admin memilih manual.
