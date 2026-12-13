# Fasad realistis gedung peta TVRI

Tanggal: 2026-12-13
Status: selesai (verifikasi perangkat tertunda)
Desain: `docs/superpowers/specs/2026-12-13-building-facade-realistic-design.md`
Rencana: `docs/superpowers/plans/2026-12-13-building-facade-realistic.md`

## 1. Hasil

Peta kompleks TVRI di mobile dan dashboard kini memakai satu geometri
majemuk: setiap gedung dapat punya `parts` (massa sayap) yang digambar
menyambung dengan massa utama. Lobi Studio dan anex GPO tidak lagi menjadi
bangunan terpisah di daftar peta.

- Jumlah gedung peta kembali **14**; `STUDIO_LOBBY` dan `GPO_LOBBY` dihapus
  dari aset mobile dan `siteLayout.ts` dashboard.
- Studio: sayap lobi `x -15, y 82, w 36, d 18, h 20` menyatu ke badan utama.
  Usulan awal `58×52` diperkecil setelah tinjauan visual karena lobi menutupi
  separuh fasad. Detail lama yang membuat lobi tampak seperti blok tempelan
  (badan 2 lantai dan gable tinggi) dihapus. Yang tersisa: kolom, kanopi
  drop-off, rusuk biru, pedimen TVRI rendah, dan badge.
- GPO: massa utama `x -126, y 160, w 28, d 94, h 32` dengan anex 2 lantai
  `x -106.5, y 166, w 11, d 20, h 20` di sisi timur, menghadap jalan akses.
  Fasadnya mengikuti foto: kolom putih dengan ornamen biru, pintu kaca masuk
  yang menjorok, papan **TVRI / JAWA TENGAH**, jendela lantai dua, dan kanopi
  drop-off. Badan utama tetap punya pita jendela, fin biru, dan papan TVRI di
  atap.
  - Koreksi posisi (umpan balik pengguna "GPO salah"): OSM way `580755055`
    memberi bbox `x -147..-94, y 105..191` (termasuk anex timur), sedangkan
    atap gelap pada citra Esri terukur sekitar `x -142..-111, y 113..204`.
    Geometri lama `x -120, y 173, w 43, d 116` terlalu panjang ke selatan dan
    menutupi bangunan beratap oranye. Geometri baru dipilih agar badan utama
    duduk di atap gelap dan anex hanya menonjol di sisi timur.
  - OSM di area ini tampak bergeser terhadap citra Esri (way Studio OSM
    sekitar 39 unit di barat posisi aset/citra), jadi pengukuran akhir
    memakai citra satelit sebagai acuan dan OSM sebagai pembanding bentuk.
- GOR badminton: massa `hall` dengan atap limas rendah, clerestory, dan empat
  rusuk biru bergaya Studio, plus papan GOR.
- Gedung lain memakai preset: `office` (pita jendela tiap lantai, garis
  lantai, pilaster biru, kanopi), `hall` (jendela clerestory + atap limas),
  `guard`/`mushola` (kubus kecil, pintu, kanopi), `parking`/`court` (slab
  rendah, label P).
- Detail fasad digambar penuh mulai zoom 0,55 di mobile supaya tetap terlihat
  pada auto-fit HP (sekitar 0,65). Teks papan dan mullion halus muncul mulai
  zoom 0,8. Dashboard tidak memakai gerbang LOD.

## 2. Perubahan kode

- `apps/mobile/lib/features/map/domain/site_layout.dart`: `SitePart` dan
  `SiteBuilding.parts`.
- `apps/mobile/assets/map/tvri_jateng_site.json`: 14 gedung, `parts` Studio
  dan GPO.
- `apps/mobile/lib/features/map/presentation/site_facades.dart`: renderer
  fasad (massa, pita jendela, fin, kanopi, papan, atap limas, portico GPO).
- `apps/mobile/lib/features/map/presentation/site_map_painter.dart`: memakai
  `paintSiteBuilding`; hit-test dan label tetap satu per gedung.
- `apps/mobile/lib/features/map/domain/map_projection.dart`: sudut kamera 3D
  awal diubah dari `-0.32` ke `0.32` agar fasad timur (portico GPO dan sisi
  GOR) terlihat saat peta dibuka.
- `apps/dashboard/src/features/map/siteLayout.ts`: tipe `SitePart`, 14
  gedung, `parts` Studio/GPO.
- `apps/dashboard/src/features/map/useSiteMapCanvas.ts`: `drawFacadeBuilding`,
  `drawFacadeMass`, `drawStudioWing`, `drawGpoWing`, papan TVRI/GOR, atap
  limas, dan pemilihan massa untuk lobi Studio.
- `apps/dashboard/src/features/map/mapProjection.ts`: yaw kamera 3D awal
  `0.32`, sama dengan mobile.

Tidak ada dependensi baru, migrasi DB, atau perubahan payload sync.
`TvriSiteSeeder` diperbarui untuk koreksi GPO: footprint GPO `[28, 94]`, dan
GPS checkpoint `CP-GPO-LOBBY` / `CP-STD-LOBBY` mengikuti anchor peta baru
(`-7.0395213, 110.4870336` dan `-7.0392021, 110.4873878`). Data demo sudah
di-seed ulang setelah backup `pg_dump` (`/tmp/opencode/secpat-backup-gpo.sql`).

## 3. Verifikasi

- Mobile: `flutter analyze` bersih; `flutter test` **431 lulus**.
- Dashboard: `npm run test` **126 lulus** (34 file); `npm run build` lulus.
- Server: `php artisan test --filter=TvriSiteSeederTest` lulus (1 tes, 12 asersi)
  setelah footprint GPO diubah menjadi `[28, 94]`.
- Data demo di-seed ulang ke database lokal setelah backup `pg_dump`;
  `CP-GPO-LOBBY` kini `-7.0395213, 110.4870336` dan `CP-STD-LOBBY`
  `-7.0392021, 110.4873878`.
- Render test fasad mobile menulis tiga PNG dan memeriksa jumlah piksel biru
  serta putih pada auto-fit, GPO, dan GOR:
  - `/tmp/opencode/mobile-map-facades.png`
  - `/tmp/opencode/mobile-gpo-facade.png`
  - `/tmp/opencode/mobile-gor-facade.png`
- Dashboard produksi sudah di-deploy ulang dan diverifikasi lewat Playwright
  pada `https://secpat.widify.cyou/map`: 14 gedung, 0 error konsol.
  Tangkapan layar: `/tmp/opencode/shots/live-gpo-fix.png` (default) dan
  `live-gpo-fix-zoom.png` (zoom ke GPO). Sebelum deploy, image lama ditandai
  `security-patrol-dashboard:pre-gpo-fix` untuk rollback. Container dashboard
  dipublikasikan di port host 5175 sesuai tunnel produksi.
- APK debug arm64 dibangun ulang di
  `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk`
  dengan `SECPAT_API_BASE_URL=https://secpat.widify.cyou`.

## 4. Koreksi GOR Badminton dan jaringan jalan (revisi)

Umpan balik: "bagian jalan di lingkungan kantor juga belum sesuai gedung Gor
badminton juga belum sesuai bentuknya".

**Bukti**
- Citra Esri z19 di-overlay grid satuan rencana lewat affine aset.
  Segmentasi warna (saturasi rendah, kecerahan menengah) menunjukkan kompleks
  GOR di sekitar `x 57..130, y -158..-49`, pusat ± `(94, -104)`; geometri lama
  `(112, -125, 64×72)` hanya menutup sisi tenggara kompleks.
- Way GOR OSM `580755063` bbox `x 30..95, y -123..-55`. OSM setempat bergeser
  terhadap citra (way Studio OSM ±25 unit di barat posisi aset), jadi OSM
  dipakai sebagai pembanding relatif, bukan posisi akhir.
- Jalan: empat polyline lama membentuk loop keluar kompleks sampai
  `y ±305` / `x -156..172`. Jalur layanan OSM di dalam kompleks
  (`802524998`, `802524999`, `1046833732`, `1413214339`) hanya mencakup
  `x -164..106, y -44..198` sebelum digeser, sehingga loop lama terlalu besar.

**Perubahan**
- GOR: massa utama `x 96, y -110, w 62, d 56, h 30` + sayap utara
  `x 92, y -70, w 40, d 24, h 10`. Anchor `CP-GOR-INDOOR (96, -110)`.
- Jalan: 7 polyline internal baru. Lima di antaranya jalur layanan OSM yang
  digeser `+25, -8` ke kerangka aset; ditambah jalan masuk utara dari pos
  satpam dan dua cabang ke sisi selatan (museum/GOR dan gudang).
- Sinkron: aset mobile, `siteLayout.ts` (termasuk anchor GPO/Studio yang masih
  memakai nilai lama disamakan dengan aset), tes layout mobile/dashboard,
  `geo_transform_test.dart`, kamera render test fasad GOR, dan
  `TvriSiteSeeder` (footprint `[62, 56]`, GPS `CP-GOR-INDOOR`
  `-7.038482, 110.487823`). Data demo di-seed ulang setelah backup
  `/tmp/opencode/secpat-backup-gor.sql`.

**Verifikasi**
- Mobile: `flutter analyze` bersih; `flutter test` **431 lulus**.
- Dashboard: `vue-tsc` bersih; `npm run test` **126 lulus** (34 file);
  `npm run build` lulus.
- Server: `php artisan test --filter=TvriSiteSeederTest` lulus (1 tes, 12 asersi).
- Dashboard di-deploy ulang (rollback tag
  `security-patrol-dashboard:pre-gor-roads-fix`, host port 5175) dan
  diverifikasi live dengan Playwright: 0 error konsol
  (`/tmp/opencode/shots/live-gor-roads.png`, `live-gor-roads-zoom.png`).
- APK arm64 dibangun ulang:
  `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk`.

**Batas yang diketahui**
- Tepi atap GOR sulit dipisahkan dari lapangan parkir karena keduanya berupa
  aspal/atap abu-abu pada citra. Geometri diambil dari pusat massa kompleks
  dan bentuk majemuk, bukan hasil vektor per-atap.
- Jalan OSM hanya tersedia di bagian utara-tengah kompleks; cabang selatan
  adalah perpanjangan yang masuk akal, bukan hasil survei OSM.
- Verifikasi di HP tetap tertunda (`adb devices` tidak menemukan perangkat).

## 5. Yang belum dikerjakan / risiko

1. **Verifikasi di HP belum dilakukan**: `adb devices` tidak menemukan
   perangkat `RR8R9041F7T` selama sesi ini. APK sudah dibangun; setelah
   perangkat tersambung, pasang dan periksa peta skema, satelit, rotasi, dan
   fasad GPO/GOR.
2. **Teks papan** baru terbaca saat zoom dekat (di bawah 0,8 hanya bentuk
   papan). Di dashboard teks papan GPO mengikuti zoom kanvas.
3. **Portico GPO** menghadap timur mengikuti jalan akses. Jika kamera diputar
   ke sisi barat, portico tidak terlihat; ini disengaja agar sesuai foto,
   bukan bug. Sayapnya `11×20` di sisi timur; area tap mengikuti footprint
   utama, jadi mengetuk bagian portico yang menonjol belum tentu memilih GPO.
4. **Poligon boolean sebenarnya** tetap tidak dipakai. Massa majemuk memberi
   hasil visual yang sama tanpa menambah kompleksitas hit-test dan label.
5. **Performa**: detail fasad hanya digambar pada sisi yang terlihat di
   mobile. Di perangkat kelas bawah, pantau frame saat pan/zoom karena jumlah
   poligon meningkat dibanding kotak polos sebelumnya.
