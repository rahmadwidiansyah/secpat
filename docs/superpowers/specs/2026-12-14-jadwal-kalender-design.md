# Redesain Jadwal: Kalender Bulanan — Desain Singkat

## Intent
Halaman Jadwal dashboard (sebelumnya daftar tabel) diganti kalender bulanan: operator melihat kepadatan jadwal per tanggal sekilas, klik tanggal untuk melihat jadwal aktifnya, dan menambah jadwal pada tanggal itu lewat tombol +.

## Keputusan yang disetujui
- Kalender **menggantikan** daftar tabel sepenuhnya (bukan toggle tampilan).
- Klik tanggal → panel detail tanggal terpilih berisi jadwal aktif tanggal itu + tombol **+ Tambah jadwal** yang membuka form yang sama seperti sekarang dengan tanggal terisi otomatis.
- Kemampuan lama dipertahankan di panel: terbitkan, batalkan, ubah, hapus permanen, dan expand penugasan per jadwal.

## Model data (tidak berubah)
- `PatrolSchedule`: satu jadwal per `duty_date` + shift + jam + status (draft/published/cancelled/completed), dengan assignments (satpam + rute) menempel.
- API `GET /admin/schedules?from&to&per_page` sudah mendukung rentang tanggal; kalender memuat rentang grid bulan yang tampil.
- Halaman AssignmentAdmin tidak berubah.

## Tampilan
- Header bulan: tombol bulan sebelumnya/berikutnya, judul bulan-tahun Bahasa Indonesia, tombol "Hari ini".
- Grid Senin–Minggu, tanggal bulan tetangga tampil redup, hari ini ber-ring, tanggal terpilih aktif; sel berisi titik berwarna per status jadwal + jumlah jadwal.
- Panel kanan (bawah pada layar sempit): judul tanggal panjang Bahasa Indonesia, daftar jadwal (shift, jam, label status terbit/draft/batal/selesai, jumlah satpam, expand penugasan, aksi), keadaan kosong dengan ajakan menambah.
- Semua salinan pengguna Bahasa Indonesia; label status lama yang berbahasa Inggris ("Published") ikut diganti "Terbit".

## Batas luar cakupan
- Tidak ada perubahan API/server, model data, atau halaman AssignmentAdmin.
- Tidak ada drag-and-drop penjadwalan.
