# Analisis dan Rekomendasi Pengembangan Peta Gedung Bertingkat SecPat

**Tanggal analisis:** 12 Desember 2026  
**Proyek:** SecPat — Security Patrol, TVRI Stasiun Jawa Tengah  
**Fokus:** Pengembangan peta kompleks menjadi direktori spasial gedung bertingkat hingga tingkat lantai dan ruangan, dengan detail arsitektur dinding, pintu, dan jendela.

---

## 1. Tujuan dokumen

Dokumen ini menilai fondasi peta SecPat berdasarkan dua prototipe antarmuka HTML, dua berkas ERD, dan laporan status proyek yang diberikan. Dokumen juga menyusun rekomendasi fitur, pengembangan model data, pengalaman pengguna, integrasi dengan alur patroli, dan tahapan implementasi.

**Batasan analisis:**

- `secpat-dekstop-2.html` dan `secpat.html` diperlakukan sebagai referensi desain dan interaksi, bukan sumber kebenaran data produksi.
- Array JavaScript dan data contoh yang tertanam di prototipe tidak boleh langsung dianggap sebagai state aplikasi yang sebenarnya. Laporan proyek menyebut aplikasi telah memiliki state, API, database, dan mekanisme sinkronisasi tersendiri.
- ERD yang diberikan digunakan untuk membaca struktur relasi yang terdokumentasi. Detail nullable, constraint, index, migration, model ORM, dan kontrak API tetap perlu diverifikasi terhadap source code sebelum implementasi.
- Rekomendasi ini bersifat additive dan menjaga fitur SecPat yang sudah ada. Tidak ada rekomendasi untuk mengganti state management atau membangun ulang aplikasi dari awal.

## 2. Ringkasan eksekutif

SecPat sudah mempunyai fondasi peta kompleks yang berguna untuk operasional patroli. Dashboard menampilkan peta kompleks dengan objek gedung, checkpoint, temuan, dan insiden. Aplikasi mobile juga menggunakan pendekatan map-first sehingga peta menjadi pusat orientasi satpam.

Namun, model spasial saat ini masih berorientasi pada **kompleks, gedung, zona, dan checkpoint**. Belum terlihat entitas database khusus untuk **lantai, ruangan, geometri dinding, pintu, jendela, atau hubungan akses antar-ruangan**. Akibatnya, sistem dapat menunjukkan lokasi secara umum pada tingkat kompleks atau gedung, tetapi belum memiliki struktur data yang cukup untuk menjawab secara konsisten pertanyaan seperti:

- Ruang Tata Usaha berada di gedung dan lantai berapa?
- Apa saja ruangan di lantai dua Gedung GPO?
- Ruang apa yang berada di sebelah Ruang Tata Usaha?
- Pintu mana yang menghubungkan dua ruangan?
- Checkpoint ini berada di dalam ruangan mana?

**Rekomendasi utama:** kembangkan domain spasial SecPat secara bertahap dengan menambahkan entitas `building_floors`, `building_rooms`, geometri arsitektur, dan konektivitas ruangan. Pertahankan `buildings`, `zones`, `checkpoints`, `incidents`, serta alur patroli yang telah ada. Jangan mengubah `zones` menjadi tabel lantai atau ruangan.

Peta kompleks, peta interior, dan data patroli sebaiknya menggunakan ID yang sama dari backend. Desktop dapat menjadi tempat pengelolaan dan pemeriksaan detail spasial, sedangkan mobile cukup menampilkan bentuk yang lebih ringan untuk kebutuhan orientasi, checkpoint, dan pelaporan.

## 3. Sumber yang ditelaah

| Sumber | Peran dalam analisis | Catatan |
|---|---|---|
| `secpat-dekstop-2.html` | Referensi peta dan dashboard supervisor | Memiliki peta kompleks, kontrol peta, interaksi objek, serta halaman master data. |
| `secpat.html` | Referensi peta aplikasi satpam | Menunjukkan interaksi map-first di layar mobile, checkpoint, insiden, dan panel inspeksi objek. |
| `secpat-erd.mmd` | ERD utama | Menunjukkan tabel operasional dan relasi spasial yang tersedia saat ini. |
| `secpat-keys-erd.mmd` | Ringkasan primary key dan foreign key | Membantu memeriksa identitas dan arah relasi tabel. |
| Laporan status SecPat per 12 Desember 2026 | Konteks implementasi aktual | Menjelaskan stack, jumlah tabel, fitur yang sudah berjalan, status peta, sinkronisasi, serta risiko proyek. |

## 4. Temuan dari prototipe antarmuka

### 4.1 Dashboard desktop

Prototipe desktop sudah menyediakan fondasi interaksi berikut:

- Peta kompleks TVRI Jateng pada halaman Overview dan Detail Patroli.
- Kontrol tampilan 2D/3D, rotasi, zoom, reset kamera, sembunyikan/tampilkan legenda, dan fullscreen.
- Layer checkpoint, temuan, serta insiden.
- Hover dan klik objek untuk menampilkan informasi.
- Klik checkpoint untuk membuka dokumentasi media terkait.
- Klik gedung untuk membuka modal informasi gedung dan checkpoint yang dianggap berada di sekitarnya.
- Master data terpisah untuk Gedung, Zona, dan Checkpoint.

Pada prototipe, klik gedung saat ini membuka informasi umum dan daftar checkpoint yang ditemukan melalui kedekatan koordinat demo. Belum ada alur drill-down dari gedung menuju daftar lantai, kemudian daftar ruangan, kemudian detail ruangan.

**Catatan teknis penting:** bagian yang diberi nama `render3DMap` menggunakan elemen `canvas` dengan konteks 2D dan fungsi proyeksi koordinat untuk menggambar sisi serta atap bangunan. Ini menghasilkan tampilan isometrik/pseudo-3D yang menarik, tetapi bukan model geometri 3D yang dapat diedit seperti scene graph Three.js atau model BIM.

Untuk peta kompleks dengan bentuk sederhana, pendekatan Canvas ini dapat dipertahankan. Untuk visualisasi interior bertingkat dan dinding yang benar-benar memiliki bukaan pintu/jendela, SecPat memerlukan model geometri atau renderer yang lebih sesuai. Perubahan renderer tidak harus menjadi tahap pertama.

### 4.2 Aplikasi mobile

Prototipe mobile memiliki pendekatan map-first yang sesuai dengan kebutuhan satpam:

- Peta dapat digerakkan dengan sentuhan dan memiliki kontrol zoom serta sudut tampilan.
- Checkpoint, insiden, posisi petugas, dan objek gedung tampil pada satu peta.
- Tap pada checkpoint dapat mengarah ke alur scan.
- Tap pada insiden dapat membuka detail insiden.
- Tap pada gedung saat ini hanya menampilkan nama dan deskripsi singkat dalam inspector.
- Ada tab Peta Patroli dan Daftar Tugas, serta indikator checkpoint berikutnya.

Belum ada pemilih lantai, daftar ruangan, atau detail interior pada interaksi gedung. Ini bukan masalah untuk fungsi patroli saat ini, tetapi menjadi area pengembangan jika satpam perlu menemukan lokasi hingga tingkat ruangan.

### 4.3 Konsistensi data pada prototipe

Data contoh desktop dan mobile tidak identik: prototipe desktop memiliki 14 entri objek dalam array peta kompleks, sedangkan prototipe mobile memiliki 7 entri objek demonstrasi. Sebagian objek peta juga merupakan area terbuka atau fasilitas, misalnya parkir dan lapangan, bukan gedung tertutup.

Hal ini wajar untuk prototipe, tetapi implementasi produksi harus menghindari duplikasi daftar gedung/objek pada dua aplikasi. Dashboard dan mobile perlu membaca sumber data backend yang sama, lalu menyesuaikan cara visualisasinya.

**Saran:** bedakan secara eksplisit jenis objek peta, misalnya:

- `building`: bangunan tertutup yang mempunyai lantai dan ruangan.
- `tower`: struktur vertikal/utilitas.
- `outdoor_area`: lapangan, taman, atau area terbuka.
- `parking_area`: area parkir.
- `road_or_path`: jalan dan jalur penghubung.
- `gate_or_post`: gerbang atau pos penjagaan.

Dengan klasifikasi ini, angka jumlah gedung tidak tercampur dengan jumlah area parkir, lapangan, atau fasilitas luar ruang.

## 5. Kondisi model data saat ini

### 5.1 Entitas spasial yang sudah tersedia

Berdasarkan ERD utama, tabel yang paling relevan adalah:

| Tabel | Atribut yang terlihat pada ERD | Fungsi saat ini |
|---|---|---|
| `buildings` | `id`, `code`, `name`, `description`, `is_active`, timestamp | Master gedung/bangunan. |
| `zones` | `id`, `building_id`, `code`, `name`, `floor_label`, `description`, `is_active`, timestamp | Pengelompokan zona yang terhubung ke gedung. |
| `checkpoints` | `id`, `zone_id`, `code`, `name`, `location_description`, `latitude`, `longitude`, `gps_radius_m`, `gps_required`, konfigurasi foto/selfie/checklist, status | Titik pemeriksaan patroli. |
| `incidents` | `building_id`, `zone_id`, `checkpoint_id`, koordinat GPS, kategori, prioritas, status, dan waktu | Laporan insiden dengan lokasi pada tingkat gedung/zona/checkpoint atau koordinat. |
| `patrol_session_checkpoints` | snapshot kode/nama checkpoint, `zone_name_snapshot`, `building_name_snapshot`, urutan dan status | Menjaga konteks lokasi pada sesi patroli. |
| `media_assets` | koordinat, akurasi GPS, waktu pengambilan, metadata file | Menyimpan media bukti patroli/insiden beserta metadata lokasinya. |
| `audit_logs` | actor, action, subject, before/after values, waktu | Mendukung audit perubahan data. |

### 5.2 Batasan penting dari ERD

1. **`buildings` belum menyimpan struktur bangunan.** Tidak tampak atribut jumlah lantai, bentuk tapak, tinggi, koordinat lokal, atau model 3D pada tabel tersebut.
2. **Belum ada tabel lantai.** `zones.floor_label` hanya sebuah label teks pada zona, bukan entitas lantai dengan ID, elevasi, denah, dan relasi ke ruangan.
3. **Relasi `zones` ke `buildings` ditandai unik.** ERD menunjukkan `zones.building_id` sebagai `UK, FK` dan relasi `buildings ||--o| zones`. Ini berarti bentuk skema yang terdokumentasi saat ini mengizinkan paling banyak satu zona untuk satu gedung. Perlu verifikasi migration/index aktual sebelum menyimpulkan constraint produksi, tetapi ERD tidak menunjukkan pola banyak-zona-per-gedung.
4. **Belum ada entitas ruangan.** Tidak terlihat tabel seperti `rooms` atau `building_rooms`.
5. **Belum ada geometri interior.** Tidak terlihat penyimpanan polygon ruangan, segmen dinding, bukaan pintu/jendela, atau koordinat lokal pada lantai.
6. **Checkpoint masih berorientasi GPS dan zona.** Ini sesuai untuk titik patroli di area kompleks, tetapi belum cukup untuk identifikasi lokasi indoor hingga ruang tertentu.
7. **Insiden sudah mempunyai relasi lokasi yang berguna.** `building_id`, `zone_id`, `checkpoint_id`, serta koordinat dapat dipertahankan saat lokasi ruangan ditambahkan.
8. **Snapshot lokasi patroli sudah menjadi pola yang baik.** `building_name_snapshot` dan `zone_name_snapshot` menunjukkan bahwa sistem mempertahankan nama lokasi pada saat sesi dibuat. Jika lantai dan ruangan ditambahkan, snapshot lokasi tersebut perlu diperluas agar laporan lama tidak berubah ketika master data diperbarui.

### 5.3 Dampak terhadap kebutuhan baru

Model data saat ini sudah cukup untuk peta kompleks, penempatan checkpoint berbasis GPS, dan pelaporan insiden pada tingkat area. Namun belum cukup untuk:

- Menghitung jumlah lantai dan ruangan secara akurat.
- Menampilkan direktori semua ruang per lantai.
- Menandai posisi ruangan dalam denah 2D/3D.
- Menggambar dinding dan bukaan pintu/jendela dari data terstruktur.
- Mengetahui hubungan antar-ruangan secara eksplisit.
- Menempatkan checkpoint atau insiden di dalam ruangan.
- Menjawab pertanyaan AI tentang ruang yang bersebelahan atau rute indoor tanpa data tambahan.

## 6. Rekomendasi konsep produk

Kembangkan peta SecPat menjadi **Campus Map + Building Directory + Floor Viewer**. Jangan langsung menjadikan tahap pertama sebagai BIM authoring tool penuh.

### 6.1 Hirarki navigasi

```text
Kompleks TVRI Jawa Tengah
├── Area / Fitur Luar Ruang
│   ├── Gerbang dan Pos Satpam
│   ├── Jalan dan Jalur Penghubung
│   ├── Parkir
│   └── Lapangan / Area Terbuka
│
└── Gedung
    ├── Lantai Dasar
    │   ├── Ruang Tata Usaha
    │   ├── Ruang Rapat
    │   └── Koridor
    ├── Lantai 2
    │   ├── Ruang A
    │   └── Ruang B
    └── Lantai 3
        └── Ruang C
```

Hirarki ini memisahkan kompleks luar ruang dari struktur interior gedung. Tidak semua objek yang muncul di peta kompleks harus memiliki lantai atau ruangan.

### 6.2 Detail halaman gedung

Ketika pengguna memilih gedung pada peta kompleks, tampilkan halaman atau panel detail yang memuat:

- Nama dan kode gedung.
- Fungsi/jenis gedung.
- Deskripsi singkat.
- Jumlah lantai (dihitung dari data lantai aktif).
- Jumlah ruangan (dihitung dari data ruangan aktif).
- Denah tapak atau footprint gedung.
- Daftar lantai.
- Status kelengkapan pemetaan, misalnya belum dipetakan, draft, perlu verifikasi, atau terverifikasi.
- Tombol untuk membuka detail lantai.

Jumlah lantai dan jumlah ruangan sebaiknya dihitung dari tabel anak, bukan menjadi angka yang harus diubah manual setiap kali ruangan ditambah atau dihapus.

### 6.3 Detail halaman lantai

Halaman lantai menjadi pusat visualisasi interior. Informasi yang ditampilkan:

- Nama/nomor lantai dan ketinggiannya.
- Denah 2D.
- Tampilan 3D lantai terpilih.
- Daftar ruangan pada lantai tersebut.
- Label pintu, jendela, dan dinding jika layer arsitektur diaktifkan.
- Indikator checkpoint dan insiden yang berada di lantai itu.
- Kontrol lantai sebelumnya/berikutnya.
- Mode isolasi lantai atau tampilan seluruh gedung.

### 6.4 Detail ruangan

Panel detail ruangan sebaiknya memuat:

- Kode dan nama ruang.
- Gedung dan lantai.
- Fungsi atau kategori ruangan.
- Luas dan dimensi jika sudah diukur.
- Deskripsi/alias nama yang sering digunakan.
- Ruang yang berbatasan atau terhubung.
- Pintu akses yang menghubungkan ruang.
- Checkpoint yang ditempatkan di ruang tersebut.
- Insiden atau riwayat patroli terkait ruang tersebut, sesuai hak akses pengguna.
- Status validasi data dan sumber pengukuran.

Jangan menampilkan data yang belum diverifikasi seolah-olah merupakan ukuran bangunan aktual. Berikan label seperti `estimasi`, `hasil pengukuran`, atau `terverifikasi`.

## 7. Rekomendasi pengembangan database

### 7.1 Prinsip migrasi

- Pertahankan `buildings`, `zones`, `checkpoints`, dan relasi operasional yang sudah digunakan.
- Pertahankan ID gedung yang sudah ada. Jangan membuat daftar gedung kedua khusus untuk peta interior.
- Jangan mengubah `zones` menjadi tabel lantai. Zona patroli dan lantai gedung adalah dua konsep yang berbeda.
- Tambahkan entitas interior sebagai lapisan baru.
- Lakukan migration secara additive, lalu isi data secara bertahap.
- Periksa migration dan model Laravel yang sebenarnya sebelum membuat perubahan constraint, terutama unique constraint pada `zones.building_id`.

### 7.2 Tabel yang direkomendasikan

#### `building_floors`

Mewakili lantai fisik pada satu gedung.

| Kolom konseptual | Keterangan |
|---|---|
| `id` | UUID lantai. |
| `building_id` | FK ke `buildings.id`. |
| `floor_code` | Kode lantai, unik dalam satu gedung. |
| `floor_number` | Nomor urut lantai; perlu aturan untuk basement/ground floor. |
| `name` | Nama tampilan, misalnya Lantai Dasar atau Lantai 2. |
| `elevation_m` | Elevasi lantai terhadap titik referensi gedung. |
| `floor_height_m` | Tinggi antar-lantai atau tinggi ruang lantai sesuai definisi yang disepakati. |
| `description` | Keterangan. |
| `is_active` | Status. |
| `verification_status` | Status pemetaan/pengukuran. |
| timestamps | Waktu pembuatan dan perubahan. |

Constraint yang disarankan: kombinasi `building_id + floor_code` unik. Definisi `floor_number` harus mendukung basement dan lantai dasar tanpa memaksakan semua lantai bernilai positif.

#### `building_rooms`

Mewakili ruang atau area interior pada suatu lantai.

| Kolom konseptual | Keterangan |
|---|---|
| `id` | UUID ruangan. |
| `floor_id` | FK ke `building_floors.id`. |
| `room_code` | Kode ruangan, unik dalam satu lantai. |
| `name` | Nama resmi ruangan. |
| `aliases` | Nama alternatif, misalnya `Ruang TU` dan `Tata Usaha`. |
| `room_type` | Kategori, misalnya kantor, rapat, studio, koridor, gudang, toilet. |
| `function_description` | Fungsi ruangan. |
| `length_m`, `width_m`, `height_m` | Dimensi bila diketahui. |
| `area_m2` | Luas, dihitung atau disimpan dengan sumber pengukuran yang jelas. |
| `center_x`, `center_y` | Titik pusat dalam koordinat lokal lantai. |
| `boundary` | Polygon batas ruangan. |
| `is_restricted` | Penanda akses terbatas bila dibutuhkan. |
| `verification_status` | Draft, perlu verifikasi, atau terverifikasi. |
| `is_active` | Status. |
| timestamps | Waktu pembuatan dan perubahan. |

Constraint yang disarankan: `UNIQUE(floor_id, room_code)`. Untuk versi awal, tidak semua atribut dimensi perlu wajib diisi; data yang belum disurvei dapat tetap dicatat sebagai belum lengkap.

#### `building_walls`

Mewakili segmen dinding pada lantai. Dinding sebaiknya tidak wajib dimiliki satu ruangan saja karena satu dinding dapat menjadi batas bersama dua ruangan.

| Kolom konseptual | Keterangan |
|---|---|
| `id` | UUID dinding. |
| `floor_id` | FK ke lantai. |
| `wall_code` | Kode dinding. |
| `start_x`, `start_y` | Titik awal dalam koordinat lokal lantai. |
| `end_x`, `end_y` | Titik akhir. |
| `height_m` | Tinggi dinding. |
| `thickness_m` | Ketebalan dinding. |
| `wall_type` | Dinding luar/dalam atau klasifikasi lain. |
| `material` | Material jika diketahui. |
| `is_active` | Status. |

#### `wall_openings`

Mewakili bukaan pada dinding, seperti pintu dan jendela. Satu tabel dengan tipe bukaan dapat mengurangi duplikasi atribut yang sama.

| Kolom konseptual | Keterangan |
|---|---|
| `id` | UUID bukaan. |
| `wall_id` | FK ke `building_walls.id`. |
| `opening_code` | Kode bukaan. |
| `opening_type` | `door` atau `window`. |
| `offset_from_wall_start_m` | Jarak bukaan dari awal dinding. |
| `width_m` | Lebar bukaan. |
| `height_m` | Tinggi bukaan. |
| `sill_height_m` | Tinggi ambang jendela dari lantai, jika tipe window. |
| `opening_direction` | Arah bukaan untuk pintu, bila relevan. |
| `is_active` | Status. |

Validasi harus memastikan bukaan tidak melebihi panjang dinding dan tinggi/posisinya tidak keluar dari batas lantai. Detail seperti jenis kusen atau material dapat ditambahkan jika kelak diperlukan, tetapi bukan prioritas untuk peta patroli.

#### `room_connections` (fitur lanjutan)

Menyimpan koneksi navigasi antar-ruangan. Informasi ini tidak bisa selalu disimpulkan hanya dari bentuk polygon.

| Kolom konseptual | Keterangan |
|---|---|
| `id` | UUID koneksi. |
| `from_room_id` | Ruang asal. |
| `to_room_id` | Ruang tujuan. |
| `connection_type` | Pintu, koridor, tangga, lift, atau penghubung lain. |
| `door_opening_id` | Bukaan pintu yang menjadi akses, bila ada. |
| `distance_m` | Estimasi jarak lintasan, bukan jarak garis lurus. |
| `is_bidirectional` | Apakah bisa dilalui dua arah. |
| `is_accessible` | Apakah jalur dapat digunakan sesuai kebijakan akses. |
| `is_active` | Status. |

Untuk tahap awal, tabel ini bisa ditunda sampai sistem benar-benar membutuhkan navigasi indoor. Jangan mengklaim fitur rute antar-ruang sudah tersedia hanya dari data dinding dan jendela.

#### `building_model_assets` (opsional tetapi berguna)

Mencatat file denah atau model 3D yang disimpan di object storage/MinIO. Jangan mencampur file model bangunan dengan media bukti patroli jika siklus hidup dan metadata keduanya berbeda.

| Kolom konseptual | Keterangan |
|---|---|
| `id` | UUID aset model. |
| `building_id` / `floor_id` | Cakupan model. |
| `asset_type` | Denah 2D, GLB/GLTF, IFC, atau referensi lain. |
| `storage_key` | Key file di MinIO. |
| `version` | Versi model. |
| `checksum` | Pemeriksaan integritas file. |
| `coordinate_reference` | Referensi sistem koordinat. |
| `status` | Draft/published/archived. |
| `created_by_user_id` | Pembuat/pengunggah. |
| timestamps | Waktu pembuatan dan perubahan. |

### 7.3 Relasi konseptual yang disarankan

```mermaid
erDiagram
    BUILDINGS ||--o{ BUILDING_FLOORS : contains
    BUILDING_FLOORS ||--o{ BUILDING_ROOMS : contains
    BUILDING_FLOORS ||--o{ BUILDING_WALLS : contains
    BUILDING_WALLS ||--o{ WALL_OPENINGS : has
    BUILDING_ROOMS ||--o{ ROOM_CONNECTIONS : connects
    BUILDING_ROOMS ||--o{ CHECKPOINTS : optional_room_id
    BUILDING_ROOMS ||--o{ INCIDENTS : optional_room_id
    BUILDINGS ||--o{ ZONES : operational_grouping_existing
    ZONES ||--o{ CHECKPOINTS : contains_existing

    BUILDINGS {
        uuid id PK
        varchar code UK
        varchar name
    }
    BUILDING_FLOORS {
        uuid id PK
        uuid building_id FK
        varchar floor_code
        int floor_number
    }
    BUILDING_ROOMS {
        uuid id PK
        uuid floor_id FK
        varchar room_code
        varchar name
        jsonb aliases
    }
    BUILDING_WALLS {
        uuid id PK
        uuid floor_id FK
        varchar wall_code
        jsonb geometry
    }
    WALL_OPENINGS {
        uuid id PK
        uuid wall_id FK
        varchar opening_type
        numeric width_m
        numeric height_m
    }
    ROOM_CONNECTIONS {
        uuid id PK
        uuid from_room_id FK
        uuid to_room_id FK
        varchar connection_type
    }
    CHECKPOINTS {
        uuid id PK
        uuid zone_id FK
        uuid room_id FK
        varchar code
    }
    INCIDENTS {
        uuid id PK
        uuid building_id FK
        uuid zone_id FK
        uuid room_id FK
    }
```

Diagram di atas adalah konsep domain baru, bukan ERD migration final. `room_id` pada checkpoint dan insiden merupakan relasi opsional yang direkomendasikan untuk lokasi indoor. Checkpoint dan insiden outdoor tetap dapat menggunakan relasi gedung/zona/GPS yang sudah ada tanpa harus memiliki ruangan.

### 7.4 Integrasi dengan tabel lama

**`zones`**  
Pertahankan sebagai pengelompokan operasional patroli. `floor_label` dapat tetap digunakan untuk tampilan kompatibilitas, tetapi data lantai yang sebenarnya sebaiknya berasal dari `building_floors`. Jangan menggunakan `zones` sebagai pengganti `building_floors`.

**`checkpoints`**  
Pertahankan `zone_id`, koordinat GPS, radius GPS, dan konfigurasi QR/checklist. Untuk checkpoint indoor, tambahkan relasi opsional ke ruangan atau ke abstraksi lokasi spasial setelah kebutuhan koridor/area bersama dipastikan. Checkpoint outdoor tetap boleh tidak memiliki ruangan. Validasi aplikasi perlu memastikan ruangan tersebut masih berada pada gedung yang sesuai.

**`incidents`**  
Pertahankan `building_id`, `zone_id`, `checkpoint_id`, `latitude`, dan `longitude`. Tambahkan penunjuk lantai/ruangan hanya jika pengguna memang perlu melaporkan insiden indoor sampai tingkat ruangan. Jangan menghapus koordinat GPS karena lokasi outdoor tetap diperlukan.

**`patrol_session_checkpoints`**  
Jika checkpoint terhubung dengan ruangan, pertimbangkan snapshot tambahan seperti `floor_name_snapshot` dan `room_name_snapshot`. Ini mempertahankan konteks historis meskipun nama ruangan atau struktur gedung berubah kemudian.

**`media_assets`**  
Tetap digunakan untuk bukti foto/video patroli dan insiden. Foto dapat tetap menyimpan GPS dan waktu pengambilan. Informasi ruangan yang dipilih petugas sebaiknya disimpan sebagai relasi bisnis, bukan disimpulkan hanya dari GPS foto.

## 8. Sistem koordinat dan geometri

Pengembangan interior membutuhkan dua jenis koordinat yang berbeda:

1. **Koordinat geografis kompleks:** latitude/longitude untuk posisi gedung dan checkpoint luar ruang.
2. **Koordinat lokal gedung/lantai:** sumbu X, Y, dan elevasi Z dalam satuan meter untuk posisi ruangan, dinding, pintu, dan jendela.

Rekomendasi:

- Tetapkan satu titik origin lokal untuk setiap gedung dan dokumentasikan arah sumbu serta orientasinya.
- Gunakan satuan meter secara konsisten.
- Simpan elevasi setiap lantai terhadap titik referensi gedung.
- Sediakan transformasi antara koordinat lokal gedung dan koordinat peta kompleks bila posisi interior perlu ditampilkan pada peta luar.
- Jangan mengandalkan GPS ponsel untuk menentukan posisi presisi di dalam ruangan.
- Gunakan polygon untuk batas ruangan dan segmen garis untuk dinding. Posisi pintu/jendela ditentukan relatif terhadap dinding agar bentuk model tetap konsisten ketika denah diperbarui.

PostgreSQL saat ini sudah digunakan oleh proyek. PostGIS dapat dipertimbangkan untuk query geometri dan hubungan spasial, tetapi keberadaan extension tersebut belum dinyatakan dalam laporan proyek. Verifikasi dukungan PostGIS terlebih dahulu. Jika belum dipasang, representasi koordinat lokal terstruktur dalam JSONB dapat menjadi solusi awal, dengan validasi geometri dilakukan di service aplikasi.

## 9. Rekomendasi fitur

### Prioritas P0 — Fondasi direktori gedung dan ruangan

1. **Detail gedung:** halaman profil gedung dengan ringkasan jumlah lantai dan ruangan.
2. **Daftar lantai:** pemilih lantai dan status kelengkapan denah.
3. **Direktori ruangan:** pencarian berdasarkan nama, kode, alias, gedung, dan lantai.
4. **Detail ruangan:** informasi fungsi, luas, dimensi, dan lokasi.
5. **Hubungan checkpoint ke ruangan:** checkpoint indoor dapat ditampilkan pada ruangan yang benar, sementara checkpoint outdoor tetap bekerja seperti saat ini.
6. **Lokasi insiden lebih rinci:** pilihan gedung, lantai, dan ruangan pada formulir jika insiden terjadi di dalam gedung.
7. **Status verifikasi data:** bedakan data hasil pengukuran dengan data perkiraan atau draft.

### Prioritas P1 — Visualisasi interior

1. Tampilan denah 2D per lantai.
2. Tampilan 3D gedung secara keseluruhan.
3. Tampilan satu lantai dengan lantai lain disembunyikan.
4. Mode exploded/cutaway untuk melihat lantai di dalam gedung.
5. Layer dinding, pintu, dan jendela yang dapat dihidupkan/dimatikan.
6. Label nama ruangan yang dapat dipilih.
7. Highlight ruangan saat dipilih dari daftar atau hasil pencarian.
8. Penanda checkpoint dan insiden pada denah lantai.

### Prioritas P2 — Navigasi dan konteks operasional

1. Pencarian lokasi dari seluruh kompleks hingga ruangan.
2. Relasi ruang bersebelahan dan ruang yang terhubung melalui pintu.
3. Navigasi indoor setelah koneksi pintu, koridor, tangga, dan lift dimodelkan.
4. Filter insiden berdasarkan gedung, lantai, dan ruangan.
5. Rekap checkpoint dan patroli per lantai/ruangan.
6. Indikator cakupan patroli untuk menunjukkan area yang belum dikunjungi.

### Prioritas P3 — Asisten AI spasial

1. Tanya jawab struktur gedung dan direktori ruangan.
2. Pencarian nama alternatif dan singkatan ruangan.
3. Penjelasan hubungan antar-ruangan berdasarkan data yang eksplisit.
4. Pencarian rute jika graph konektivitas sudah tersedia.
5. Ringkasan insiden berdasarkan gedung, lantai, atau ruangan.

AI sebaiknya membaca data terstruktur melalui API/tool yang dibatasi, bukan menerima seluruh file GLB/IFC sebagai satu-satunya sumber kebenaran. Model geometri digunakan untuk visualisasi dan analisis spasial, sementara nama, fungsi, relasi, dan status lokasi tetap disimpan dalam database.

## 10. Rekomendasi UX desktop dan mobile

### 10.1 Dashboard supervisor

Disarankan ada dua konteks peta yang saling terhubung:

**Peta Kompleks**

- Menampilkan seluruh objek kompleks.
- Mempertahankan checkpoint, temuan, insiden, dan posisi gedung yang sudah ada.
- Saat gedung dipilih, tampilkan ringkasan gedung dan tombol `Lihat Interior`.

**Interior Gedung**

- Panel kiri: struktur gedung → lantai → ruangan.
- Area tengah: denah 2D atau viewer 3D.
- Panel kanan: detail objek yang sedang dipilih.
- Toolbar: pilih lantai, mode 2D/3D, tampilkan dinding/pintu/jendela, tampilkan checkpoint/insiden, reset kamera.
- Breadcrumb: Kompleks > Gedung GPO > Lantai 1 > Ruang Tata Usaha.

Untuk tahap pertama, dashboard cukup menjadi viewer dengan kemampuan mengelola metadata. Editor geometri penuh dapat ditambahkan setelah format koordinat dan alur validasinya stabil.

### 10.2 Aplikasi satpam

Mobile tidak perlu membawa semua fungsi editor 3D desktop. Pertahankan map-first dan sederhanakan interaksi:

- Tap gedung: tampilkan nama, fungsi, jumlah lantai, dan daftar lantai.
- Pilih lantai: tampilkan denah ringan dan daftar ruangan.
- Pilih ruangan: tampilkan nama, petunjuk lokasi, dan checkpoint terkait.
- Saat membuat insiden: pilih lokasi bertingkat (gedung → lantai → ruangan) atau gunakan checkpoint/GPS untuk lokasi luar ruang.
- Saat menjalankan patroli: tampilkan informasi lantai/ruangan pada checkpoint jika tersedia.
- Simpan data peta ringan untuk offline melalui mekanisme sinkronisasi master data yang sudah ada.

Jangan memuat model 3D resolusi tinggi secara otomatis pada setiap perangkat mobile. Gunakan denah 2D ringan sebagai tampilan operasional utama, lalu unduh model 3D hanya saat pengguna membuka detail gedung dan perangkat mendukungnya.

## 11. Integrasi AI yang realistis

AI dapat ditambahkan setelah direktori ruangan dan relasi lokasinya konsisten. Rekomendasi endpoint/tool internal:

| Tool konseptual | Tujuan |
|---|---|
| `search_locations(query)` | Mencari gedung, lantai, dan ruangan berdasarkan nama, kode, atau alias. |
| `get_building_details(building_id)` | Mengambil profil gedung dan daftar lantai. |
| `list_rooms(building_id, floor_id)` | Mengambil daftar ruangan pada lantai/gedung. |
| `get_room_details(room_id)` | Mengambil fungsi, ukuran, lokasi, dan hubungan ruangan. |
| `get_room_neighbors(room_id)` | Mengambil ruangan yang berbatasan atau terhubung berdasarkan relasi yang tersimpan. |
| `list_location_checkpoints(location_id)` | Mengambil checkpoint di gedung/lantai/ruangan. |
| `list_location_incidents(location_id, filters)` | Mengambil insiden terkait lokasi sesuai otorisasi. |
| `find_indoor_route(from_room_id, to_room_id)` | Menghitung rute apabila graph konektivitas telah dimodelkan. |

Prinsip integrasi:

- Jawaban faktual berasal dari database/API, bukan tebakan visual model.
- AI harus membedakan `bersebelahan` dengan `terhubung melalui pintu`.
- AI tidak boleh menyatakan ada jalur yang dapat dilalui jika konektivitas belum diverifikasi.
- Selalu batasi data berdasarkan role dan izin pengguna.
- Untuk pertanyaan tentang jumlah lantai/ruangan, hitung dari data aktif pada database.
- Untuk pertanyaan rute, gunakan algoritma pencarian jalur terhadap graph konektivitas, lalu minta AI menjelaskan hasilnya.

## 12. Offline-first dan sinkronisasi

Penambahan data interior harus mengikuti arsitektur offline-first yang sudah digunakan SecPat, bukan membuat mekanisme sinkronisasi baru yang terpisah.

Rekomendasi:

1. Server tetap menjadi sumber kebenaran master gedung, lantai, ruangan, dan geometri.
2. Dashboard membaca dan mengubah data melalui API server.
3. Mobile menerima snapshot data spasial yang diperlukan untuk area tugasnya.
4. Setiap perubahan model memiliki versi atau revision ID agar perangkat mengetahui apakah data denah perlu diperbarui.
5. Data master yang berubah disinkronkan melalui pola cursor/sync yang sudah ada setelah kontrak payload diperiksa.
6. File GLB/IFC/denah disimpan sebagai aset terpisah di MinIO dan diunduh sesuai kebutuhan, bukan dimasukkan ke payload sync transaksi.
7. Simpan identitas dan versi denah yang digunakan perangkat saat event dibuat jika hal tersebut diperlukan untuk audit historis.
8. Hindari mengirim seluruh model 3D ke semua perangkat pada setiap sinkronisasi.

Karena mobile menggunakan database lokal terenkripsi dan outbox, perubahan struktur data perlu disertai migration lokal, test sinkronisasi, dan strategi kompatibilitas versi payload.

## 13. Tahapan implementasi yang disarankan

| Tahap | Ruang lingkup | Kriteria selesai |
|---|---|---|
| 0. Audit implementasi | Periksa migration, model Laravel, API resource, Pinia store, local Drift table, dan kontrak sync untuk gedung/zona/checkpoint. | Tidak ada asumsi ERD yang belum diverifikasi; diketahui titik integrasi aktual. |
| 1. Normalisasi master spasial | Klasifikasi objek kompleks; pastikan ID dan kode gedung stabil; rapikan alias dan tipe objek. | Dashboard dan mobile menggunakan data gedung yang sama dari backend. |
| 2. Fondasi lantai dan ruangan | Tambah `building_floors` dan `building_rooms`, API, validasi, dan UI direktori. | Gedung dapat memiliki beberapa lantai dan setiap lantai dapat memiliki banyak ruangan. |
| 3. Denah lantai | Simpan geometri ruangan dan denah 2D; tampilkan viewer lantai. | Ruangan dapat dipilih dan di-highlight pada denah yang sesuai. |
| 4. Checkpoint dan insiden indoor | Hubungkan checkpoint/insiden dengan lokasi ruangan tanpa merusak lokasi outdoor. | Petugas dapat melaporkan/memeriksa lokasi sampai ruangan bila data tersedia. |
| 5. Detail arsitektur 3D | Tambah dinding, pintu, jendela, dan viewer 3D/IFC/GLB. | Model interior sesuai denah dan dapat menampilkan bukaan dengan benar. |
| 6. Offline mobile | Sync direktori dan denah ringan, versioning, migration lokal, serta pengujian offline. | Data lokasi tetap tersedia tanpa koneksi dan sinkronisasi kembali konsisten. |
| 7. AI spasial | Search, tanya jawab, relasi ruangan, dan rute jika graph tersedia. | Jawaban AI dapat ditelusuri ke record yang mendasarinya. |

**Urutan yang disarankan:** jangan memulai dari renderer 3D. Mulai dari fondasi lantai dan ruangan, karena viewer 3D tidak akan menyelesaikan masalah jika data ruangan dan identitas lokasinya belum benar.

## 14. Risiko dan mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Menganggap zona sama dengan lantai | Struktur database menjadi rancu dan relasi checkpoint terganggu. | Pertahankan `zones` untuk operasional; buat entitas lantai terpisah. |
| Data demo HTML dianggap data produksi | Nama, koordinat, jumlah objek, dan relasi menjadi tidak konsisten. | Gunakan state/API yang sudah ada sebagai sumber tunggal. |
| Semua objek kompleks dihitung sebagai gedung | Laporan jumlah gedung tidak akurat. | Tambahkan klasifikasi objek spasial. |
| Pengukuran ruangan belum akurat | Model tampak presisi padahal hanya perkiraan. | Status verifikasi, sumber pengukuran, dan waktu survei. |
| Koordinat lokal tidak seragam | Denah lantai tidak sejajar atau model 3D bergeser. | Dokumentasikan origin, orientasi, satuan, dan elevasi. |
| Model 3D terlalu berat untuk mobile | Konsumsi memori, baterai, dan waktu sync meningkat. | Denah 2D sebagai default; unduh model 3D secara on-demand. |
| Perubahan master data mengubah histori | Laporan patroli lama kehilangan konteks lokasi. | Pertahankan snapshot nama/kode saat event dan sesi dibuat. |
| Pemetaan koneksi dianggap sama dengan kedekatan | AI memberi rute yang tidak benar-benar bisa dilalui. | Simpan konektivitas pintu/koridor secara eksplisit. |
| Lokasi ruang sensitif terbuka ke semua role | Informasi akses internal dapat terekspos. | Terapkan otorisasi data berdasarkan role dan kebutuhan operasional. |
| Perubahan schema memutus sinkronisasi | Data mobile offline gagal diunggah atau dibaca. | Migration lokal, versioning payload, dan test sync lintas versi. |

## 15. Kriteria penerimaan minimum

Fitur direktori gedung bertingkat tahap awal sebaiknya dianggap selesai jika:

- Satu gedung yang sudah ada dapat memiliki lebih dari satu lantai.
- Satu lantai dapat memiliki banyak ruangan.
- Kode ruangan unik dalam konteks lantainya.
- Pengguna dapat membuka gedung dari peta kompleks dan melihat daftar lantainya.
- Pengguna dapat memilih lantai dan melihat daftar ruangan.
- Pengguna dapat memilih ruangan dan melihat detailnya.
- Checkpoint lama tetap berfungsi tanpa diwajibkan memiliki `room_id`.
- Checkpoint indoor dapat dikaitkan dengan ruangan jika datanya tersedia.
- Insiden lama tetap bisa dibaca meskipun belum memiliki detail ruangan.
- Nama dan relasi lokasi historis pada sesi patroli tetap konsisten.
- Dashboard dan mobile tidak menyimpan dua master data gedung yang berbeda.
- Data lokasi yang dibutuhkan mobile tetap dapat dibaca ketika offline.
- Akses ke detail lokasi mengikuti role pengguna.

## 16. Rekomendasi keputusan

### Keputusan yang direkomendasikan

1. **Pertahankan sistem SecPat saat ini.** Pengembangan dilakukan sebagai perluasan domain spasial, bukan penggantian arsitektur.
2. **Jadikan `buildings` sebagai identitas gedung kanonis.** Jangan membuat master gedung kedua untuk peta interior.
3. **Pisahkan gedung, lantai, ruangan, zona patroli, dan fitur luar ruang.** Masing-masing memiliki makna yang berbeda.
4. **Tambahkan lantai dan ruangan sebelum membuat 3D interior.** Direktori ruangan dan denah 2D memberikan nilai lebih cepat serta menjadi dasar 3D.
5. **Pertahankan checkpoint, incident, route, serta sync yang ada.** Tambahkan pengaitan lokasi indoor secara opsional dan kompatibel.
6. **Jadikan desktop sebagai pusat pengelolaan detail.** Mobile cukup memperoleh peta dan informasi lokasi yang dibutuhkan untuk patroli.
7. **Gunakan data terstruktur untuk AI.** GLB/IFC adalah aset visual/geometri, bukan satu-satunya database pengetahuan lokasi.

### Prioritas paling realistis untuk iterasi pertama

Batasi iterasi pertama pada tiga hasil:

- Direktori gedung → lantai → ruangan.
- Denah 2D setiap lantai dengan pilihan ruangan.
- Pengaitan checkpoint dan insiden ke ruangan secara opsional.

Dinding, pintu, dan jendela dapat mulai dicatat sebagai geometri pada tahap denah/3D setelah struktur lantai dan ruang tervalidasi. Navigasi indoor dan AI rute sebaiknya menunggu sampai hubungan akses antar-ruang dimodelkan.

---

## Lampiran A — Hal yang perlu diverifikasi sebelum implementasi

Daftar berikut bukan asumsi bahwa implementasinya belum ada. Ini adalah daftar pemeriksaan source code karena laporan status dan ERD belum memperlihatkan detail seluruh migration, store, serta API.

- Migration aktual tabel `buildings`, `zones`, dan `checkpoints`, termasuk nullable dan unique index.
- Definisi Eloquent model, relasi, policy, resource, dan service untuk master data spasial.
- Endpoint aktual untuk daftar dan perubahan gedung, zona, serta checkpoint.
- Implementasi `building_name_overrides` dan aturan nama kanonis vs nama tampilan.
- State/store dashboard yang menjadi sumber data peta.
- Sumber data peta mobile dan mekanisme sinkronisasi master datanya.
- Snapshot lokasi yang disimpan ke `patrol_session_checkpoints` dan `route_snapshot`.
- Struktur tabel lokal Drift untuk gedung, zona, checkpoint, dan payload sync.
- Mekanisme penyimpanan aset di MinIO dan apakah cocok untuk file denah/model.
- Ketersediaan PostGIS pada database yang berjalan.

## Lampiran B — Ringkasan pembedaan konsep

| Konsep | Arti dalam SecPat |
|---|---|
| Area/kompleks | Keseluruhan lingkungan TVRI Jateng. |
| Building | Bangunan fisik yang memiliki identitas sendiri. |
| Floor | Tingkat/lantai di dalam satu building. |
| Room | Ruangan atau area interior pada satu floor. |
| Zone | Pengelompokan operasional patroli yang sudah digunakan oleh SecPat. Tidak otomatis sama dengan floor. |
| Checkpoint | Titik pemeriksaan patroli yang dapat berada di luar atau di dalam gedung. |
| Architectural element | Dinding, pintu, jendela, dan elemen fisik lain yang dipakai untuk membentuk denah/model. |
| Room connection | Hubungan akses yang benar-benar dapat dilalui antar-ruangan/lantai. |

**Kesimpulan:** SecPat sudah mempunyai peta kompleks dan fondasi lokasi untuk patroli. Langkah berikutnya bukan mengganti peta tersebut, melainkan menambahkan struktur interior yang terhubung ke master gedung dan alur operasional yang sudah ada. Dengan begitu, satu identitas lokasi yang sama dapat digunakan oleh dashboard, aplikasi satpam, histori patroli, insiden, sinkronisasi offline, dan integrasi AI.
