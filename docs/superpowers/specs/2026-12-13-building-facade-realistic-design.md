# Desain — Fasad realistis gedung peta TVRI

Tanggal: 2026-12-13
Status: menunggu persetujuan

## 1. Intent

Peta kompleks TVRI saat ini hanya menonjolkan Studio Utama. GPO, GOR, dan
gedung lain masih kotak polos, lobi Studio/GPO terlihat sebagai poligon
terpisah yang menempel, dan ruang lantai 2 di atas lobi GPO belum ada.
Tujuannya membuat seluruh kompleks terbaca seperti bangunan sungguhan saat
dilihat di peta mobile maupun dashboard, tanpa mengorbankan performa atau
alur offline.

Referensi visual: foto fasad GPO TVRI Jawa Tengah (papan TVRI, fasad putih,
aksen biru vertikal, kanopi masuk, ruang di atas lobi).

## 2. Goals

1. GPO punya fasad khas: dinding putih, jendela berpita, aksen biru vertikal,
   kanopi + kolom masuk, papan TVRI, dan lobi 2 lantai (ruang di atas lobi).
2. GOR badminton memakai bahasa desain Studio Utama dengan skala ~0,65 dan
   sedikit perbedaan (atap lebih rendah, rusuk lebih sedikit).
3. Lobi Studio dan anex GPO tidak lagi terlihat sebagai blok tempelan: satu
   entitas gedung, fasad menyambung, tanpa garis atap yang memotong.
4. Semua gedung mendapat detail fasad lewat preset tipe, bukan kotak polos.
5. Mobile dan dashboard memakai geometri + preset yang sama.
6. Tanpa dependensi baru; data offline dan payload sync tidak berubah.

## 3. Non-goals

- Akurasi arsitektural sempurna atau tekstur fotorealistis.
- Denah interior 3D/walkthrough.
- Editor geometri di dashboard.
- Perubahan lapisan satelit, checkpoint, atau alur insiden.
- Poligon gabungan hasil boolean (`pts`) yang sebenarnya; lihat §5.

## 4. Approaches

- **A. Sistem fasad + massa majemuk (dipilih).** Tambah daftar massa per
  gedung (`parts`), lalu renderer memakai satu set preset fasad. GPO/GOR/
  Studio dapat varian khusus; gedung lain memakai preset tipe. Biaya sedang,
  konsisten di dua renderer, performa aman.
- **B. Model khusus untuk semua gedung.** Paling mirip, tetapi kode geometri
  berlipat, waktu pengerjaan jauh lebih lama, dan berisiko berat di HP.
- **C. Hanya GPO/GOR/lobi.** Cepat, tetapi gedung lain tetap kotak polos.

Pemilik produk memilih **A**.

## 5. Model data

`SiteBuilding` mendapat field opsional `parts`:

```json
{
  "id": "GPO",
  "x": -120, "y": 173, "w": 43, "d": 116, "h": 32,
  "style": "office",
  "parts": [
    { "x": -89.5, "y": 222, "w": 18, "d": 18, "h": 20, "role": "wing" }
  ]
}
```

- `x,y,w,d,h` tetap massa utama; dipakai untuk label, hit-test, direktori,
  dan DB. `parts` hanya untuk renderer.
- `role`: hanya `wing` (massa tambahan yang menyambung, mulai dari lantai
  dasar `z = 0`). Tidak ada `role: upper`; ruang lantai 2 GPO adalah bagian
  dari `wing` setinggi 24 unit (2 lantai), bukan massa terpisah di atas atap.
- **STUDIO_LOBBY dihapus** sebagai gedung; digabung sebagai `wing` STUDIO
  (`x -15, y 82, w 36, d 18, h 20`). Ukuran ini sudah diperkecil dari usulan
  awal (`58×52`) setelah tinjauan visual: lobi lama terlalu besar dan
  menutupi separuh fasad Studio.
- **GPO_LOBBY dihapus**; digabung sebagai `wing` GPO 2 lantai
  (`x -89.5, y 222, w 18, d 18, h 20`) di sudut tenggara, dengan ruang lantai
  2 + papan TVRI. Anex lama (`22×24` di tengah sisi timur) membuat sisi kanan
  GPO terlihat terlalu panjang, jadi dipindah dan diperkecil.
  Karena `wing` mulai dari `z = 0`, lantai 1 (kanopi + kaca masuk) dan lantai
  2 (pita jendela + papan TVRI) berada dalam satu volume.
- Jumlah gedung peta kembali 14 (Studio, GPO, Museum, GOR, Tenis, 2 gudang,
  kantin, pos, 3 parkir, mushola).
- Tidak ada migration/DB baru. Seeder tetap memakai footprint persegi
  `STUDIO 124×104` dan `GPO 43×116`.
- `CP-STD-LOBBY` di `(-15, 82)`, sekarang berada di dalam `wing`
  Studio. Dashboard `siteLayout.ts` dan aset mobile memakai data yang sama.

## 6. Sistem fasad

Konstanta bersama (dokumentasi, bukan file lintas bahasa):

- Tinggi lantai 11 unit; pita jendela 6 unit; inset jendela 1,5–2 unit.
- Aksen biru TVRI: `#1d4ed8` / `#1e3a8a`; dinding putih `#f8fafc`,
  bayangan `#cbd5e1`; kaca `#1e293b` / `#334155`.
- Warna identitas dipakai di tema terang maupun gelap, tetapi dinding putih
  diturunkan sedikit di tema gelap (sekitar `#e2e8f0`) agar tidak menyilaukan.
  Di atas citra satelit, fasad digambar penuh (bukan 55% transparan) supaya
  gedung terlihat berdiri di atas citra.
- Kanopi: tebal 1,2 unit, menonjol 3–4 unit dari fasad selatan.

Preset per `style`:

| Style | Detail |
|---|---|
| `office` | Podium putih, pita jendela tiap lantai, garis lantai, parapet atap, kanopi pintu masuk, aksen biru di sudut. |
| `hall` | Dinding putih + jendela clerestory tinggi, atap pelana/limas rendah, rusuk biru tipis, kanopi. |
| `guard` | Kubus kecil, jendela kaca lebar, papan nama, atap dak. |
| `parking` | Slab rendah + garis bay, label `P`; tanpa fasad jendela. |
| `mushola` | Kubus kecil, pintu lengkung, atap dak bertingkat, aksen hijau-biru. |
| `court` | Permukaan lapangan + garis, pagar rendah; tanpa dinding. |
| `studio` | Varian khusus (tetap): 2 tingkat atap, clerestory, rusuk biru, porte-cochère, badge TVRI. Lobi memakai `wing` yang sudah digabung; badan 2 lantai + gable tinggi yang lama dihapus, menyisakan kolom, kanopi, pedimen TVRI rendah (puncak sekitar `z 30`), dan badge. |
| `office` untuk GPO | Varian khusus GPO: grid jendela, fin biru, kanopi + kolom, papan TVRI, sayap 2 lantai. |
| `hall` untuk GOR | Varian khusus GOR: massa Studio diperkecil, atap rendah, 4 rusuk, papan GOR. |

Urutan gambar: massa utama → `wing`, diurutkan berdasarkan depth
agar tumpang tindih benar. Garis tepi di sisi pertemuan massa dilewati supaya
tidak terlihat "poligon menempel"; warna dinding dan pita lantai disamakan
melintasi sambungan.

## 7. Renderer

### Mobile (`site_map_painter.dart` + file baru `site_facades.dart`)

- Ekstrak `_paintBuilding` menjadi `drawBuildingMass` (prisma + atap) dan
  `drawFacadeDetails` (pita lantai, jendela, pilaster, kanopi, papan).
- `drawBuilding` memilih varian berdasarkan `style` + `parts`.
- Auto-fit di HP selebar 360–430 dp menghasilkan zoom **0,65–0,75**, jadi
  detail tidak boleh digerbang di 0,9. Detail fasad (pita lantai, jendela,
  pilaster, kanopi, papan) digambar penuh mulai `zoom >= 0,55`; di bawah itu
  hanya massa + aksen siluet. Elemen sangat kecil (garis mullion, teks papan)
  baru muncul di `zoom >= 0,8` agar tidak menjadi bintik.
- Render test memakai kamera auto-fit HP (360×780) dan zoom 1,0.
- Label/hit tetap satu per gedung di `x,y`.
- Varian Studio/GPO/GOR memakai primitif yang sama (bukan salinan penuh
  dashboard) agar kode Dart tetap < ~250 baris baru.

### Dashboard (`useSiteMapCanvas.ts`)

- `SiteBuilding` mendapat `parts`.
- `drawBuilding` menggambar semua massa dengan `drawFacadePreset`.
- `drawStudioIconic` memakai `parts` untuk lobi selatan; `drawGpoIconic` dan
  `drawGorIconic` baru memakai `pushBox`/`pushFrustum` yang sudah ada.
- Label Studio/GPO/GOR tetap di `z` puncak massa utama.
- Detail penuh digambar di semua zoom; hanya teks papan dan mullion yang
  disembunyikan saat zoom < 0,6 agar tidak pecah.
- Daftar bangunan otomatis 14; tidak ada ID lobi terpisah.

## 8. Verifikasi

- Dart: test parsing `parts`, jumlah gedung 14, tidak ada `STUDIO_LOBBY`/
  `GPO_LOBBY`, anchor lobi di dalam footprint, hit-test tetap 1 per gedung.
- Render test mobile: pump `CustomPaint`, tangkap `RepaintBoundary.toImage`
  ke PNG di `/tmp`, periksa piksel tidak kosong dan tidak ada exception.
  PNG hasilnya diperiksa manual (tanpa golden baseline).
- Dashboard: update `siteLayout.test.ts` (14 gedung + parts), unit test
  status tetap lulus, build + screenshot Playwright area GPO/GOR/Studio.
- Manual: zoom dashboard ke GPO, GOR, lobi Studio; pastikan tidak ada
  sambungan terlihat sebagai blok terpisah dan ruang lantai 2 GPO tampak.
- Mobile device test tetap dicoba bila adb tersedia; jika tidak, dicatat
  sebagai tertunda.

## 9. Rollout

1. Data + parser (mobile & dashboard) dan test.
2. Renderer mobile.
3. Renderer dashboard.
4. Verifikasi visual, build APK, deploy dashboard.
5. Catat hasil dan sisa pekerjaan di
   `docs/implementation/2026-12-13-building-facade-realistic.md`.

## 10. Keputusan yang sudah diambil dari review

1. **LOD**: detail penuh mulai zoom 0,55, karena auto-fit HP hanya ~0,65–0,75.
2. **Lobi Studio**: `wing` setinggi 20 unit yang menjadi acuan; porte-cochère
   lama diperkecil (kolom, kanopi, pedimen rendah, badge) dan tidak lagi
   memakai badan 2 lantai/gable setinggi 43,5.
3. **Warna**: identitas putih/biru dipertahankan di terang dan gelap; putih
   diturunkan sedikit di tema gelap; fasad penuh di atas satelit.
4. **`upper` dihapus**: tidak ada massa bertingkat tanpa alas; lantai 2 GPO
   adalah bagian `wing` 24 unit.

## 11. Yang diserahkan ke builder

- Nilai tepat inset jendela, jumlah pita, dan posisi papan TVRI per fasad.
- Cara memotong garis tepi pada sambungan massa (lewati edge yang berimpit).
- Tingkat detail minimal yang masih enak dilihat di zoom auto-fit (~1,6).
