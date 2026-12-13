# 2026-12-13 — Koreksi geometri & UX peta

Lanjutan dari `2026-12-12-building-map-plan-review.md`. Fokus sesi ini: memperbaiki
geometri denah kompleks, kontrol peta di mobile, dan konsistensi status insiden.

## 1. Geometri peta (sumber: citra satelit + OSM z19)

Sumber acuan baru: citra Esri World Imagery z19 di sekitar
`-7.0388978, 110.48745` (georeferensi layout). Semua koordinat denah
diverifikasi dengan cara memproyeksikan poligon ke piksel citra.

| Objek | Perubahan |
|---|---|
| `GPO` | Dipindah ke posisi aslinya: `x -120, y 173, w 43, d 116` (sebelumnya `y 142, d 98` di utara bangunan sebenarnya). |
| `STUDIO_LOBBY` (baru) | Lobi/drop-off mobil di sisi depan (selatan) Studio Utama: `x -18, y 100, w 58, d 52, h 20`. |
| `GPO_LOBBY` (baru) | Lobi depan GPO yang menonjol ke timur: `x -88, y 145, w 24, d 38, h 18`. |
| Jalan 3 | Jalur masuk dari gerbang selatan ke forecourt studio dan depan GPO. |
| Jalan 4 | Cabang jalur ke sisi timur forecourt sampai lobi studio. |
| `CP-STD-LOBBY` | Anchor dipindah ke lobi (`-18, 106`); GPS seeder disesuaikan (`-7.03929, 110.48738`). |

Catatan: lobi masih dimodelkan sebagai blok persegi yang menempel pada gedung
induk, bukan satu poligon gabungan. Secara visual bentuk L/T sudah terbaca,
tetapi pemilik poligon gabungan (`pts`) belum diimplementasikan. Lobi juga
belum menjadi baris `buildings` di database, sehingga belum muncul di
direktori/override nama dashboard; ini sengaja ditunda sampai bentuknya
menjadi satu poligon dengan gedung induk.

## 2. Kontrol peta mobile

- Batas zoom diubah dari `0.65–1.85` menjadi `0.2–4.0`. Penyebab "tidak bisa
  zoom" sebelumnya: zoom hasil auto-fit sudah `1.63`, sementara maksimum `1.85`,
  jadi pinch hanya memberi ruang ~13%.
- Gestur dua jari: pinch = zoom, putar = rotasi, geser vertikal = tilt 2D↔3D
  (pitch `< 1.2` dianggap 3D), geser horizontal = pan.
- Satu jari tetap memutar peta (yaw + pitch).
- Panduan gestur muncul sekali di atas peta dan hilang saat pengguna mulai
  berinteraksi.

## 3. Legenda & lapisan peta mobile

- Legenda tidak lagi menempel di atas peta; dibuka lewat tombol **Legenda peta**
  sebagai bottom sheet.
- Lapisan baru: **Skema** (default) dan **Citra satelit**.
  - Tile Esri World Imagery z19 diunduh sekali, disimpan di cache aplikasi,
    lalu dipakai offline.
  - Tiap tile dipetakan sebagai jajar genjang (tiga sudut diproyeksikan ke
    layar), bukan kotak sejajar sumbu, sehingga citra tetap menempel saat
    denah dirotasi/dimiringkan dan tidak bergeser karena sumbu denah tidak
    persis menghadap utara.
  - Atribusi "© Esri, Maxar, Earthstar Geographics" tampil di kanan bawah.
  - Jika unduhan gagal (offline), peta skema tetap dipakai.

## 4. Status insiden

- Label status kini bahasa Indonesia di mobile dan dashboard:
  `Terkirim`, `Diterima`, `Dalam proses`, `Selesai`, `Ditutup`, `Ditolak`.
- Warna konsisten di mobile dan dashboard:
  - Terkirim: netral/abu
  - Diterima: biru
  - Dalam proses: kuning
  - Selesai: hijau
  - Ditutup: abu redup
  - Ditolak: merah
- Mobile memakai widget `IncidentStatusPill` (daftar, riwayat, detail).
- Dashboard memakai `statusBadgeClass` / `formatStatusLabel`.

## 5. Perbaikan akses dashboard produksi

Saat verifikasi ditemukan login supervisor di `https://secpat.widify.cyou`
gagal (sesi dibuat, tetapi `/auth/me` selalu 401) karena
`SANCTUM_STATEFUL_DOMAINS` hanya berisi host lokal. Domain produksi
`secpat.widify.cyou` ditambahkan ke default compose dan ke
`CORS_ALLOWED_ORIGINS`, lalu container `api` dibuat ulang agar config cache
memakai nilai baru. Login, daftar insiden, dan peta dashboard sudah
diverifikasi lewat browser otomatis.

## 6. Yang belum dikerjakan (usulan tahap berikut)

1. ~~**Poligon gedung gabungan** (`pts`)~~: diselesaikan sebagai massa
   majemuk (`parts`) yang menyambung, bukan poligon boolean. Lihat
   `docs/implementation/2026-12-13-building-facade-realistic.md`.
2. **Lapisan satelit di dashboard web**: canvas web masih skema saja.
3. **Editor geometri di dashboard**: drag/rotate footprint, simpan ke DB,
   bukan lagi hard-code di `siteLayout.ts`.
4. **Detail luar ruangan**: parkiran, taman, pagar, gerbang, jalur pejalan.
5. **Cek lisensi tile**: Esri World Imagery cocok untuk demo internal; untuk
   produksi pilih penyedia tile berlangganan atau citra drone sendiri.
6. **Verifikasi di perangkat**: APK debug sudah dibangun ulang, tetapi
   perangkat `RR8R9041F7T` sedang tidak terhubung ke adb saat sesi ini
   berakhir, jadi lapisan satelit dan gestur dua jari baru diuji lewat
   unit/widget test, belum di HP.

## 7. Lanjutan: fasad realistis

Pekerjaan poligon gabungan dilanjutkan menjadi sistem fasad + massa majemuk
(`parts`) untuk seluruh gedung, termasuk portico GPO dan sayap lobi Studio.
Rincian, verifikasi, dan sisa pekerjaan ada di
`docs/implementation/2026-12-13-building-facade-realistic.md`.
