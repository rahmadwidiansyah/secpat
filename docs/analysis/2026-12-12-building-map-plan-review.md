# Review Rencana: Peta Gedung Bertingkat SecPat

**Tanggal:** 12 Desember 2026
**Dokumen yang direview:** `docs/analysis/SecPat_Analisis_Peta_Gedung_Bertingkat.md`
**Reviewer:** agent, berdasarkan source code, skema PostgreSQL yang berjalan (`security-patrol-postgres-1`), ERD di `docs/erd/`, dan laporan status proyek.

## 1. Penilaian singkat

Rencana ini **layak diteruskan**. Arahnya benar: memperluas domain spasial secara additive, mempertahankan `buildings`/`zones`/`checkpoints`, memisahkan zona operasional dari lantai fisik, dan tidak memulai dari renderer 3D. Urutan tahap 0–7 juga realistis.

Yang perlu diperbaiki sebelum implementasi:

1. Satu asumsi kunci di dokumen **salah**: `zones.building_id` tidak unik.
2. `checkpoints.zone_id` saat ini **NOT NULL**, dan dokumen belum membahas konsekuensinya.
3. Dokumen belum menetapkan **sumber kebenaran data gedung**; saat ini ada tiga daftar berbeda (database, aset mobile, dan daftar statis di halaman Peta web).
4. Belum ada entitas **site/kompleks**; seluruh skema mengasumsikan satu kompleks.
5. Aspek otorisasi, audit, versi geometri, dan kontrak sinkronisasi masih terlalu umum.

## 2. Fakta yang sudah diverifikasi terhadap sistem berjalan

| Klaim dokumen | Hasil verifikasi | Dampak |
|---|---|---|
| Belum ada tabel lantai, ruangan, dinding, atau bukaan | **Benar.** Dari 47 tabel, tidak ada `building_floors`, `building_rooms`, `building_walls`, atau `wall_openings`. | Fondasi interior memang belum ada. |
| `buildings` belum menyimpan struktur bangunan | **Benar.** Kolomnya hanya `id`, `code` (unik), `name`, `description`, `is_active`, timestamps. | Perlu perluasan model. |
| `zones.floor_label` hanya label teks | **Benar.** `floor_label varchar(40)` nullable di `zones`. | Bukan entitas lantai. |
| `zones.building_id` unik sehingga satu gedung maksimal satu zona | **Salah.** Constraint aktual: `UNIQUE (building_id, code)`. Satu gedung boleh punya banyak zona. Kesimpulan ini muncul dari keterbatasan representasi ERD per kolom, bukan dari database. | Rekomendasi "jangan ubah zones" tetap benar, tetapi alasan constraint-nya harus dihapus dari dokumen. |
| `checkpoints` berorientasi GPS dan zona | **Benar, dan lebih ketat:** `checkpoints.zone_id` adalah `NOT NULL` dengan FK ke `zones`. Checkpoint indoor tetap wajib punya zona. | Menambahkan `room_id` tidak boleh menghilangkan `zone_id` kecuali ada migrasi khusus. Dokumen belum membahas ini. |
| `patrol_session_checkpoints` menyimpan snapshot lokasi | **Sebagian benar.** Ada `checkpoint_code_snapshot`, `checkpoint_name_snapshot`, `zone_name_snapshot`, `building_name_snapshot`; belum ada snapshot lantai/ruangan. | Rekomendasi snapshot tambahan tepat. |
| `media_assets` menyimpan metadata lokasi | **Benar.** Ada `latitude`, `longitude`, `gps_accuracy_m`. | Relevan untuk bukti patroli. |
| Insiden sudah memiliki relasi lokasi | **Benar.** `incidents` punya `building_id`, `zone_id`, `checkpoint_id`, koordinat GPS, prioritas, status, dan waktu. | Penambahan `room_id` harus opsional. |
| PostGIS belum tentu tersedia | **Terkonfirmasi tidak terpasang.** Extension aktif hanya `plpgsql` dan `btree_gist`. | Untuk tahap awal pakai JSONB + validasi aplikasi, atau pasang PostGIS secara sadar lewat migration/infra. |

## 3. Yang kuat dari rencana

- **Prinsip additive dan tidak mengganti arsitektur.** Sesuai dengan kondisi proyek yang sudah memiliki 84 route API, sync offline-first, dan 47 tabel.
- **`zones` bukan lantai.** Pembedaan ini penting dan benar; zona adalah pengelompokan operasional, lantai adalah struktur fisik.
- **`buildings` sebagai identitas kanonis.** Mencegah duplikasi master gedung di dashboard dan mobile.
- **Snapshot historis.** Dokumen menyadari bahwa nama lokasi pada laporan lama tidak boleh berubah ketika master data diperbarui.
- **Tahapan tidak dimulai dari 3D.** Direktori ruangan dan denah 2D memang memberi nilai lebih cepat.
- **Pemisahan data terstruktur vs aset model.** AI dan aplikasi harus membaca record, bukan menebak dari file GLB/IFC.
- **Kriteria penerimaan minimum** sudah konkret dan bisa dijadikan Definition of Done.

## 4. Kelemahan dan celah yang perlu ditutup

### 4.1 Sumber data gedung belum tunggal

Dokumen menyarankan satu sumber data, tetapi belum menetapkannya. Kondisi saat ini:

- Database server: 2 gedung (`Gedung Utama`, `Gedung Parkir`) dari seeder demo.
- Mobile: aset layout ter-bundle (`tvri_jateng_site.json`, `demo_utama_site.json`) berisi 14 bangunan desain.
- Dashboard web: `apps/dashboard/src/features/map/siteLayout.ts`, juga 14 bangunan desain dengan nama yang sudah diperbarui.

Artinya peta web saat ini **tidak membaca `buildings` dari API**. Ini harus menjadi keputusan pertama: jadikan database kanonis, lalu peta web/mobile membaca hasil sinkronisasi, atau akui aset layout sebagai sumber statis sampai master data diisi. Tanpa keputusan ini, fitur lantai/ruangan akan menempel pada sumber yang salah.

**Rekomendasi:** pindahkan 14 objek desain ke tabel `buildings` (dengan klasifikasi tipe objek) dan jadikan `building_name_overrides` sebagai lapisan nama tampilan. Peta membaca API.

### 4.2 Belum ada konsep site / kompleks

Semua tabel mengasumsikan satu kompleks. Jika SecPat dipakai di lokasi lain, `buildings` tidak punya induk. Menambahkan lantai/ruangan tanpa `site_id` akan memperkuat asumsi satu lokasi.

**Rekomendasi:** tentukan sekarang apakah produk single-site atau multi-site. Jika multi-site, tambahkan `sites` (atau `campuses`) sebelum `building_floors`.

### 4.3 `checkpoints.zone_id` NOT NULL

Checkpoint indoor tetap harus punya zona. Rencana harus menjelaskan:

- Zona mana yang dipakai untuk checkpoint dalam gedung.
- Apakah `room_id` hanya atribut tambahan, atau zona bisa diturunkan dari ruangan.
- Bagaimana validasi memastikan zona dan ruangan konsisten (ruangan → lantai → gedung → zona).

### 4.4 Otorisasi dan data ruangan sensitif

Dokumen hanya menyebut "sesuai hak akses" dan "otorisasi role". Belum ada model:

- Role mana yang boleh melihat denah/ruangan tertentu.
- Apakah ruang terbatas (server, arsip, ruang senjata) perlu policy per ruangan.
- Apakah data geometri boleh diunduh perangkat yang sedang offline.
- Bagaimana audit akses ke data spasial.

**Rekomendasi:** tambahkan policy Laravel + klasifikasi sensitivitas ruangan sejak desain tabel, bukan setelah UI jadi.

### 4.5 Belum ada versioning dan workflow geometri

Tabel yang diusulkan menyimpan baris saat ini saja. Untuk data yang diedit banyak orang, perlu:

- Status draft/review/verified (sudah disebut) **plus siapa yang mengubah dan kapan**.
- Versi/revisi denah agar perangkat tahu kapan harus menarik ulang.
- Optimistic concurrency (mis. `revision` atau `updated_at` check) untuk mencegah dua editor saling menimpa.
- Kebijakan arsip, bukan hard delete.
- Sumber pengukuran: survei manual, denah arsitek, estimasi, atau IFC.

### 4.6 Kontrak sinkronisasi belum konkret

Bagian 12 benar secara prinsip, tetapi belum menjawab:

- Payload master sync saat ini hanya untuk entity yang sudah dikenal; penambahan `floors/rooms/walls` butuh tipe entity baru dan versi payload.
- Berapa ukuran maksimum payload denah per lantai dan berapa ruangan yang wajar untuk satu perangkat.
- Apakah mobile menyimpan polygon semua lantai atau hanya lantai gedung yang terkait tugas.
- Migrasi Drift lokal untuk tabel baru dan strategi kompatibilitas versi aplikasi lama.
- Apakah geometri diedit di server lalu disinkronkan, atau mobile boleh menerima perubahan parsial.

### 4.7 Koordinat lokal

Dokumen sudah menyebut origin, arah sumbu, satuan meter, dan elevasi. Yang kurang:

- Jumlah titik kontrol dan cara kalibrasi denah ke koordinat bangunan.
- Konvensi orientasi utara bangunan dan rotasi terhadap peta kompleks.
- Penyimpanan transformasi (matriks 2D) agar denah bisa di-overlay ke peta luar.
- Validasi self-intersection polygon dan toleransi snapping dinding.

### 4.8 Model konektivitas terlalu sederhana

`room_connections` dengan `from_room_id`/`to_room_id` tidak cukup untuk tangga, lift, dan koridor yang menghubungkan banyak ruang lintas lantai. Pertimbangkan `floor_portals` (pintu/tangga/lift) sebagai node, lalu graph ruang–portal, atau minimal `connection_type` + `via_floor_id`.

### 4.9 Detail arsitektur bisa terlalu dini

Dinding/pintu/jendela adalah pekerjaan besar dan mudah membuat proyek berhenti. Dokumen sudah menyarankan menundanya, tetapi tabel `building_walls` dan `wall_openings` tetap masuk daftar awal. Lebih aman menjadikannya eksplisit "tahap 5", bukan bagian fondasi.

### 4.10 Estimasi dan pemilik pekerjaan belum ada

Belum ada estimasi usaha, tim, atau urutan deliverable per aplikasi. Untuk perencanaan, tambahkan perkiraan kasar (lihat bagian 6).

## 5. Koreksi terhadap dokumen asli

1. Hapus klaim bahwa `zones.building_id` unik; constraint aktual adalah `UNIQUE (building_id, code)`.
2. Tambahkan catatan `checkpoints.zone_id NOT NULL`.
3. Tambahkan bagian "keputusan sumber data kanonis" sebelum tahap 2.
4. Tambahkan pertanyaan single-site vs multi-site.
5. Tambahkan bagian versioning, otorisasi, dan audit geometri.
6. Nyatakan PostGIS tidak terpasang saat ini, jadi gunakan JSONB kecuali diputuskan sebaliknya.

## 6. Estimasi usaha kasar

Angka ini kasar dan bergantung pada jumlah lantai/ruangan yang disurvei.

| Tahap | Server | Dashboard | Mobile | Total perkiraan |
|---|---|---|---|---|
| 0. Audit | 1–2 hari | 1 hari | 1 hari | 3–4 hari |
| 1. Normalisasi master spasial | 3–5 | 2–3 | 2–3 | 7–11 hari |
| 2. Fondasi lantai & ruangan | 4–6 | 3–5 | 1–2 | 8–13 hari |
| 3. Denah 2D & viewer | 2–3 | 5–8 | 2–3 | 9–14 hari |
| 4. Checkpoint & insiden indoor | 3–5 | 2–3 | 2–4 | 7–12 hari |
| 5. Dinding/pintu/jendela + 3D | 5–10 | 8–15 | 0–3 | 13–28 hari |
| 6. Sinkronisasi mobile | 3–5 | 0–1 | 5–8 | 8–14 hari |
| 7. AI spasial | 3–5 | 2–4 | 0 | 5–9 hari |

Iterasi minimum yang disarankan (tahap 0–4) berkisar **34–54 hari kerja** satu tim kecil, belum termasuk survei lapangan.

## 7. Rekomendasi eksekusi

### Keputusan yang perlu diambil pemilik produk

1. Single-site atau multi-site?
2. Apakah database `buildings` akan diisi 14 objek desain dan menjadi sumber tunggal untuk web dan mobile?
3. Siapa yang boleh mengedit geometri, dan siapa yang memverifikasi?
4. Apakah tahap pertama cukup direktori lantai/ruangan + denah 2D, atau harus ada dinding/pintu/jendela?
5. Format 3D final: GLB/GLTF cukup, atau IFC/BIM dibutuhkan?

### Urutan teknis yang saya sarankan

1. **Audit & keputusan sumber data** (sekarang): isi master gedung yang benar, hapus daftar statis ganda, dokumentasikan `site` atau single-site.
2. **Fondasi lantai & ruangan**: migration additive, API, policy, audit, UI direktori, test.
3. **Denah 2D**: simpan polygon ruangan JSONB, validasi, viewer dengan highlight.
4. **Integrasi checkpoint & insiden**: `room_id` opsional, snapshot lantai/ruangan, form bertingkat.
5. **Sync mobile**: entity baru, versi payload, migration lokal, test offline.
6. **Dinding/pintu/jendela + 3D**: hanya setelah data ruangan stabil.
7. **Graph konektivitas & AI**: terakhir, setelah graph diverifikasi.

## 8. Kesimpulan

Dokumen ini adalah dasar perencanaan yang baik dan sebagian besar rekomendasinya sejalan dengan arsitektur SecPat. Sebelum masuk implementasi, tiga hal harus dikoreksi atau diputuskan: constraint `zones` yang keliru, kewajiban `checkpoints.zone_id`, dan sumber data gedung kanonis. Setelah itu, tahap 2–4 dapat dikerjakan tanpa menyentuh renderer 3D dan tanpa merusak fitur patroli yang sudah berjalan.

## 9. Tindak lanjut yang sudah dikerjakan (2026-12-13)

Perbaikan geometri peta, kontrol gestur/lapisan mobile, legenda, dan konsistensi
status insiden dicatat di
[`docs/implementation/2026-12-13-map-geometry-ux.md`](../implementation/2026-12-13-map-geometry-ux.md).
Butir yang sengaja ditunda (poligon gedung gabungan, satelit di dashboard,
editor geometri, detail luar ruangan, lisensi tile produksi, verifikasi di
perangkat) tercantum di bagian "Yang belum dikerjakan" pada dokumen tersebut.
