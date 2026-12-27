# Dashboard Web UI/UX Audit Design

**Tanggal:** 2026-12-27  
**Status:** Menunggu persetujuan

## Intent

Meningkatkan dashboard web di `apps/dashboard` agar alur kerja supervisor lebih singkat, informasi operasional lebih mudah dipahami, dan antarmuka dapat digunakan dengan keyboard serta screen reader tanpa mengekspos ID teknis sebagai identitas utama.

## Scope

Audit dan perubahan hanya mencakup:

- `apps/dashboard/src`.
- Test dashboard yang langsung memverifikasi perubahan.
- Dokumentasi audit page-by-page di `docs`.

Tidak termasuk:

- `apps/mobile`.
- Perubahan backend/API contract.
- Perubahan domain, database, autentikasi server, atau konektor network.
- Menampilkan nama yang tidak tersedia dari response API dengan cara mengarang atau menebak.

## Approach

### Dipilih: audit hybrid dan perbaikan bertahap

1. Pertahankan audit statis berbasis route, komponen, data contract, dan test yang sudah dilakukan.
2. Perbaiki masalah lintas halaman terlebih dahulu agar manfaatnya berlaku ke seluruh dashboard.
3. Perbaiki display identity dan alur insiden tanpa mengubah API. Jika nama tidak tersedia, gunakan fallback manusiawi seperti `Petugas tidak diketahui`; ID teknis hanya boleh muncul sebagai detail sekunder bila dibutuhkan untuk diagnosis.
4. Optimalkan halaman overview, map, dan admin melalui shared component atau perubahan lokal yang memiliki dampak jelas.
5. Tambahkan test regresi sebelum setiap perubahan produksi dan jalankan build/test dashboard.
6. Catat seluruh temuan dan perubahan per route, termasuk item yang sengaja tidak diubah karena membutuhkan backend atau keputusan produk.

## Priorities

### P1 — akses dan identitas

- Skip link memindahkan fokus ke elemen `<main>` yang dapat difokuskan.
- Drawer/modal memiliki nama, deskripsi, fokus awal, pemulihan fokus, dan scroll lock yang konsisten.
- Kontrol ikon memiliki `aria-label`; toggle memiliki state yang diumumkan.
- Fallback visible untuk guard, recipient, dan actor tidak mengekspos UUID.
- Status detail insiden diawali dengan status saat ini, bukan transisi pertama.

### P2 — efisiensi dan kejelasan

- Formatter status, prioritas, dan action type menggunakan label manusiawi dengan fallback aman.
- Admin CRUD memiliki nama tabel, header scoped, nama aksi per baris, dan loading state saat refresh.
- Konfirmasi aksi destruktif menyebutkan identitas objek yang dipahami pengguna.
- Overview dan daftar insiden mengurangi duplikasi summary/action yang tidak memberi jalur baru.
- Map menyediakan nama aksesibel dan state terpilih untuk kontrol serta daftar bangunan.

### P3 — dokumentasi dan polish

- Bedakan empty state tanpa data dan hasil filter kosong pada halaman yang disentuh.
- Catat overflow/responsive risk yang diperbaiki atau ditunda.
- Buat laporan page-by-page dengan severity, bukti, perubahan, dan verifikasi.

## Architecture

Perubahan memakai helper display kecil yang murni dan komponen shared yang sudah ada. Tidak ada state management baru dan tidak ada dependency baru. Dialog tetap memakai `ModalDialog` dan `ConfirmDialog`, tetapi kontrak aksesibilitas dan body scroll behavior diseragamkan. Metadata navigasi tidak direstrukturisasi penuh pada tahap pertama; route drift dicatat sebagai item audit dan ditutup dengan test atau perubahan metadata yang berisiko rendah.

## Interaction decisions

- `#main-content` menjadi `<main tabindex="-1">` agar skip link dapat memindahkan fokus tanpa memasukkan konten biasa ke urutan tab.
- Sidebar mobile diperlakukan sebagai navigation drawer, bukan dialog modal semu. Backdrop tetap menutup drawer; fokus dibatasi ke drawer saat terbuka dan dikembalikan ke trigger saat tertutup.
- Dialog menggunakan `aria-labelledby` dan `aria-describedby` berdasarkan heading/subtitle/message yang terlihat.
- Tombol dengan ikon saja memiliki `aria-label`; `title` hanya menjadi pelengkap, bukan satu-satunya nama.
- Success notice memakai `role="status"`; error memakai `role="alert"`.
- Tabel admin tetap dapat di-scroll horizontal pada desktop/tablet, dengan pembungkus dan label yang jelas; tidak dilakukan redesign card besar tanpa bukti kebutuhan.

## Test strategy

Test sumber yang sudah ada akan diperluas dengan kontrak yang stabil:

- source-level assertions untuk skip link, semantic main, dialog labeling, icon labels, row-specific action names, dan loading states;
- helper unit tests untuk label status/prioritas/action dan fallback identity;
- incident tests untuk status initialization dan nama assignment/recipient;
- map tests untuk accessible names dan selected state;
- full dashboard `npm test` dan `npm run build` sebagai verifikasi akhir.

Jika browser runtime tersedia, lakukan smoke check keyboard pada shell, drawer, modal CRUD, map controls, incident list/detail, serta viewport desktop. Hasil runtime dicatat terpisah dari bukti test otomatis.

## Deliberate non-goals

- Tidak menambahkan filter insiden baru tanpa kebutuhan produk atau endpoint yang sudah tersedia.
- Tidak mengubah response backend untuk memaksa relasi nama.
- Tidak menghapus fitur laporan, PDF, polling, atau kontrol map hanya untuk mengurangi jumlah tombol.
- Tidak mengubah seluruh route registry menjadi sistem metadata baru pada audit pertama.

## Acceptance criteria

- Tidak ada visible primary label yang menampilkan UUID ketika nama yang diperlukan tersedia.
- Komponen shared yang disentuh memiliki kontrak keyboard/screen-reader yang eksplisit.
- Aksi utama insiden dan admin menyebutkan objek yang sedang diproses.
- Test dashboard dan build TypeScript/Vite lulus.
- Laporan akhir menyebutkan setiap route dashboard: temuan, perubahan, verifikasi, dan item tertunda.
