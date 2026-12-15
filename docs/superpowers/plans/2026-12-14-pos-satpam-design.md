# Desain Pos Satpam (Dua Sisi Jalan) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Membuat dua pos satpam di kiri-kanan jalan gerbang tampil seperti bangunan nyata (foto referensi): badan kotak putih, atap limasan tile gelap dengan overhang dalam, jendela kaca, pintu, bangku, dan papan pos — konsisten di mobile dan dashboard.

**Architecture:** Geometri tetap berasal dari asset peta (`POS_SATPAM` + satu `part`). Kedua renderer (Flutter `site_facades.dart` dan Vue `useSiteMapCanvas.ts`) memakai primitif yang sudah ada (`_box`, `_hipRoof`, `_faceBand`, `pushBox`, `pushFrustum`, `quad`) dengan proporsi yang dibakukan di satu tempat: konstanta desain pos. Tidak ada tabel/DB baru.

**Tech Stack:** Flutter (CustomPainter + flutter_test render test), TypeScript (canvas 2D facade renderer + Vitest), JSON layout asset.

**Spec:** `docs/prd/PROJECT_PLAN.md` (M05 peta gedung) dan foto referensi pos yang diberikan pengguna (`20261214_075330.jpg`, `20261214_075341.jpg`, `20261214_075424.jpg`).

## Global Constraints

- Teks UI berbahasa Indonesia; tidak menampilkan enum mentah.
- Asset peta adalah sumber kebenaran geometri; dashboard mirror-nya, seeder tidak diubah di plan ini (data demo butuh reseed terpisah).
- Jangan menambah dependensi baru.
- Komentar minimal dengan alasan yang bermakna.
- Mobile: `flutter analyze` bersih dan seluruh `flutter test` lulus. Dashboard: `npx vue-tsc --noEmit` bersih dan `npm run test` lulus.
- Tidak ada perubahan skema database.

## Review Focus

- Pos kedua di seberang jalan menghadap arah berbeda: jendela/counter harus tetap terlihat wajar dari kamera 3D default, bukan menghadap ke belakang jalan.
- Atap dengan overhang dalam pada zoom-out ekstrem: tidak boleh menutupi seluruh badan pos atau menghasilkan garis kuning-hitam (overflow tidak relevan di canvas, tetapi atap bisa menutupi pos lain).
- Bangunan yang berdekatan (gerbang, jalan, pos lain): urutan gambar berdasarkan depth tidak boleh membuat atap pos menutupi pos satunya secara aneh.
- Skala kecil (pos ±24×27 unit): detail harus otomatis disederhanakan pada `showDetail == false`, bukan memenuhi seluruh badan.
- Foto menampilkan atap tile gelap, bukan atap biru: jangan memakai `accent` sebagai warna atap.

---

### Task 1: Kunci Geometri Dua Pos di Asset dan Mirror Dashboard

**Files:**
- Modify: `apps/mobile/assets/map/tvri_jateng_site.json` (`POS_SATPAM`)
- Modify: `apps/dashboard/src/features/map/siteLayout.ts` (`POS_SATPAM`)
- Test: `apps/mobile/test/features/map/data/layout_assets_test.dart`
- Test: `apps/dashboard/src/features/map/siteLayout.test.ts`

**Interfaces:**
- Consumes: `SiteBuilding.parts` (`SitePart {x, y, w, d, h}`) yang sudah ada.
- Produces: `POS_SATPAM` dengan tepat satu part di seberang jalan, nama `Pos Satpam Gerbang`, style `guard`.

- [ ] **Step 1: Write the failing tests**

Mobile:

```dart
test('pos satpam punya dua bangunan di kiri-kanan jalan', () {
  final pos = layout.buildings.firstWhere((b) => b.id == 'POS_SATPAM');
  expect(pos.parts, hasLength(1));
  expect(pos.parts.single.dx, isNot(closeTo(pos.x, 1)));
});
```

Dashboard:

```ts
it('pos satpam punya dua bangunan di kiri-kanan jalan', () => {
  const pos = TVRI_BUILDINGS.find((b) => b.id === 'POS_SATPAM')!;
  expect(pos.parts).toHaveLength(1);
  expect(pos.parts![0].x).not.toBeCloseTo(pos.x);
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/mobile && flutter test test/features/map/data/layout_assets_test.dart`
Expected: FAIL karena belum ada assertion/part yang sesuai.

- [ ] **Step 3: Set final geometry**

Pastikan kedua sisi berjarak simetris dari garis jalan pertama (`[14.2, 260.7] → [-20.3, 196.2]`): pos utama di satu sisi, part di sisi lainnya, ukuran sama (`23.8 × 27.4 × 16`).

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd apps/mobile && flutter test test/features/map/data/layout_assets_test.dart`
Run: `cd apps/dashboard && npx vitest run src/features/map/siteLayout.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/assets/map/tvri_jateng_site.json apps/dashboard/src/features/map/siteLayout.ts apps/mobile/test/features/map/data/layout_assets_test.dart apps/dashboard/src/features/map/siteLayout.test.ts
git commit -m "feat(map): lock two-sided guard post geometry"
```

---

### Task 2: Fasad Pos Satpam di Mobile

**Files:**
- Modify: `apps/mobile/lib/features/map/presentation/site_facades.dart` (`_paintMass` cabang `style == 'guard'`, dekat `_paintPavilion`)
- Test: `apps/mobile/test/features/map/presentation/site_map_facade_render_test.dart`

**Interfaces:**
- Consumes: `_box`, `_hipRoof`, `_faceBand`, `_faceLine`, `SiteFacadeContext` (`showDetail`, `showFineDetail`, `project`, `style`).
- Produces: `void _paintGuardPost(SiteFacadeContext ctx, _Mass mass)` yang dipanggil dari `_paintMass` untuk `building.style == 'guard'`, lalu `return` (roof & detail ditangani di dalamnya).

- [ ] **Step 1: Write the failing render test**

Tambahkan kasus di `site_map_facade_render_test.dart` dengan snapshot yang memuat `POS_SATPAM` (bisa dibuat dari asset TVRI yang ada):

```dart
test('pos satpam menggambar badan putih dan atap gelap dengan overhang', () async {
  final snapshot = await _snapshot();
  final pos = snapshot.layout.buildings.firstWhere((b) => b.id == 'POS_SATPAM');
  final camera = MapCamera(
    yaw: 0,
    pitch: 1.54,
    zoom: 2.2,
    panX: -pos.center.dx * 2.2,
    panY: -pos.center.dy * 2.2,
  );
  final image = await _render(snapshot, camera);
  final counts = await _count(image);

  expect(counts.white, greaterThan(200), reason: 'dinding putih pos');
  expect(counts.blue, greaterThan(0), reason: 'aksen TVRI');
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/presentation/site_map_facade_render_test.dart`
Expected: FAIL (fasad pos belum digambar khusus / helper belum ada).

- [ ] **Step 3: Implement `_paintGuardPost`**

Proporsi (unit plan, relatif terhadap `mass.w`, `mass.d`, `mass.h`):

```dart
void _paintGuardPost(SiteFacadeContext ctx, _Mass mass) {
  // Badan putih dengan alas beton.
  _box(ctx, mass.x, mass.y, mass.w, mass.d, 0, mass.h,
      wall: ctx.style.wallLight, side: ctx.style.wall);

  // Band kaca jendela mengelilingi badan; kusen gelap di bawahnya.
  final faces = _visibleFaces(ctx, mass);
  for (final face in faces) {
    _faceBand(ctx, face, 0.12, 0.88, mass.h * 0.40, mass.h * 0.78, ctx.style.glassLit);
    _faceBand(ctx, face, 0.12, 0.88, mass.h * 0.36, mass.h * 0.40, ctx.style.wallShade);
  }

  // Pintu kaca di tengah sisi terpanjang, dengan kusen.
  final doorFace = faces.reduce((a, b) => (a.b - a.a).distance >= (b.b - b.a).distance ? a : b);
  _faceBand(ctx, doorFace, 0.44, 0.56, 0, mass.h * 0.62, ctx.style.glass);
  _faceLine(ctx, doorFace, 0.44, 0.44, 0, mass.h * 0.62, ctx.style.accent, 1.2);
  _faceLine(ctx, doorFace, 0.56, 0.56, 0, mass.h * 0.62, ctx.style.accent, 1.2);

  // Papan nama biru polos di atas pintu: teks tidak terbaca pada skala pos.
  _faceBand(ctx, doorFace, 0.40, 0.60, mass.h * 0.64, mass.h * 0.76, ctx.style.accent);

  // Atap limasan tile gelap, overhang ~18% tiap sisi, puncak 5 unit.
  _hipRoof(ctx, mass.x, mass.y, mass.w * 1.18, mass.d * 1.18, mass.h, 5.0,
      bottom: ctx.style.roofShade, top: ctx.style.roof);

  if (ctx.showDetail) {
    // Bangku kayu rendah di depan jendela sisi panjang.
    _faceBand(ctx, doorFace, 0.18, 0.40, 0, 2.6, ctx.style.wall);
  }
}
```

Detail yang wajib ada (sesuai foto):
- Atap limasan tile **gelap** dengan eave dalam; warna `roofShade` sebagai bidang bawah dan `roof` sebagai puncak.
- Fascia putih tipis di tepi atap.
- Jendela kaca lebar dengan kusen gelap di sisi menghadap jalan.
- Pintu kaca di sisi terpendek, bangku kayu di bawah jendela.
- Papan nama biru kecil di atas pintu (blok warna, tanpa teks karena tidak terbaca di skala pos).

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/mobile && flutter test test/features/map/presentation/site_map_facade_render_test.dart`
Expected: PASS.

- [ ] **Step 5: Run the whole suite**

Run: `cd apps/mobile && flutter analyze && flutter test`
Expected: `No issues found!` dan semua tes lulus.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/map/presentation/site_facades.dart apps/mobile/test/features/map/presentation/site_map_facade_render_test.dart
git commit -m "feat(mobile): draw guard post facade with deep hip roof"
```

---

### Task 3: Paritas Dashboard

**Files:**
- Modify: `apps/dashboard/src/features/map/useSiteMapCanvas.ts` (cabang `drawFacadeBuilding` untuk `style === 'guard'`)
- Test: `apps/dashboard/src/features/map/siteLayout.test.ts`

**Interfaces:**
- Consumes: `pushBox`, `pushFrustum`, `quad`, `southBand`, `sideBand`, `F` (palette fasad).
- Produces: `function drawGuardPost(faces: Face3D[], m: FacadeMass)`.

- [ ] **Step 1: Implement `drawGuardPost`**

Body `pushBox`, band kaca di empat sisi, pintu, lalu atap:

```ts
pushFrustum(faces, m.x, m.y, m.w / 2 * 1.18, m.d / 2 * 1.18, m.h, 0.6, 0.6, m.h + 5, {
  front: F.roofTop, back: F.roofSide, left: F.roofSide, right: F.roofSide, top: F.roofTop,
  stroke: F.outline, lineWidth: 0.6,
});
```

- [ ] **Step 2: Verify**

Run: `cd apps/dashboard && npx vue-tsc --noEmit && npm run test`
Expected: tsc bersih, 165+ tes lulus.

- [ ] **Step 3: Manual check**

Buka `/map` di dashboard, pilih zoom ke gerbang, bandingkan siluet pos dengan mobile.

- [ ] **Step 4: Commit**

```bash
git add apps/dashboard/src/features/map/useSiteMapCanvas.ts
git commit -m "feat(dashboard): match guard post facade"
```

---

### Task 4: Helper Fokus Kamera untuk Verifikasi Visual

**Files:**
- Modify: `apps/mobile/lib/features/map/presentation/site_map_controller.dart`
- Test: `apps/mobile/test/features/map/presentation/site_map_controller_test.dart`

**Interfaces:**
- Produces: `void focusPlan(Offset plan, {double? zoom})` yang memusatkan kamera ke titik plan (dipakai tes render dan bisa dipakai tombol "fokus lokasi saya" lewat `focusOnGuard`).

- [ ] **Step 1: Write the failing test**

```dart
test('focusPlan memusatkan kamera ke titik plan', () {
  final controller = SiteMapController.forTesting(_snapshot());
  controller.updateViewport(const Size(400, 700));
  controller.focusPlan(const Offset(120, -60), zoom: 2);
  final screen = projectPoint(
    plan: const Offset(120, -60),
    camera: controller.camera,
    size: const Size(400, 700),
  );
  expect(screen.dx, closeTo(200, 0.5));
  expect(screen.dy, closeTo(350, 0.5));
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/mobile && flutter test test/features/map/presentation/site_map_controller_test.dart`
Expected: FAIL (`focusPlan` belum ada).

- [ ] **Step 3: Implement `focusPlan`**

Rumus yang sama dengan `focusOnGuard`: `panX = -rx * zoom`, `panY = -ry * sin(pitch) * zoom`; `focusOnGuard` memanggil `focusPlan(plan)` setelah mendapat `_guardPlan`.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/mobile && flutter test test/features/map/presentation/site_map_controller_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/lib/features/map/presentation/site_map_controller.dart apps/mobile/test/features/map/presentation/site_map_controller_test.dart
git commit -m "feat(mobile): focus map camera on a plan point"
```

---

### Task 5: Verifikasi di Perangkat

**Files:** none.

- [ ] **Step 1: Build and install**

```bash
cd apps/mobile && flutter build apk --debug \
  --dart-define=SECPAT_API_BASE_URL=https://secpat.widify.cyou \
  --dart-define=SECPAT_FCM_API_KEY=... --dart-define=SECPAT_FCM_APP_ID=... \
  --dart-define=SECPAT_FCM_SENDER_ID=... --dart-define=SECPAT_FCM_PROJECT_ID=... \
  --dart-define=SECPAT_FCM_STORAGE_BUCKET=...
adb -s RR8R9041F7T install -r -d build/app/outputs/flutter-apk/app-debug.apk
adb -s RR8R9041F7T shell am force-stop com.secpat.secpat_mobile
adb -s RR8R9041F7T shell am start -n com.secpat.secpat_mobile/.MainActivity
```

- [ ] **Step 2: Screenshot dan bandingkan**

```bash
adb -s RR8R9041F7T exec-out screencap -p > /tmp/opencode/pos-check.png
```

Bandingkan dengan foto referensi: dua pos terlihat, atap gelap menutup penuh, tidak ada bidang transparan, jendela/pintu terbaca.

- [ ] **Step 3: Laporkan**

Tulis ringkasan: apa yang cocok, apa yang masih berbeda, dan angka koordinat final di asset.
