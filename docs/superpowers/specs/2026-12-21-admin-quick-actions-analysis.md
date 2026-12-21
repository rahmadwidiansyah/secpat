# Analisis Quick Action Admin Dashboard

Tanggal: 2026-12-21

Tujuan: menemukan alur admin yang masih repetitif dan bisa dipersingkat dengan quick
action, lalu mengurutkan mana yang layak dikerjakan lebih dulu. Dokumen ini analisis,
bukan komitmen implementasi.

## Ringkasan

Alur yang paling repetitif saat ini bukan lagi input kode (sedang dikerjakan di desain
`2026-12-21-admin-quick-create-design.md`), melainkan:

1. Membuat jadwal satu per satu per tanggal/shift.
2. Memasukkan checkpoint ke rute satu per satu lewat dropdown.
3. Menambah ruangan satu per satu di direktori.
4. Menyiapkan zona untuk gedung baru sebelum checkpoint bisa dibuat.
5. Mengisi username dan nomor pegawai manual saat menambah petugas.

Beberapa alur sudah punya batch/quick action dan tidak perlu diulang: terbit QR batch +
ZIP, tugaskan banyak satpam ke satu jadwal (`bulkCreateAssignments`), aksi cepat di
detail insiden, dan filter cepat di audit log.

## Kandidat

### 1. Salin jadwal ke beberapa tanggal — Prioritas tinggi

**Sekarang.** `ScheduleAdmin.vue` membuat satu jadwal per `shift_id` + `duty_date`
(`startCreate`, `save`). Untuk pola jadwal mingguan, admin mengulang form yang sama
(setiap hari/shift), lalu menugaskan petugas lagi. Petugas bisa sudah dipilih banyak
sekaligus, tetapi jadwalnya tetap satu tanggal.

**Quick action.** Tombol "Salin ke tanggal…" pada jadwal yang sudah ada: pilih beberapa
tanggal (atau rentang + hari aktif, misal Senin–Jumat), salin shift, jam, toleransi,
catatan, dan opsional daftar petugas beserta rute penugasannya. Buat sebagai draft.

**Kenapa berharga.** Menghemat pengulangan terbesar di halaman jadwal; jadwal mingguan
jadi beberapa klik.

**Usaha.** Sedang. Panggil `POST /admin/schedules` per tanggal dengan `guard_user_ids`
yang sama; server sudah menolak penugasan bentrok per petugas. Tampilkan ringkasan
berhasil/gagal per tanggal, dan biarkan tanggal yang gagal tetap terpilih.

**Risiko.** Petugas bisa bentrok di jam yang sama → sudah divalidasi server, tampilkan
pesannya. Jangan menyalin status `published`; selalu draft.

### 2. Tambah banyak checkpoint ke rute — Prioritas tinggi

**Sekarang.** `RouteAdmin.vue` menambah checkpoint satu per satu lewat `<select>`
(`addCheckpoint`), padahal satu gedung bisa punya banyak ruangan/checkpoint. Mengurutkan
juga manual dengan tombol naik/turun.

**Quick action.** Di editor rute: filter gedung/lantai + tombol "Tambah semua yang belum
ada" (atau ceklis beberapa checkpoint sekaligus), lalu urutkan otomatis berdasarkan kode
checkpoint. Setelah itu admin tetap bisa menggeser urutan.

**Kenapa berharga.** Rute baru untuk gedung dengan 5–10 checkpoint tidak perlu klik
dropdown berulang kali.

**Usaha.** Sedang. Murni frontend: tambah banyak item ke `form.checkpoints` lalu
`resequence()`.

**Risiko.** Urutan otomatis mungkin bukan urutan patroli sebenarnya; tetap sediakan
tombol geser dan tandai bahwa urutan bisa diubah.

### 3. Tambah banyak ruangan sekaligus — Prioritas tinggi

**Sekarang.** `BuildingDirectoryAdmin.vue` punya form tambah ruangan per lantai, satu
ruangan per submit. Mengisi 5–10 ruangan berarti 5–10 kali submit dan reload.

**Quick action.** Form "Tambah banyak ruangan": textarea satu nama per baris (atau
beberapa baris nama + kode opsional), pratinjau kode otomatis per baris, lalu simpan
berurutan ke `POST /floors/{floor}/rooms` dengan ringkasan berhasil/gagal.

**Kenapa berharga.** Melengkapi kode ruangan otomatis yang sedang dikerjakan; data
sekarang punya 61 ruangan dan 24 lantai, jadi penambahan ruangan biasanya borongan.

**Usaha.** Sedang. Loop klien dengan pola ringkasan parsial yang sama seperti batch QR.

**Risiko.** Kode bentrok dalam satu batch → hitung kode unik terhadap daftar yang ada +
batch; tampilkan baris yang gagal tanpa membatalkan sisanya.

### 4. Buat zona dari lantai yang belum punya zona — Prioritas menengah

**Sekarang.** `ZoneAdmin.vue` membuat zona satu per satu. Checkpoint butuh `zone_id`;
gedung baru yang punya lantai tapi belum punya zona akan memblokir pembuatan checkpoint
(desain checkpoint otomatis meminta admin memilih zona manual bila tidak ada yang cocok).

**Quick action.** Di halaman Zona atau Direktori: "Buat zona untuk semua lantai yang
belum punya zona" pada gedung terpilih. Kode dan `floor_label` mengikuti aturan
`zoneCode`/nama lantai.

**Kenapa berharga.** Menghilangkan langkah persiapan manual sebelum batch checkpoint.

**Usaha.** Kecil–sedang. Frontend bisa membandingkan daftar lantai gedung dengan zona
yang ada, lalu memanggil `POST /admin/zones` per lantai yang belum tercakup.

**Risiko.** Zona yang sudah ada tapi `floor_label`-nya beda penulisan bisa dianggap belum
ada; pencocokan harus memakai aturan yang sama dengan `zoneForRoom`.

### 5. Username & nomor pegawai otomatis untuk petugas — Prioritas menengah

**Sekarang.** `GuardAdmin.vue` mewajibkan `name`, `username`, dan `employee_number`
diketik manual (`save` menolak jika kosong).

**Quick action.** Username diusulkan dari nama (slug, sufiks angka bila bentrok) dan
nomor pegawai dari pola berurutan (`PGW-<tahun>-<urut>`), keduanya tetap bisa diedit.
Tombol "Buat ulang" seperti form kode lain.

**Kenapa berharga.** Menambah beberapa petugas baru jadi lebih cepat dan konsisten.

**Usaha.** Kecil. Bisa memakai `slugifyCode`/`uniqueCode` yang sama.

**Risiko.** Kebijakan username/nomor pegawai mungkin sudah ditentukan organisasi; karena
itu tetap editable, bukan dikunci.

### 6. Terbitkan semua draf jadwal pada tanggal terpilih — Prioritas menengah

**Sekarang.** `ScheduleAdmin.vue` menerbitkan jadwal satu per satu lewat
`publish(schedule)` dan dialog konfirmasi per jadwal.

**Quick action.** Di panel hari terpilih: "Terbitkan semua draf (N)" dengan satu dialog
konfirmasi dan ringkasan berhasil/gagal.

**Kenapa berharga.** Setelah jadwal mingguan dibuat/diduplikat, penerbitan tidak perlu
satu per satu.

**Usaha.** Kecil. Loop klien ke endpoint publish yang ada.

**Risiko.** Aksi massal yang mengubah status; wajib satu konfirmasi yang menyebut jumlah
jadwal dan tanggalnya.

### 7. Pilih otomatis QR yang belum punya QR / kedaluwarsa — Prioritas menengah

**Sekarang.** Halaman QR sudah punya ceklis dan terbit batch. Yang belum: filter cepat
untuk memilih checkpoint yang belum punya QR aktif.

**Quick action.** Tombol "Pilih yang belum punya QR" dan "Pilih yang kedaluwarsa" di
header ceklis, memakai data `/admin/qr-codes/active` yang sudah dimuat. "Belum punya QR"
masuk lingkup desain quick-create saat ini; "kedaluwarsa" bisa menyusul.

**Usaha.** Kecil.

### 8. Duplikat rute — Prioritas rendah

**Sekarang.** Tidak ada cara menyalin rute beserta checkpoint dan pengaturannya.

**Quick action.** "Duplikat rute" membuat rute draft baru dengan daftar checkpoint sama,
lalu admin menyesuaikan nama/kode.

**Usaha.** Sedang. Perlu endpoint atau payload create dengan daftar checkpoint yang sudah
ada; `RouteController@store` sudah menerima `checkpoints`.

### 9. Bulk ubah checkpoint (foto wajib / selfie / aktif) — Prioritas rendah

**Sekarang.** Pengaturan per checkpoint diubah lewat edit satu per satu.

**Quick action.** Ceklis beberapa checkpoint lalu aksi "Wajib foto: on/off", "Selfie:
on/off", "Aktif/Nonaktif".

**Usaha.** Sedang. Memanggil `PATCH /admin/checkpoints/{id}` per item; perlu kehati-hatian
karena update checkpoint mengganti checklist item jika dikirim. Kirim payload minimal.

### 10. Template shift umum — Prioritas rendah

**Sekarang.** Shift dibuat manual satu per satu (kode sekarang akan otomatis).

**Quick action.** Tombol "Buat shift standar" (Pagi 06–14, Siang 14–22, Malam 22–06)
yang membuat shift yang belum ada.

**Usaha.** Kecil, tetapi asumsinya kuat tentang jam kerja organisasi. Sebaiknya tidak
dibuat tanpa konfirmasi pola jam dari pengguna.

## Rekomendasi urutan

1. **Salin jadwal ke beberapa tanggal** — pengulangan paling sering dan paling terasa.
2. **Tambah banyak checkpoint ke rute** — melengkapi percepatan checkpoint.
3. **Tambah banyak ruangan sekaligus** — melengkapi kode ruangan otomatis.
4. **Buat zona dari lantai** — membuka jalan batch checkpoint untuk gedung baru.
5. **Username & nomor pegawai otomatis** — cepat dikerjakan dengan library kode yang sama.

## Pola yang harus dijaga untuk semua quick action

- Kegagalan satu item tidak membatalkan item lain; kumpulkan dan tampilkan ringkasan
  berhasil/gagal per item.
- Aksi yang mengubah status massal (terbitkan jadwal, nonaktifkan) wajib satu dialog
  konfirmasi yang menyebut jumlah dan cakupannya.
- Jangan menambah endpoint bulk baru kalau loop klien ke endpoint yang ada sudah cukup
  dan audit per item tetap tercatat.
- Item yang gagal tetap terceklis agar bisa langsung dicoba lagi.
- Kode otomatis selalu dihitung terhadap data yang sudah ada + item dalam batch yang sama.
