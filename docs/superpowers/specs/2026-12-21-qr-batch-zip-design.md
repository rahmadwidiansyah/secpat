# QR Batch Terbit & Unduh ZIP

Tanggal: 2026-12-21

## Intent

Admin (supervisor) harus memperbarui dan mencetak QR untuk banyak checkpoint, tetapi
halaman QR sekarang hanya melayani satu checkpoint per aksi. Yang diinginkan: centang
semua atau sebagian checkpoint lalu terbitkan versi QR baru sekaligus, dan unduh semua
QR yang sedang aktif sebagai satu ZIP berisi PNG kartu siap cetak (kode, nama, QR,
versi, tanggal terbit).

## Goals

- Daftar checkpoint dengan ceklis, tombol "pilih semua", satu input masa berlaku dan
  tenggang untuk seluruh batch, tombol terbit batch, dan ringkasan berhasil/gagal.
- Tombol unduh yang menghasilkan ZIP berisi satu PNG per QR aktif, tampilannya sama
  dengan kartu pratinjau cetak yang sudah ada.
- Tetap memakai alur terbit/rotasi dan audit yang ada: versi baru men-supersede QR
  aktif lama dengan masa tenggang.
- Hanya supervisor yang bisa mengakses.

## Non-goals

- PDF, manifest JSON di dalam ZIP, QR yang sudah non-aktif, atau batch pencabutan.
- Endpoint batch terbit di server: frontend memanggil endpoint terbit yang sudah ada
  per checkpoint terpilih.

## Approaches

- **A. ZIP di browser (dipilih).** Satu endpoint server untuk daftar QR aktif; kartu
  PNG dirender di kanvas browser lalu di-zip dengan `jszip`. Desain kartu hanya ada di
  satu tempat, server tetap kecil, tidak perlu library QR/GD di PHP.
- **B. Semua di server.** Endpoint mengembalikan ZIP langsung. Lebih berat dan desain
  kartu harus ditulis ulang di PHP.
- **C. Tanpa endpoint baru.** Frontend mengambil histori tiap checkpoint satu per satu.
  Paling lambat dan rawan gagal untuk 20+ checkpoint.

## Design

### Backend

- `GET /api/v1/admin/qr-codes/active` di `QrCodeController@active`
  (`role:supervisor`). Mengembalikan semua `CheckpointQrCode` berstatus `active`
  beserta checkpoint-nya, urut kode checkpoint lalu versi:
  `{data: [{id, checkpoint_id, checkpoint_code, checkpoint_name, version, key_id,
  status, activated_at, expires_at, grace_until, qr}]}`, dengan `qr` adalah string
  payload tertandatangani (`payloadString`). Public key tetap terpisah dan private key
  tidak pernah dikirim.
- Tanpa migrasi database.

### Frontend

- `QrCodeAdmin.vue`:
  - Daftar checkpoint aktif dari `/admin/checkpoints` dengan checkbox per baris dan
    "pilih semua".
  - Input masa berlaku/tenggang bersama; tombol "Terbitkan QR untuk N checkpoint".
  - Terbit dijalankan berurutan memakai endpoint yang ada, kumpulkan hasil, tampilkan
    ringkasan berhasil/gagal per checkpoint, lalu muat ulang daftar aktif.
  - Klik satu checkpoint tetap memuat histori dan unduhan per QR seperti sekarang.
  - Tombol "Unduh QR aktif (ZIP)".
- `lib/qr.ts`:
  - `qrCardPng(meta, qrDataUrl): Promise<Blob>` merender kartu putih 1024 px dengan
    kode, nama, QR resolusi tinggi, dan footer `Versi N · Diterbitkan ...`.
  - `activeQrFileName(code, version)` untuk nama file yang aman.
  - `zipQrCards(entries, deps)` dengan `render` dan `zip` yang bisa diinjeksi agar
    bisa diuji tanpa kanvas.
- Dependency baru: `jszip`.

### Tes

- Feature test backend: hanya QR aktif yang muncul, berisi `qr` + metadata cetak,
  tidak berisi private key, dan guard ditolak 403.
- Unit test frontend: sanitasi nama file dan `zipQrCards` dengan renderer/zip palsu
  (jumlah file, nama, isi).
- Verifikasi manual halaman QR: ceklis sebagian, terbit batch, unduh ZIP, buka isi ZIP.

## Constraints

- Jangan pernah mengekspos private key.
- Jangan commit `.env`, key, atau artefak build.
- Kegagalan satu checkpoint tidak membatalkan checkpoint lain.
- Perilaku terbit satu checkpoint yang sudah ada tidak boleh berubah.

## Yang diserahkan ke builder

- Ukuran kartu dan font persis.
- Copy teks tombol dan status.
