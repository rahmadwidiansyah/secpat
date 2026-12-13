# Dashboard UX Audit & Redesign

Tanggal: 2026-12-10
Target: `apps/dashboard` (Vue 3 SPA), diuji pada `http://127.0.0.1:5175` dan `https://secpat.widify.cyou`.
Metode: audit kode + screenshot browser (Playwright, 1440x900 dan 390x844) + pengukuran overflow horizontal.

## Kondisi awal (sebelum perubahan)

| Temuan | Bukti | Dampak |
|---|---|---|
| Sidebar memakai default anchor (garis bawah), 17 item datar tanpa pengelompokan, tombol `Keluar` kecil dan terpotong | screenshot | Navigasi sulit dipindai, terlihat seperti halaman HTML mentah |
| Halaman admin menempel ke tepi kiri, tanpa padding/kartu | screenshot `guards`, `checkpoints` | Tabel dan tombol terasa berantakan |
| Tabel tanpa header styling, hover, atau pembatas baris | screenshot | Data sulit dibaca, aksi antar baris menyatu |
| Halaman insiden memakai grid 330px + 760px, tetapi detail ada di route terpisah | `IncidentListPage.vue` + screenshot | Kolom kanan kosong besar, daftar terpotong di 330px |
| Overview hanya 4 kartu teks tanpa angka ringkas | `OverviewPage.vue` | Prioritas operasional tidak langsung terlihat |
| Status mentah (`in_progress`, `submitted`) tanpa badge | screenshot | Sulit membedakan status sekilas |
| Font `Trebuchet MS` dan link biru bergaris bawah di mana-mana | `styles.css` | Kesan tidak profesional |

Severity: mayoritas **Medium** (keterbacaan/efisiensi supervisor), satu **High** (layout insiden menyisakan area kosong dan memotong judul), tidak ada blocker fungsional.

## Perubahan yang diterapkan

1. **Design system** (`src/styles.css`): token warna/spacing/radius, font sistem (Inter/Segoe UI), tombol 40px, input 40px, focus ring, status chip, empty/error state, dialog.
2. **AppShell** (`src/layouts/AppShell.vue`):
   - navigasi dikelompokkan: Operasional, Master data, Keamanan & laporan;
   - item aktif jelas, tanpa garis bawah, target 34-38px + rail 3 huruf pada layar sempit;
   - footer berisi user aktif dan tombol `Keluar` penuh;
   - skip-link ke konten utama.
3. **Overview**: 4 KPI card (on duty, patroli hari ini, urgent belum ack, perlu review) + panel 2 kolom; daftar memakai `.stack`; tabel patroli dibungkus kartu.
4. **Insiden**: daftar full-width (maks. 1040px), toolbar filter, badge status berwarna, judul tidak lagi terpotong pada layar desktop.
5. **Tabel admin**: header uppercase, zebra/hover, padding 12-14px, tombol aksi berjarak, wrapper kartu + scrollbar horizontal yang terlihat.
6. **Form/filter**: grid otomatis 2-4 kolom, checkbox sejajar, aksi rata kanan (atau full-width di mobile).
7. **Responsif**: sidebar menjadi rail 76px pada ≤920px dan header dua baris + chip 3 huruf pada ≤700px; konten satu kolom; tidak ada overflow horizontal (diukur `scrollWidth == innerWidth`).

## Verifikasi

| Pemeriksaan | Hasil |
|---|---|
| `npm test -- --run` (dashboard) | 20 file, **52 test lulus** |
| Build produksi via image Docker | berhasil, container healthy |
| Overflow horizontal 1440px (overview, insiden, QR, patroli, audit) | tidak ada |
| Overflow horizontal 390px (overview, insiden, satpam) | tidak ada |
| Login browser `http://127.0.0.1:5175` | berhasil → `/overview` |
| Login browser `https://secpat.widify.cyou` | berhasil → `/overview` |
| `php artisan test` (server) | **147 test / 742 assertion lulus** |

## Sisa risiko / rekomendasi

- Tabel admin pada ponsel masih perlu di-scroll horizontal (pola umum dashboard); alternatif jangka panjang adalah mode kartu per baris.
- Chip navigasi 3 huruf di ponsel mengandalkan `data-short`; pertimbangkan menu drawer bila jumlah menu bertambah.
- Warna status pada tabel admin masih teks biasa; badge seragam perlu komponen `StatusBadge` bila ingin konsisten dengan halaman insiden.
- Audit ini tidak menjalankan axe/Lighthouse; klaim aksesibilitas terbatas pada struktur heading, label form, focus ring, dan target sentuh yang terlihat.
