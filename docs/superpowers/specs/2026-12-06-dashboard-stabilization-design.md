# Dashboard Stabilization Design

## Intent

Menutup gap terverifikasi pada Vue supervisor dashboard tanpa memperluas scope ke FCM atau LiteRT. Tujuan utama adalah membuat workflow admin jujur, usable pada mobile, konsisten dalam error state, dan dapat diverifikasi dengan automated tests.

## Goals

- Memperbaiki mobile reflow, overflow tabel, dan target sentuh.
- Memperbaiki halaman Dokumen agar memakai data dan workflow dokumen yang benar.
- Menampilkan error dan success state pada semua aksi admin yang mengubah data.
- Memperbaiki active navigation, monitor copy, reporter relation, dan QR note.
- Menambah test untuk workflow dashboard dan ConfirmDialog.
- Menulis direction dan token dasar M3 Expressive tanpa mengklaim compliance penuh.
- Memperbarui progress ledger agar status plan dan kode konsisten.
- Menjaga no fake data, no secret leakage, supervisor-only mutation, dan no production mutation.

## Non-goals

- Tidak mengimplementasikan FCM delivery.
- Tidak menambahkan `tflite_flutter` atau model biometric.
- Tidak melakukan deploy, migrasi production, atau perubahan akun eksternal.
- Tidak mengubah kontrak backend yang sudah lulus kecuali field QR note yang dipilih untuk dihapus dari UI karena belum didukung backend.

## Anti-goals

- Tidak menyembunyikan error API.
- Tidak menambah placeholder yang terlihat seperti data nyata.
- Tidak mengklaim visual PASS tanpa browser evidence.
- Tidak mengganti dashboard dengan library UI baru.

## Approaches

### A. Stabilization lokal bertahap, dipilih

Perbaiki dashboard dan kontrak UI secara berurutan dengan test-first. Backend yang sudah ada dipakai apa adanya. FCM dan LiteRT tetap deferred. Pendekatan ini paling kecil risikonya dan dapat diverifikasi pada environment sekarang.

### B. Refactor dashboard total

Mengganti shell dan komponen dengan design system baru. Ditolak karena memperbesar regression surface, tidak diperlukan untuk gap yang ditemukan, dan menunda perbaikan workflow.

### C. Kerjakan FCM dan LiteRT bersamaan

Ditolak karena memerlukan provider FCM, konfigurasi eksternal, dan model `.tflite` tervalidasi yang belum tersedia.

## Design decisions

- Dashboard tetap Vue 3 + TypeScript + Vite + Vitest.
- Automated tests ditambah sebelum perubahan production code.
- Halaman Dokumen memakai endpoint dokumen yang benar; bila backend belum menyediakan list global yang aman, UI akan menampilkan dokumen melalui incident detail dan nav Dokumen akan dihapus sementara, bukan menampilkan data insiden dengan label salah.
- QR field `note` dihapus dari UI karena backend belum menyimpan field tersebut.
- Mobile layout memakai reflow pada content breakpoint, wrapper tabel yang eksplisit, dan target kontrol minimum 44px.
- Active nav memakai class Vue Router yang benar.
- Error state memakai pesan backend yang aman dan tidak memuat password, token, atau secret.
- `DESIGN.md` menetapkan draft direction: supervisor operations, calm utilitarian M3-inspired; ENERGY 1 / RHYTHM 1 / MOTION 1.
- Token CSS memakai semantic names untuk surface, text, primary, outline, radius, dan spacing. Nilai M3 Expressive yang dipakai akan disebut sebagai M3 token; keputusan layout lokal diberi label design decision.

## Verification

- Backend: `php artisan test --compact`, `./vendor/bin/pint --test`.
- Dashboard: `npm test`, `npm run build`.
- Mobile: `flutter test`, `flutter analyze`.
- Source checks untuk no em dash pada UI yang diedit, no console, no localStorage, no secret output.
- Browser visual/click-through hanya dinyatakan jika tooling tersedia dan evidence tersimpan.

## Remaining builder work

1. Buat test failing untuk setiap gap utama.
2. Implementasikan perbaikan minimal.
3. Jalankan suite penuh setelah setiap kelompok perubahan.
4. Perbarui plan checkbox dan buat ledger follow-up.
5. Laporkan residual risk, terutama FCM, LiteRT, dan visual browser evidence.
