# Fasad Realistis Gedung Peta — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Membuat seluruh gedung peta TVRI punya fasad realistis, dengan GPO/GOR/Studio khusus dan lobi yang menyatu ke gedung induk.

**Architecture:** Tambah `parts` (massa tambahan) ke model gedung, hapus gedung lobi terpisah, lalu renderer mobile dan dashboard menggambar fasad dari preset tipe + varian khusus. Satu data geometri dipakai kedua renderer.

**Tech Stack:** Flutter/Dart CustomPainter, TypeScript canvas 2D, JSON layout.

**Spec:** `docs/superpowers/specs/2026-12-13-building-facade-realistic-design.md`

## Global Constraints

- Tanpa dependensi Flutter/npm baru.
- Copy UI berbahasa Indonesia.
- Offline-first: layout dari aset, tidak ada network baru.
- Jumlah gedung peta 14; tidak ada `STUDIO_LOBBY`/`GPO_LOBBY`.
- Detail penuh mulai zoom 0,55 di mobile; teks/mullion mulai 0,8.
- `parts` hanya `role: wing`, mulai `z = 0`.
- Jangan commit (working tree pemilik belum di-commit).

## Review Focus

- Auto-fit HP (zoom ~0,65) harus tetap menampilkan fasad, bukan kotak polos.
- Sambungan massa tidak boleh punya garis tepi yang membuatnya tampak poligon tempelan.
- GPO harus tetap terbaca sebagai gedung 2 lantai dengan ruang di atas lobi.
- Tema gelap dan lapisan satelit tidak boleh membuat gedung hilang/menyilaukan.
- Hit-test dan label tetap satu per gedung meski ada `wing`.

---

### Task 1: Model `parts` + aset bersama

**Files:**
- Modify: `apps/mobile/lib/features/map/domain/site_layout.dart:179-224`
- Modify: `apps/mobile/assets/map/tvri_jateng_site.json`
- Modify: `apps/mobile/test/features/map/data/layout_assets_test.dart`
- Modify: `apps/dashboard/src/features/map/siteLayout.ts`
- Modify: `apps/dashboard/src/features/map/siteLayout.test.ts`

**Interfaces:**
- Produces: `SitePart({x,y,w,d,h})`, `SiteBuilding.parts: List<SitePart>`, `SiteBuilding.partsOrMain` getter (mobile); `SitePart` type + `SiteBuilding.parts?: SitePart[]` (dashboard).

- [x] **Step 1: Tulis test mobile yang gagal**

Assert `layout.buildings.length == 14`, tidak ada id `STUDIO_LOBBY`/`GPO_LOBBY`, `STUDIO.parts.length == 1`, `GPO.parts.length == 1`, dan anchor `CP-STD-LOBBY` berada di dalam `STUDIO.parts.first` footprint.

- [x] **Step 2: Jalankan test, pastikan gagal**

`cd apps/mobile && flutter test test/features/map/data/layout_assets_test.dart`

- [x] **Step 3: Implementasi `SitePart` + ubah aset**

`SitePart` punya `Rect get footprint`; `SiteBuilding.parts` default `const []`. Aset: hapus 2 gedung lobi, tambah `parts` Studio (`x -15, y 82, w 36, d 18, h 20`) dan GPO (`x -106.5, y 166, w 11, d 20, h 20`). Dimensi ini sudah diperkecil dari usulan awal setelah tinjauan visual, lalu GPO dikoreksi lagi setelah pengecekan OSM/citra satelit (massa utama `x -126, y 160, w 28, d 94`).

- [x] **Step 4: Test mobile lulus**

- [x] **Step 5: Update dashboard + test**

`SitePart` type, `parts` di `TVRI_BUILDINGS` dengan angka sama, test 14 gedung/parts, `npm run test`.

---

### Task 2: Renderer fasad mobile

**Files:**
- Create: `apps/mobile/lib/features/map/presentation/site_facades.dart`
- Modify: `apps/mobile/lib/features/map/presentation/site_map_painter.dart:310-396`
- Create: `apps/mobile/test/features/map/presentation/site_map_facade_render_test.dart`

**Interfaces:**
- Produces: `void paintBuilding(SiteFacadeContext ctx, SiteBuilding building)` dan `class SiteFacadeContext` berisi `canvas`, `palette`, `zoom`, `isDark`, `overSatellite`, `showText`, `project(Offset, double z)`.

- [x] **Step 1: Tulis render test yang gagal**

Paint `SiteMapPainter` ke `PictureRecorder` ukuran 360×780 dengan kamera auto-fit (`SiteMapController.forTesting.updateViewport`), decode layout aset, lalu `toImage`; simpan PNG ke `/tmp/opencode/mobile-map-facades.png`. Assert tidak ada exception + ada piksel non-latar. Jalankan dan lihat gagal/PNG polos.

- [x] **Step 2: Implementasi massa + atap**

`paintBuilding` menggambar semua massa (`main` + `parts`): dinding tiap sisi, atap datar; untuk `style == 'studio'` atau id `BADMINTON` pakai atap limas (frustum) dan clerestory. Culling sisi belakang lewat winding proyeksi.

- [x] **Step 3: Implementasi detail fasad**

Pita lantai tiap 11 unit, jendela inset 1,5 unit, garis lantai; preset `office` (pilaster biru sudut + kanopi), `hall` (jendela tinggi + rusuk biru), `guard`/`mushola` (pintu + papan), `parking` (label P). Varian GPO: fin biru, kanopi + kolom, papan TVRI; varian GOR: rusuk biru + atap rendah. Detail hanya saat `zoom >= 0.55`; teks saat `zoom >= 0.8`.

- [x] **Step 4: Render test + seluruh test mobile lulus, periksa PNG**

`flutter test`; buka `/tmp/opencode/mobile-map-facades.png` untuk memastikan GPO/GOR/Studio terbaca.

---

### Task 3: Renderer fasad dashboard

**Files:**
- Modify: `apps/dashboard/src/features/map/useSiteMapCanvas.ts:332-1140`

- [x] **Step 1: Massa majemuk**

`drawBuilding` menggambar `[main, ...parts]`; `drawStudioIconic` memakai wing untuk lobi selatan dan menghapus badan/gable tinggi lama; label di puncak massa utama.

- [x] **Step 2: Preset fasad**

`drawFacadePreset` untuk office/hall/guard/mushola/court/parking: pita jendela, garis lantai, pilaster, kanopi. `drawGpoIconic` (fin biru, kanopi + kolom, papan TVRI, sayap 2 lantai) dan `drawGorIconic` (massa Studio diperkecil, atap rendah).

- [x] **Step 3: Build + screenshot**

`npm run test`, `npm run build`, jalankan dev server + Playwright, screenshot area GPO/GOR/Studio ke `/tmp/opencode/web-facades.png`, periksa visual.

---

### Task 4: Integrasi, build, deploy, dokumentasi

**Files:**
- Create: `docs/implementation/2026-12-13-building-facade-realistic.md`

- [x] **Step 1: Verifikasi penuh**

`flutter analyze`, `flutter test`, `npm run test`, `npm run build`; pastikan hijau.

- [x] **Step 2: Build APK + deploy dashboard**

Build APK debug arm64 dengan `SECPAT_API_BASE_URL=https://secpat.widify.cyou`; build/deploy dashboard lewat compose; cek live dengan Playwright. APK sudah dibangun, tetapi belum dipasang karena `adb devices` tidak menemukan perangkat.

- [x] **Step 3: Dokumentasi hasil**

Catat perubahan, angka test, screenshot, dan sisa pekerjaan (verifikasi perangkat bila adb tidak tersedia).

---

### Task 5: Koreksi GOR Badminton dan jaringan jalan (revisi umpan balik)

**Files:**
- Modify: `apps/mobile/assets/map/tvri_jateng_site.json`
- Modify: `apps/dashboard/src/features/map/siteLayout.ts`
- Modify: `apps/server/database/seeders/TvriSiteSeeder.php`
- Modify: `apps/mobile/test/features/map/data/layout_assets_test.dart`
- Modify: `apps/mobile/test/features/map/domain/geo_transform_test.dart`
- Modify: `apps/mobile/test/features/map/presentation/site_map_facade_render_test.dart`
- Modify: `apps/dashboard/src/features/map/siteLayout.test.ts`

- [x] **Step 1: Ukur ulang GOR dari citra**

Overlay citra Esri z19 dengan grid satuan rencana (affine aset) dan segmentasi warna untuk memisahkan atap/aspal dari vegetasi. Hasil: kompleks GOR sekitar `x 57..130, y -158..-49`; geometri lama terlalu ke tenggara. OSM hanya dipakai sebagai pembanding relatif karena bergeser.

- [x] **Step 2: Bentuk majemuk GOR**

`BADMINTON` menjadi massa utama `62×56` di `(96, -110)` plus sayap utara `40×24` (h 10) di `(92, -70)`; anchor checkpoint ikut dipindah.

- [x] **Step 3: Jaringan jalan internal**

Ganti empat polyline raksasa dengan tujuh polyline internal: lima jalur layanan OSM (digeser `+25, -8`), jalan masuk utara dari pos satpam, dan dua cabang selatan.

- [x] **Step 4: Sinkron aset, dashboard, seeder, tes**

Samakan aset mobile dan `siteLayout.ts`; perbarui tes layout, geo, render fasad, dan `TvriSiteSeeder`; seed ulang data demo setelah backup `pg_dump`.

- [x] **Step 5: Verifikasi dan deploy**

`flutter analyze`, `flutter test`, `vue-tsc`, `npm run test`, `npm run build`, `TvriSiteSeederTest`; deploy dashboard (port 5175) dan cek live dengan Playwright; bangun ulang APK.

- [ ] **Step 6: Verifikasi di HP**

Tertunda: `adb devices` tidak menemukan perangkat `RR8R9041F7T`.
