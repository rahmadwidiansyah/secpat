# SEC_PAT UX Blueprint

**Status:** Rancangan desain dan spesifikasi implementasi. Belum ada perubahan kode yang dilakukan.  
**Sumber utama:** `SEC_PAT_WORKFLOW_UX_AUDIT.md` (audit F-01 s.d. F-18 dan Q-01 s.d. Q-10), ditambah review implementasi blueprint untuk Q-11 s.d. Q-13.  
**Tanggal:** 18 Desember 2026  
**Cakupan:** Dashboard supervisor (Vue 3.5), aplikasi Flutter petugas, alur penugasan dan patroli, insiden dan darurat, sinkronisasi offline, sistem desain, wireframe, ketergantungan API, prioritas, dan kriteria penerimaan.

> **Cara membaca dokumen ini**
>
> - `[source]` berarti perilaku, field, atau file sudah diverifikasi di kode atau audit.
> - `[derived]` berarti keputusan desain diturunkan dari audit dan aturan bisnis, bukan fitur backend yang sudah ada.
> - `[assumption]` berarti perlu verifikasi teknis sebelum implementasi.
> - `[question]` berarti bergantung pada keputusan product owner, terutama Q-01 s.d. Q-13.
> - Setiap rekomendasi audit diberi klasifikasi **Existing**, **Improve**, **Redesign**, **New**, atau **Pending decision**. Rekomendasi tersebut tidak dianggap otomatis disetujui.
> - Semua contoh teks UI menggunakan Bahasa Indonesia. Pemisah menggunakan `·` atau `s.d.`, bukan tanda pisah panjang.

---

## 1. Executive Design Summary

Blueprint ini menetapkan pengalaman pengguna yang konsisten untuk satu pusat supervisor dan petugas lapangan individual. Tujuannya bukan membuat ulang arsitektur SecPat, melainkan membuat status yang sudah dihitung server, kontrol penugasan, alur patroli, insiden, dan kondisi offline dapat dipahami serta ditindaklanjuti tanpa menyalahi aturan bisnis.

### 1.1 Keputusan desain utama

| # | Keputusan | Alasan operasional | Klasifikasi | Bagian terkait |
| --- | --- | --- | --- | --- |
| D-01 | Pilih **Opsi B: incremental unified operations flow** dari audit, bukan label-only atau command-center rebuild | Memperbaiki masalah kritis lintas platform dengan data dan layanan yang sudah ada; tidak mengarang telemetry | Improve | 1, 4, 19 |
| D-02 | `Jadwal` tetap menjadi satu-satunya control plane penugasan. Daftar penugasan berada inline di kartu jadwal; tambah/edit penugasan memakai **modal adaptif**; pilih banyak petugas membuat **penugasan individual terpisah dengan rute/target yang sama**, bukan batch atomik atau penugasan tim | Supervisor melihat konteks jadwal dan penugasan sekaligus; modal mencegah edit tidak sengaja dan tetap mendukung banyak rute; setiap petugas memiliki `assignment_id`, sesi duty, progres rute, dan siklus patroli sendiri | Existing + Improve + Pending decision (Q-11 untuk rute berbeda per petugas) | 4, 6, 8, 14, 16 |
| D-03 | Status eksekusi penugasan selalu **derived dan read-only**; supervisor hanya melihat, memfilter, dan menelusuri sesi | Menjaga aturan bahwa status berasal dari sesi duty/patroli, bukan input manual | Existing + Improve | 6, 8, 12 |
| D-04 | Pisahkan **presence Online** dari **status tugas** di semua permukaan; evaluasi label sakelar presence dari `On Duty`/`Off Duty` menjadi **`Siaga`/`Tidak siaga`** sambil mempertahankan backend `/presence` `online`/`offline` | Petugas bisa online tanpa bertugas, atau sedang bertugas ketika presence sudah tidak segar; label `On Duty` berisiko disamakan dengan `Sedang bertugas` | Redesign + Pending decision (Q-12) | 6, 7, 12, 18 |
| D-05 | Gunakan enam status insiden kanonik dan simpan **acknowledgement penerima sebagai state terpisah** | Menghapus percampuran `verified`/`acknowledged`, filter yang salah, dan status yang berubah mundur setelah sinkronisasi | Improve | 10, 12 |
| D-06 | Tampilkan aksi `Konfirmasi` hanya untuk penerima yang belum mengonfirmasi; non-penerima mendapat state informasi `Bukan penerima` | Semua petugas dapat melihat insiden, tetapi hanya penerima siaran yang boleh mengonfirmasi | Improve | 10, 14 |
| D-07 | Pecah triage menjadi aksi **Status** dan **Prioritas** dengan satu niat simpan; transisi status dibatasi setelah Q-01 dijawab | Mengurangi gesekan saat insiden mendesak dan mencegah simpan dua langkah yang tidak atomik | Redesign + Pending decision | 10, 15, 18 |
| D-08 | Pisahkan **`connection_state`** (`Tersambung`, `Tidak ada koneksi`) dari **`sync_state`** (`Tersinkron`, `Menunggu sinkronisasi`, `Sedang sinkron`, `Mencoba kembali`, `Perlu tindak lanjut`); tujuh label baku = 2 label koneksi + 5 label data, bukan tujuh state saling eksklusif | Tidak pernah menyamakan simpan lokal dengan sukses server; item ditolak harus terlihat dan dapat ditindaklanjuti; koneksi putus tidak boleh menutupi status data | New + Improve | 11, 14 |
| D-09 | Pertahankan sistem visual glass yang ada; jangan mengganti palet, font, atau dependensi | Dashboard memakai token monokrom + semantik dan Flutter memakai `GlassColors`, `GlassCard`, `StatusChip`; rekomendasi generatif hanya dipakai sebagai arahan kepadatan informasi | Existing + Improve | 13 |
| D-10 | `Peta` diberi label jujur `Peta lokasi & gedung` dan status referensi statis; tidak ada klaim pelacakan langsung | Repo belum memiliki pipeline telemetri posisi langsung; GPS hanya best-effort pada bukti | Improve | 5, 14, 16 |
| D-11 | Perlakukan **bukti outbox sebagai catatan yang dilindungi**: pisahkan aksi `Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, dan `Hapus permanen`; tidak ada penghapusan diam-diam saat logout, clear cache, atau migrasi | Item ditolak terminal saat ini hanya memiliki `last_error` dan `attempts`; belum ada `error_code`, status arsip, atau retensi terverifikasi. Bukti lapangan tidak boleh hilang tanpa keputusan eksplisit | New + Pending decision (Q-06, Q-13) | 11, 14, 16 |
| D-12 | Selesaikan **A-13** sebagai ketergantungan implementasi dengan fallback aman: gunakan `GET /incidents/{incident}` untuk daftar tindak lanjut dan tetap sediakan `POST /admin/incidents/{incident}/assignments`; sembunyikan aksi status manual sampai route daftar/update yang tervalidasi tersedia | Dashboard saat ini memanggil `GET /admin/incidents/{id}/assignments` dan `PATCH /admin/incidents/{incident}/assignments/{assignment}` yang tidak ada di `routes/api.php`; jangan biarkan UI memanggil 404 | Existing + Improve + Pending decision (A-13) | 10, 16, 20 |

### 1.2 Aturan bisnis yang tidak boleh dilanggar desain

- Patroli bersifat individual per petugas. Tidak ada kontrol penetapan tim gabungan atau pemindahan sesi patroli langsung.
- Hanya ada satu pusat supervisor. Tidak ada UI operator kedua, ruang kerja multi-tenant, atau eskalasi ke supervisor lain.
- Siaran urgent dan SOS memakai aturan penerima backend yang berbeda: urgent mengambil snapshot sesi duty aktif (bukan presence online), sedangkan SOS mengambil snapshot presence online segar. Keduanya mengecualikan pelapor dan tidak memakai status patroli sebagai syarat penerima. Semua petugas dapat melihat insiden, tetapi hanya penerima yang dapat mengonfirmasi.
- Memilih beberapa petugas pada modal penugasan membuat penugasan individual terpisah, masing-masing dengan `assignment_id`, sesi duty, progres rute, dan siklus patroli sendiri. Batch ini bukan operasi atomik dan tidak menjamin rute/target berbeda per petugas tanpa kontrak API additive (Q-11).
- Supervisor memiliki triage, tindak lanjut, dokumen, dan penutupan insiden. Petugas tidak mendapat kontrol status insiden.
- Aksi manual status tindak lanjut insiden hanya boleh tampil bila route daftar/update yang tervalidasi tersedia; fallback aman memakai daftar dari `GET /incidents/{incident}` dan menyembunyikan aksi status manual (A-13).
- Bukti outbox yang ditolak atau diarsipkan tidak boleh dihapus diam-diam. Aksi `Hapus permanen` hanya boleh tersedia dari arsip dengan konfirmasi eksplisit dan mengikuti keputusan retensi Q-13.
- Foto insiden petugas hanya melekat pada laporan utama. Tidak ada jalur unggah foto terpisah dari form laporan utama di mobile.
- Rute dan target putaran terkunci setelah sesi tugas dimulai (`ASSIGNMENT_ROUTES_LOCKED`).
- Pembatalan jadwal/penugasan diblokir selama duty atau patroli aktif (`ASSIGNMENT_HAS_ACTIVE_WORK`, `PATROL_SESSION_IN_PROGRESS`).
- Hanya satu duty aktif per petugas dan satu patroli berjalan per duty.
- Status eksekusi penugasan diturunkan dari sesi duty/patroli dan tidak pernah diatur manual. Supervisor hanya dapat melakukan force-complete patroli dengan alasan wajib.
- `Online` adalah presence aplikasi (target copy sakelar `Siaga`/`Tidak siaga` setelah Q-12; label lama dipertahankan sampai disetujui; backend tetap `online`/`offline`); `Sedang bertugas` dan `Sedang patroli` adalah status eksekusi. Ketiganya tidak boleh digabung menjadi satu badge.
- Tidak ada pelacakan GPS live, peta panas real-time, atau overlay petugas tanpa dukungan telemetry backend.

### 1.3 Hasil yang diharapkan

- Supervisor dapat menjawab dalam satu layar: siapa online, siapa bertugas, penugasan mana yang terlewat atau tidak lengkap, dan insiden mana yang memerlukan perhatian.
- Petugas memahami urutan tindakan pada satu jalur: `Mulai tugas`, `Mulai patroli`, `Selesaikan Putaran`, lalu `Check-out` saat tidak ada patroli berjalan.
- Tidak ada aksi yang ditawarkan bila secara aturan pasti ditolak, dan bila server tetap menolak, alasan serta langkah pemulihan terlihat jelas.
- Tidak ada data lokal yang tampil seolah sudah tersinkron. Setiap item yang masih menunggu, sedang dikirim, mencoba kembali, atau ditolak memiliki representasi visual dan teks; koneksi dan status data ditampilkan sebagai dua dimensi terpisah.
- Perubahan dapat dikirim bertahap sesuai irisan rilis audit tanpa mengganti stack, menambah dependensi UI, atau melemahkan pengaman backend.

---

## 2. Existing UI/UX Assessment

### 2.1 Bukti dan batas penilaian

Penilaian ini merangkum audit kerja yang sudah selesai dan verifikasi langsung pada berkas kunci: `apps/dashboard/src/styles.css`, `AppShell.vue`, `OverviewPage.vue`, `ScheduleAdmin.vue`, `DutyMonitorPage.vue`, `IncidentListPage.vue`, `IncidentDetailPage.vue`, `ReportsPage.vue`, `lib/status.ts`, `lib/assignmentStatus.ts`, `apps/mobile/lib/core/theme/*`, `core/widgets/*`, `main_shell.dart`, `tasks_tab.dart`, `incident_feed_screen.dart`, `incident_report_screen.dart`, `urgent_inbox_screen.dart`, serta rute di `apps/server/routes/api.php`. Detail lengkap ada di audit; blueprint ini tidak mengulang seluruh bukti baris kode.

### 2.2 Kekuatan yang harus dipertahankan

| Kekuatan | Bukti | Implikasi desain |
| --- | --- | --- |
| Penugasan sudah mendukung banyak rute dan target putaran | `[source]` `ScheduleAdmin.vue`, `AssignmentProgressService` | Pertahankan model data dan tampilan progres; jangan sederhanakan menjadi satu rute per penugasan |
| Status eksekusi sudah diturunkan server | `[source]` `AssignmentProgressService::executionStatus()` | Jadikan sumber tunggal label, filter, dan ringkasan; jangan tambah kontrol manual |
| Pengaman integritas kuat | `[source]` lock rute, blokir cancel, overlap constraint, satu duty aktif, satu patroli berjalan | UI harus menjelaskan pengaman ini sebelum gagal, bukan menyarankan bypass |
| Mobile offline-first dan idempoten | `[source]` outbox, urutan media sebelum event, receipt/hash sync | Pertahankan alur lokal; tambahkan visibilitas state dan kegagalan terminal |
| Visual glass konsisten | `[source]` token dashboard dan `GlassColors`/`GlassCard`/`StatusChip` mobile | Gunakan kembali komponen dan token yang ada sebelum membuat komponen baru |
| Komponen state dasar tersedia | `[source]` `LoadingState`, `EmptyState`, `ErrorState`, `ConfirmDialog`, `ValidationSummary`, `StatusChip` | Standarkan pemakaiannya di semua layar yang diubah |
| Keputusan alur tugas terbaru sudah benar | `[source]` `Mulai tugas`, `Mulai patroli`, `Berjalan`, `Selesai`, `Selesaikan Putaran`, check-out tersembunyi saat patroli | Lindungi alur ini dari jalur legacy dan jangan mengubah istilah inti tanpa alasan |

### 2.3 Masalah utama dan dampak pengalaman

| Temuan | Dampak UX | Permukaan terdampak |
| --- | --- | --- |
| F-01 status insiden mobile menyimpang | Insiden `verified` hilang dari filter `Diproses`; supervisor dan petugas melihat antrean berbeda | Mobile feed, filter, pill |
| F-06 acknowledgement mengubah status lokal | Status dapat terlihat maju lalu mundur setelah pull; salah arti antara status dan konfirmasi | Mobile repository, cache, pill |
| F-02 aksi konfirmasi untuk non-penerima | Petugas ditawari aksi yang pasti ditolak; item masuk terminal reject tanpa pemulihan | Urgent inbox, sync |
| F-03 Beranda tanpa ringkasan eksekusi penugasan | Keterlambatan mendeteksi tugas terlewat atau tidak lengkap | Beranda |
| F-04 monitor duty hanya presence | `Online` disalahartikan sebagai `sedang bertugas`; konteks rute/patroli tidak terlihat | Personel & Tugas |
| F-05 triage dua langkah dan alasan wajib untuk status saja | Friksi saat tekanan waktu dan kemungkinan simpan sebagian | Detail insiden, modal triage |
| F-07 peta statis diberi kesan operasional | Harapan pelacakan langsung tidak terpenuhi | Peta, tautan cepat |
| F-08 laporan tanpa rincian eksekusi penugasan | Rekonsiliasi manual target putaran vs capaian | Laporan |
| F-09 jalur patroli legacy ganda | Dua pengalaman berbeda untuk tugas yang sama | Mobile shell/drawer |
| F-10 laporan teks tanpa lokasi | Insiden sulit dilokalisasi bila tanpa foto | Form laporan mobile |
| F-11 subjudul feed salah | Petugas tidak tahu daftar berasal dari server dan mencakup insiden yang dapat dilihat | Feed mobile |
| F-12 penyelesaian tindak lanjut manual ambigu | Kata `Selesai` tercampur dengan status eksekusi penugasan | Detail insiden |
| F-13 E2E dashboard usang | Regresi alur kritis tidak terlindungi | Test dashboard |
| F-14 mulai tugas offline dapat ditolak | Pekerjaan lapangan tidak tercatat dan alasan tidak terlihat | Task card, sync |
| F-15 kosakata status ganda di model mobile | Risiko bug filter dan label di masa depan | Model, status pill |
| F-16 transisi status tidak dibatasi di UI | Lompatan status tidak valid tampak sah | Detail insiden |
| F-17 penulisan `submitting` ganda | Kebersihan state dan audit kode | Detail insiden |
| F-18 tidak ada UX item outbox ditolak | Petugas mengira bukti sudah terkirim padahal ditolak server | Sync mobile |

### 2.4 Evaluasi setiap rekomendasi audit

Tabel ini memisahkan usulan yang boleh dilanjutkan dari yang masih menunggu keputusan. **Pending decision** bukan berarti ditolak; artinya desain final tidak boleh dikunci sebelum pemilik produk menjawab pertanyaan terkait.

| Temuan | Rekomendasi audit | Klasifikasi | Catatan persetujuan / ketergantungan | Bagian |
| --- | --- | --- | --- | --- |
| F-01 | Samakan enam status kanonik; `Diproses` = `verified` + `in_progress` atau ganti nama filter | Improve | Definisi filter dikonfirmasi lewat Q-09; kontrak status tetap wajib | 10, 12, 18 |
| F-02 | Aksi konfirmasi hanya untuk penerima; state `Bukan penerima`; pemulihan bila ditolak | Improve | Perlu field penerima/ack di payload yang dirender; verifikasi Q-04 | 10, 14, 16 |
| F-03 | Tambahkan ringkasan eksekusi penugasan di Beranda dengan drill-down | New | Bergantung pada penambahan payload overview, bukan field baru di DB | 6, 16 |
| F-04 | Ubah monitor presence menjadi `Personel & Tugas` dengan konteks duty/patroli | Redesign | Sumber data konteks admin masih asumsi Q-05; sediakan state belum tersedia | 6, 16 |
| F-05 | Pisahkan ubah status dan ubah prioritas; satukan simpan atomik | Redesign | Endpoint triage atomik bersifat additive; perlu persetujuan backend | 10, 15, 16 |
| F-06 | Pisahkan status insiden dan acknowledgement di lokal serta migrasi data | Improve | Wajib untuk P0; migrasi SQLite lokal setelah skema v7 | 11, 12, 16 |
| F-07 | Labeli peta sebagai referensi statis atau tambah overlay hanya bila data ada | Improve | Overlay langsung tidak disetujui; pilihan aman saat ini adalah label jujur | 5, 14 |
| F-08 | Tambah bagian `Eksekusi penugasan` di laporan dan CSV | New | Data sudah dihitung di service; verifikasi bentuk payload sebelum mengikat UI | 14, 16 |
| F-09 | Jadikan `TasksTab` dan insiden kanonik satu-satunya jalur; pensiunkan navigasi legacy | Redesign | Bertahap; jangan hapus kode legacy sebelum semua tautan dialihkan | 7, 20 |
| F-10 | Ambil GPS best-effort untuk semua laporan, termasuk teks saja | Improve | Backend sudah menerima lokasi opsional; tidak memblokir simpan offline | 10, 11 |
| F-11 | Perbaiki subjudul feed sesuai cakupan data server dan indikator cache | Improve | Tidak perlu perubahan API | 14 |
| F-12 | Ganti nama bagian menjadi `Tindak lanjut insiden`; state dan aksi berbeda dari penugasan jadwal | Redesign | Aturan catatan penyelesaian wajib menunggu Q-03 | 10, 18 |
| F-13 | Perbarui E2E ke IA dan label terkini; tambah asersi alur kritis | Improve | Jangan mengubah copy aplikasi demi test lama | 21 |
| F-14 | Tentukan kebijakan mulai tugas offline dan tampilkan alasan penolakan | Pending decision | Keputusan produk Q-02; desain default aman = butuh koneksi sampai kebijakan disetujui | 7, 11, 18 |
| F-15 | Pusatkan konstanta/enum dan label status mobile | Improve | Termasuk membersihkan komentar model yang usang | 12, 13 |
| F-16 | Batasi transisi status yang valid dan wajibkan alasan untuk aksi tertentu | Pending decision | Matriks transisi Q-01 harus disetujui sebelum UI dan backend dikunci | 10, 18 |
| F-17 | Hapus penulisan ganda dan pastikan reset busy di `finally` | Improve | Perbaikan kecil, tidak mengubah perilaku pengguna | 20 |
| F-18 | Tampilkan state `Perlu tindak lanjut` untuk item terminal dan alasan per item | New | Persistensi alasan di outbox diverifikasi lewat Q-06 | 11, 14 |

### 2.5 Utang pengalaman utama

1. **Kebenaran state lebih penting daripada estetika.** Satu status salah label merusak kepercayaan pada seluruh dashboard.
2. **Konteks operasional tersebar.** Beranda, Jadwal, Personel, dan Laporan belum berbagi ringkasan eksekusi yang sama.
3. **Aksi berisiko tidak selalu dijelaskan sebelum gagal.** Lock, cancel, check-out, dan konfirmasi penerima membutuhkan pesan yang spesifik.
4. **Offline belum sepenuhnya terlihat.** Simpan lokal, menunggu, mencoba lagi, ditolak, dan tersinkron harus dibedakan jelas.
5. **Dua jalur untuk tugas yang sama.** Navigasi legacy membuat pelatihan dan dukungan lebih sulit.

---

## 3. User Personas and Operational Needs

### 3.1 Ringkasan persona

| Persona | Konteks | Tujuan utama | Rasa sakit saat ini | Permukaan kunci | Implikasi desain |
| --- | --- | --- | --- | --- | --- |
| **Supervisor shift** (satu-satunya peran supervisor) | Memantau operasi, menugaskan petugas, menangani insiden, menutup laporan | Tahu apa yang perlu ditindaklanjuti sekarang, tanpa membuka banyak layar | Ringkasan penugasan tidak ada di Beranda; presence disamakan dengan duty; triage lambat | Beranda, Personel & Tugas, Insiden, Jadwal, Laporan | Kepadatan informasi tinggi, urutan berdasarkan urgensi, setiap angka dapat ditelusuri |
| **Petugas penerima siaran** | Penerima urgent dari sesi duty aktif, atau penerima SOS dari presence online segar; kemungkinan jaringan tidak stabil | Menyelesaikan putaran, mengonfirmasi insiden urgent, melaporkan temuan | Takut aksi konfirmasi gagal; status lokal membingungkan; tidak tahu item sudah tersinkron | Tugas, Patroli aktif, Inbox Darurat, Sync | Satu jalur tugas, aksi konfirmasi hanya saat berhak, umpan balik offline jelas |
| **Petugas lapangan non-penerima** | Online atau off-duty; tetap dapat melihat semua insiden | Memahami situasi dan tahu kapan tidak perlu/mustahil bertindak | Ditawari `Konfirmasi` padahal bukan penerima; muncul error terminal | Inbox Darurat, Detail insiden, Feed | State informasi netral `Bukan penerima · hanya dapat melihat`; tidak ada aksi palsu |
| **Petugas lapangan dengan tugas terlewat/terlambat** | Datang di luar jendela waktu atau belum mulai tugas | Tahu alasan tugas tidak bisa dimulai dan langkah berikutnya | Penolakan server baru terlihat setelah sinkronisasi atau tidak terlihat | Tugas, Sync, Personel & Tugas (sisi supervisor) | Alasan blokir di kartu tugas; status turunan `Terlewat`/`Tidak lengkap` terlihat di kedua sisi |
| **Admin operasi / pemilik produk** | Menyiapkan rute, shift, peran, laporan | Menjaga data master dan mengevaluasi kepatuhan | Dampak perubahan rute dan status tidak terlihat konsisten | Shift, Rute, Laporan, Audit | Catatan versi rute untuk sesi baru; laporan eksekusi penugasan dapat diekspor |

### 3.2 Kebutuhan operasional per situasi

| Situasi | Pertanyaan pengguna | Jawaban yang harus terlihat | Layar |
| --- | --- | --- | --- |
| Pergantian shift | Siapa yang online dan siapa yang benar-benar bertugas? | Dua kolom/angka terpisah: presence dan status turunan penugasan | Beranda, Personel & Tugas |
| Tugas tidak dimulai | Penugasan siapa yang belum mulai atau terlewat? | Hitungan per status turunan, filter, tautan ke jadwal | Beranda, Jadwal, Laporan |
| Patroli berjalan | Petugas mana yang sedang di rute mana dan putaran ke berapa? | Rute, `n/target putaran`, waktu mulai, tautan detail | Personel & Tugas, Patroli detail |
| Insiden urgent masuk | Siapa yang harus merespons dan siapa yang sudah konfirmasi? | Jumlah penerima dan konfirmasi, daftar penerima, state per petugas | Beranda, Daftar insiden, Detail insiden |
| Petugas non-penerima membuka urgent | Apakah saya harus bertindak? | `Bukan penerima · hanya dapat melihat`, tanpa tombol konfirmasi | Inbox Darurat, Detail insiden mobile |
| Jaringan putus | Apakah data saya aman dan kapan terkirim? | State sinkron eksplisit dan jumlah item tertunda | Sync banner, Pusat sinkronisasi |
| Server menolak item | Mengapa ditolak dan apa yang bisa dilakukan? | Alasan, waktu, referensi entitas, aksi aman | Pusat sinkronisasi `Perlu tindak lanjut` |
| Supervisor ingin cancel | Apakah jadwal/tugas boleh dibatalkan? | Alasan blokir spesifik dan konsekuensi | Jadwal, dialog konfirmasi |
| Petugas ingin check-out | Apakah masih ada patroli? | Kontrol check-out hanya tampil saat tidak ada patroli aktif; jika tertahan, alasan terlihat | Tugas |

### 3.3 Prinsip desain berdasarkan persona

- **Untuk supervisor:** tampilkan ringkasan dan antrean perhatian lebih dulu, lalu detail yang dapat ditelusuri. Jangan sembunyikan status di balik klik tambahan.
- **Untuk petugas:** satu aksi primer per keadaan. Jangan tampilkan tombol yang tidak dapat berhasil. Bedakan `Online` (presence) dari `Sedang bertugas` (duty) dan `Sedang patroli` (patrol).
- **Untuk non-penerima:** informasi tetap dapat dibaca, tetapi aksi konfirmasi tidak muncul. Gunakan bahasa netral, bukan pesan error.
- **Untuk kondisi jaringan buruk:** selalu tampilkan status data dan jangan pernah mengunci formulir yang dapat disimpan lokal, kecuali aksi yang secara aturan membutuhkan server (misalnya mulai tugas sampai Q-02 diputuskan).

---

## 4. Core Business Workflow

### 4.1 Alur end-to-end yang direkomendasikan

```mermaid
flowchart TD
    A[Supervisor membuat draft jadwal<br/>Jadwal] --> B[Tambah penugasan<br/>satu atau beberapa petugas · rute dan target · penugasan individual terpisah]
    B --> C{Validasi server<br/>overlap · petugas aktif · rute aktif · target 1 s.d. 50}
    C -- Gagal --> B
    C -- Lolos --> D[Terbitkan jadwal<br/>minimal satu penugasan aktif]
    D --> E[Pull sync ke perangkat petugas]
    E --> F[Petugas membuka tab Tugas]
    F --> G[Aktifkan presence<br/>target copy Siaga setelah Q-12 · terpisah dari status tugas]
    G --> H{Mulai tugas memungkinkan?}
    H -- Tidak --> H1[Tampilkan alasan<br/>di luar jendela · presence belum aktif · perlu koneksi / menunggu sinkron]
    H -- Ya --> I[Sesi duty aktif<br/>rute dan target terkunci]
    I --> J[Petugas memilih rute<br/>Mulai patroli]
    J --> K[Scan QR · checklist · foto · selfie<br/>disimpan lokal lalu masuk outbox]
    K --> L{Target putaran tercapai?}
    L -- Belum --> M[Selesaikan Putaran<br/>mulai putaran berikutnya]
    M --> K
    L -- Ya --> N[Badge rute Selesai<br/>tanpa tombol Ulangi]
    N --> O{Masih ada patroli berjalan?}
    O -- Ya --> P[Check-out tidak tersedia<br/>Selesaikan putaran atau hubungi supervisor]
    O -- Tidak --> Q[Check-out<br/>status turunan Selesai atau Tidak lengkap]
    Q --> R[Sync push event dan media]
    K -. offline .-> S[Menunggu sinkronisasi<br/>koneksi tidak tersedia terlihat terpisah]
    S --> T[Reconnect: pull lalu push berurutan]
    T --> R
    R --> U{Diterima server?}
    U -- Ya --> V[Tersinkron]
    U -- Ditolak terminal --> W[Perlu tindak lanjut<br/>alasan · waktu · referensi entitas]
    U -- Retryable --> X[Mencoba kembali]
    X --> T
```

### 4.2 Alur insiden dan darurat

```mermaid
sequenceDiagram
    autonumber
    participant G as Petugas pelapor
    participant App as Aplikasi Flutter
    participant API as Laravel API
    participant R as Penerima siaran
    participant V as Petugas lain yang dapat melihat
    participant S as Supervisor

    G->>App: Isi laporan utama + foto opsional + lokasi best-effort
    App->>App: Simpan lokal dan antrekan incident.created
    App-->>G: Laporan tersimpan lokal, akan tersinkron saat online
    App->>API: Upload media lalu push incident.created
    API->>API: Buat nomor laporan dan snapshot penerima sesuai jenis siaran
    API-->>App: Status kanonik submitted + data penerima
    Note over R,V: Semua petugas dapat melihat insiden
    API-->>R: Urgent: penerima sesi duty aktif · SOS: penerima presence segar
    API-->>V: Dapat dilihat di feed, bukan penerima
    R->>API: Acknowledge (hanya penerima)
    API->>API: Simpan acknowledged_at penerima, status insiden tetap
    API-->>R: State penerima diperbarui
    S->>API: Verifikasi, ubah prioritas, mulai tindak lanjut, catat aksi, dokumen
    API-->>S: Status dan riwayat audit
    S->>API: Tutup atau tolak dengan alasan sesuai kebijakan transisi
```

### 4.3 Tahap, aktor, dan pengaman

| Tahap | Aktor utama | Permukaan | Aturan yang dijaga | Umpan balik UI |
| --- | --- | --- | --- | --- |
| Siapkan template shift/rute | Supervisor | Konfigurasi > Shift, Rute | Perubahan rute berlaku untuk sesi patroli baru | Catatan `Berlaku untuk sesi patroli baru` dekat kontrol edit |
| Buat jadwal dan penugasan | Supervisor | Jadwal | Satu penugasan per petugas per jadwal; pilih banyak petugas membuat penugasan individual terpisah dengan rute/target sama; banyak rute per penugasan; tanpa overlap | Validasi inline per field, ringkasan validasi, error overlap dipetakan, ringkasan sebagian batch berhasil |
| Terbitkan jadwal | Supervisor | Jadwal | Minimal satu penugasan aktif | Tombol nonaktif disertai daftar syarat yang belum terpenuhi |
| Mulai tugas | Petugas | Tugas | Kepemilikan, jadwal terbit, jendela waktu + toleransi, presence online segar, satu duty aktif | Tombol primer atau alasan blokir; bila Q-02 belum diputuskan, pesan `Memerlukan koneksi` |
| Mulai patroli | Petugas | Tugas | Satu patroli berjalan per duty; rute ditugaskan dan aktif | Tombol nonaktif bila patroli lain berjalan; rute terkunci |
| Eksekusi patroli | Petugas | Scanner/checkpoint | Urutan, geofence, dwell, checklist, selfie, bukti | State lokal, indikator sinkron, alasan pengecualian eksplisit |
| Selesaikan putaran | Petugas | Tugas | Semua checkpoint wajib selesai; nomor putaran per duty + rute | Dialog konfirmasi, progres `n/target putaran` |
| Check-out | Petugas | Tugas | Tidak ada patroli berjalan | Kontrol check-out hanya saat aman; bila tertahan, alasan tampil |
| Force-complete patroli | Supervisor | Detail patroli | Alasan wajib, audit dan sync change | Modal destruktif dengan konsekuensi |
| Triage dan tindak lanjut | Supervisor | Detail insiden | Transisi status sesuai Q-01, alasan prioritas, kepemilikan supervisor | Modal terpisah untuk status/prioritas, validasi transisi |
| Siaran urgent/SOS | Sistem + petugas | Inbox Darurat | Urgent: snapshot sesi duty aktif; SOS: presence online segar; pelapor dikecualikan; status patroli bukan syarat penerima | Daftar penerima dan state ack per petugas; non-penerima hanya membaca |
| Sinkronisasi | Sistem + petugas | Sync banner/pusat | Dua dimensi terpisah: `connection_state` (2 label) + `sync_state` (5 label); media sebelum event dependen; retry hanya untuk network/408/429/5xx; 4xx lain terminal; bukti outbox dilindungi | Indikator koneksi dan data terpisah, detail per item |
| Laporan | Supervisor | Laporan | Filter yang sama untuk semua bagian | Bagian `Eksekusi penugasan` dengan target vs capaian |

### 4.4 Titik keputusan yang belum boleh dikunci

| Titik keputusan | Perilaku sementara yang aman | Pertanyaan |
| --- | --- | --- |
| Mulai tugas tanpa koneksi | Tampilkan tombol nonaktif dengan alasan `Mulai tugas memerlukan koneksi` sampai kebijakan offline disetujui | Q-02 |
| Transisi status selain alur maju dasar | Tampilkan hanya status yang diusulkan di Bagian 10 setelah Q-01 disetujui; sebelumnya pertahankan validasi server dan jangan tampilkan pilihan yang jelas terlarang | Q-01 |
| Catatan penyelesaian tindak lanjut | Wajibkan catatan di UI hanya setelah dukungan penyimpanan dipastikan; jangan mengarang field | Q-03 |
| Filter `Diproses` | Rekomendasi: `verified` + `in_progress`; jika belum disepakati, ganti nama chip menjadi label status spesifik | Q-09 |
| Visibilitas item ditolak ke supervisor | Jangan tampilkan klaim apa pun sampai server benar-benar menerima sinyal rejected outbox | Q-08 |
| Rute/target berbeda untuk beberapa petugas sekaligus | Modal penugasan multi-petugas membuat penugasan individual dengan rute/target yang sama; untuk rute berbeda, supervisor membuat penugasan satu per satu | Q-11 |
| Label sakelar presence | Tampilkan copy rekomendasi `Siaga`/`Tidak siaga` hanya setelah disetujui; sampai saat itu pertahankan label lama sambil tetap memisahkan presence dari status tugas | Q-12 |
| Retensi dan hapus permanen bukti outbox | Jangan hapus item ditolak/arsip secara diam-diam; tampilkan alasan yang tersedia; aksi `Arsipkan bukti` dan `Hapus permanen` hanya tampil setelah migrasi A-07 dan Q-13 disetujui, dengan retensi mengikuti keputusan produk | Q-13 |

---

## 5. Recommended Information Architecture

### 5.1 Prinsip arsitektur informasi

- **Minimalkan pindah rute.** Path yang sudah ada dipertahankan; perubahan utama ada pada label, isi, dan urutan informasi.
- **Satu tugas, satu jalur.** Semua aksi tugas petugas bermuara di tab `Tugas`.
- **Satu control plane penugasan.** Semua pengelolaan jadwal dan penugasan berada di `/admin/schedules`.
- **Setiap angka dapat ditelusuri.** Kartu ringkasan membuka daftar yang sudah terfilter, bukan halaman informasi baru tanpa aksi.
- **Peta adalah referensi.** Label dan penempatan navigasi tidak boleh menjanjikan pelacakan langsung.

### 5.2 Arsitektur dashboard supervisor

```mermaid
flowchart LR
    Login[Masuk supervisor] --> Shell[AppShell]
    Shell --> Ops[Operasional]
    Shell --> Config[Konfigurasi]
    Shell --> Audit[Laporan & audit]

    Ops --> Beranda[Beranda<br/>/overview]
    Ops --> Insiden[Insiden<br/>/incidents]
    Ops --> Jadwal[Jadwal<br/>/admin/schedules]
    Ops --> Personel[Personel & Tugas<br/>/admin/duty]
    Ops --> Patroli[Patroli<br/>/admin/patrol]
    Ops --> Peta[Peta lokasi & gedung<br/>/map]

    Beranda -->|drill-down status| Jadwal
    Beranda -->|urgent / ack| Insiden
    Beranda -->|personel| Personel
    Personel -->|buka patroli| Patroli
    Patroli --> DetailPatroli[Detail patroli<br/>/admin/patrol/:id]
    Jadwal -->|tautan sesi| DetailPatroli
    Insiden --> DetailInsiden[Detail insiden<br/>/incidents/:id]

    Config --> Shift[Shift]
    Config --> Rute[Rute]
    Config --> Checkpoint[Titik checkpoint]
    Config --> QR[QR code]
    Config --> Gedung[Gedung & direktori]
    Config --> Zona[Zona]
    Config --> Pengguna[Pengguna]
    Config --> Perangkat[Perangkat]
    Config --> Pengaturan[Pengaturan]

    Audit --> Laporan[Laporan<br/>/admin/reports]
    Audit --> Wajah[Review wajah]
    Audit --> Log[Audit log]
```

### 5.3 Perubahan navigasi dashboard

| Grup | Label saat ini | Label rekomendasi | Path | Klasifikasi | Catatan |
| --- | --- | --- | --- | --- | --- |
| Operasional | Overview | Beranda | `/overview` | Improve | Judul dan eyebrow memakai `Beranda`; subjudul tetap ringkasan operasi hari ini |
| Operasional | Insiden | Insiden | `/incidents` | Improve | Tambah filter prioritas dan status konfirmasi; pertahankan path |
| Operasional | Jadwal | Jadwal | `/admin/schedules` | Improve | Tetap kanonik; `/admin/assignments` tetap redirect |
| Operasional | Satpam Duty / `Satpam Duty` | Personel & Tugas | `/admin/duty` | Redesign | Isi berubah dari presence-only menjadi presence + konteks tugas |
| Operasional | Patroli | Patroli | `/admin/patrol` | Improve | Tambah breadcrumb penugasan dan tautan dari Personel & Tugas |
| Operasional | Peta | Peta lokasi & gedung | `/map` | Improve | Label jujur, keterangan `Referensi statis · bukan pelacakan langsung` |
| Konfigurasi | Shift, Rute, Titik checkpoint, QR code, Gedung, Direktori ruangan, Zona, Pengguna, Perangkat, Pengaturan | Tetap | Path yang ada | Existing | Jangan menambah item navigasi baru untuk kebutuhan desain ini |
| Laporan & audit | Review wajah, Laporan, Audit log | Tetap | Path yang ada | Existing | `Laporan` mendapat bagian eksekusi penugasan |

**Urutan sidebar yang direkomendasikan:** Beranda, Personel & Tugas, Jadwal, Patroli, Insiden, Peta lokasi & gedung. Urutan ini mencerminkan pertanyaan operasional: apa yang terjadi, siapa yang bertugas, apa rencananya, apa yang berjalan, apa yang mendesak, lalu referensi lokasi.

### 5.4 Arsitektur aplikasi mobile

```mermaid
flowchart TD
    Shell[MainShell<br/>dua tab: Peta · Tugas]
    Shell --> TabPeta[Tab Peta<br/>referensi lokasi]
    Shell --> TabTugas[Tab Tugas<br/>penugasan · duty · patroli · check-out]
    Shell --> Header[Header identitas<br/>presence · duty · sinkron]
    Shell --> Drawer[Drawer]

    Drawer --> Insiden[Semua Laporan Insiden]
    Drawer --> Urgent[Inbox Darurat]
    Drawer --> Profil[Profil & Verifikasi Wajah]
    Drawer --> Zona[Zona & Posko]
    Drawer --> Notif[Notifikasi]
    Drawer --> Rekap[Rekap Kinerja]
    Drawer --> Target[Target & Pencapaian]
    Drawer --> Sync[Status Sinkronisasi<br/>Pusat tindak lanjut]

    TabTugas --> DetailTugas[Kartu jadwal dan penugasan]
    DetailTugas --> PatroliAktif[Patroli aktif<br/>scan QR · checklist · bukti]
    TabTugas --> FormLaporan[Laporkan Insiden<br/>foto melekat pada laporan utama]
    Insiden --> DetailInsiden[Detail insiden<br/>status · konfirmasi · penerima]
    Urgent --> DetailInsiden
```

### 5.5 Perubahan informasi mobile

| Destinasi | Target kanonik | Klasifikasi | Aturan |
| --- | --- | --- | --- |
| Tab 1 | `Peta` | Existing | Tetap referensi; tidak menambah klaim live |
| Tab 2 | `Tugas` | Existing + Improve | Satu-satunya tempat mulai tugas, mulai patroli, menyelesaikan putaran, check-out |
| Drawer `Jadwal & Tugas` | Membuka tab `Tugas` | Improve | Tidak boleh membuka `DutyHomeScreen` legacy yang mendorong `PatrolScreen` |
| Drawer `Semua Laporan Insiden` | `IncidentFeedScreen` kanonik | Existing | Filter mengikuti enam status kanonik |
| Drawer `Inbox Darurat` | `UrgentInboxScreen` kanonik | Improve | Aksi konfirmasi hanya untuk penerima yang belum konfirmasi |
| Drawer `Status Sinkronisasi` | Pusat sinkronisasi baru | New | Menampilkan state, jumlah, alasan penolakan, dan aksi aman |
| Entrance patroli legacy | Tidak ada di navigasi | Pending decision / retire | Kode dapat dipertahankan sementara, tetapi tidak boleh dapat dijangkau pengguna |

### 5.6 Pemetaan paritas lintas platform

| Konsep | Dashboard | Mobile | Aturan tampilan |
| --- | --- | --- | --- |
| Presence | Personel & Tugas, Beranda | Header identitas | Selalu berlabel `Online`/`Offline` dengan waktu terakhir terlihat |
| Duty | Personel & Tugas, Patroli | Tab Tugas, header | Status sesi dan aksi; tidak pernah digabung dengan presence |
| Penugasan | Jadwal, Beranda, Laporan | Kartu jadwal di tab Tugas | Status turunan read-only, label sama |
| Patroli | Patroli, Detail patroli | Panel patroli aktif | Putaran, status, force-complete hanya supervisor |
| Insiden | Daftar/detail insiden | Feed/detail/urgent | Enam status kanonik, ack terpisah, hanya penerima dapat konfirmasi |
| Sinkronisasi | Tidak ada kontrol langsung | Banner, header, pusat sinkronisasi | Jangan mengklaim status perangkat di dashboard tanpa sinyal server |
| Lokasi | Peta statis; detail insiden menampilkan koordinat bila ada | Peta referensi; GPS best-effort pada laporan/checkpoint | Tidak ada pelacakan langsung |

---

## 6. Supervisor Dashboard Blueprint

### 6.1 Kerangka dan kepadatan informasi

Dashboard mempertahankan `AppShell.vue`, sidebar gelap/terang, dan permukaan glass yang sudah ada. Perubahan utama adalah kepadatan informasi operasional: satu strip kesiapan shift di atas, pasangan metrik yang tidak ambigu, antrean perhatian yang dapat ditelusuri, lalu detail yang lebih dalam.

- **Lebar konten:** maksimal mengikuti kontainer yang ada; grid KPI memakai `kpi-grid`, panel detail memakai `card` dan `overview-layout`.
- **Hierarki:** aksi dan angka penting di atas; detail pendukung di bawah. Hindari kartu dekoratif baru.
- **Waktu data:** setiap layar menampilkan `Diperbarui <waktu>` dari payload atau waktu fetch. Jangan menampilkan label `live` atau `real-time`.
- **Warna:** hanya semantik yang sudah ada: hijau untuk selesai/berhasil, biru untuk informasi/aktif, amber untuk perhatian/proses, merah untuk gagal/ditolak/urgent, netral untuk belum mulai/ditutup. Setiap badge wajib memiliki ikon dan teks.

### 6.2 Beranda (`/overview`)

**Tujuan:** menjawab `Apa yang perlu saya perhatikan sekarang?` untuk shift berjalan.

| Zona | Isi | Sumber/ketergantungan | Perilaku |
| --- | --- | --- | --- |
| Topbar | `Beranda`, subjudul `Ringkasan operasi keamanan hari ini`, `Diperbarui ...`, tombol `Segarkan` | Pola `PageTopbar` + `generated_at` | Saat memuat ulang, tombol menampilkan spinner dan nonaktif tanpa menggeser layout |
| Strip kesiapan shift | Tujuh hitungan: Belum mulai, Sedang bertugas, Sedang patroli, Selesai, Terlewat, Tidak lengkap, Dibatalkan | Ringkasan eksekusi penugasan hari ini dari `AssignmentProgressService::summary()`; perlu field additive di payload overview | Setiap hitungan adalah tautan ke `/admin/schedules` dengan filter tanggal dan status; status nol tetap tampil dengan gaya redup |
| KPI utama | Kartu utama: `Petugas online`, `Petugas bertugas`, `Patroli hari ini`, `Urgent belum dikonfirmasi`, `Perlu review wajah` | `on_duty` (payload presence saat ini, bukan sesi duty), konteks duty/patroli, `patrol_today`, `urgent`, `review_queue_count` | `Petugas online` dan `Petugas bertugas` adalah dua metrik terpisah, bukan satu kartu gabungan yang ambigu |
| Prioritas perhatian | Daftar terurut: urgent belum dikonfirmasi, penugasan terlewat/tidak lengkap, review wajah, perangkat pending/dicabut/tidak aktif | Payload overview + ringkasan penugasan | Setiap baris memiliki ikon, teks alasan, angka, dan tautan; jangan hanya mengandalkan warna |
| Sedang berjalan | Sesi patroli aktif dengan nama petugas, rute, putaran, checkpoint terakhir bila tersedia, tautan detail | `patrol_today.sessions` / patroli aktif | Batasi 5 item teratas lalu tautan `Lihat semua patroli` |
| Insiden urgent | Daftar insiden urgent aktif dengan nomor laporan, waktu, dan `Konfirmasi n/m` | `urgent.incidents` | Tautan ke detail insiden; badge konfirmasi memakai ikon dan teks |
| Akses cepat | `Peta lokasi & gedung`, `Insiden`, `Patroli`, `Personel & Tugas`, `Jadwal`, `QR code` | Rute yang ada | Hapus label `Peta` polos; ganti `Satpam Duty` menjadi `Personel & Tugas` |

**Aturan tampilan:**

- Jangan menampilkan `Petugas online` seolah-olah itu `Petugas bertugas`. Subjudul kartu wajib menjelaskan: `Aplikasi online` vs `Sesi tugas aktif`. Payload `on_duty` adalah nama field lama untuk presence; jangan dipetakan ke `Petugas bertugas`.
- Jika data ringkasan eksekusi belum tersedia karena backend belum diperbarui, tampilkan panel dengan `Ringkasan penugasan belum tersedia` dan tautan ke Jadwal. Jangan menampilkan angka nol palsu.
- Jika `Terlewat` atau `Tidak lengkap` lebih dari nol, letakkan di atas daftar perhatian setelah urgent.
- Saat polling atau refresh gagal, pertahankan data terakhir dan tampilkan `Data terakhir pukul ... · gagal memperbarui` dengan tombol `Coba lagi`.
- Frekuensi refresh mengikuti keputusan Q-07; gunakan perilaku polling yang ada dan jangan mengklaim real-time.

### 6.3 Jadwal dan penugasan (`/admin/schedules`)

Halaman ini adalah workspace penugasan utama. Detail interaksi ada di Bagian 8.

| Zona | Isi | Perubahan |
| --- | --- | --- |
| Header | `Jadwal`, subjudul `Kelola jadwal dan penugasan petugas`, tombol `Tambah jadwal` | Pertahankan istilah yang sudah ada |
| Kalender dan daftar hari | Pemilih tanggal dan daftar jadwal hari terpilih | Pertahankan |
| Filter eksekusi | Chip/segmen status turunan: Semua, Belum mulai, Sedang bertugas, Sedang patroli, Selesai, Terlewat, Tidak lengkap, Dibatalkan | Baru; menerima query drill-down dari Beranda dan Laporan |
| Kartu jadwal | Shift, jam, status jadwal, ringkasan penugasan, aksi `Terbitkan`, `Batalkan`, `Hapus` | Tombol nonaktif harus disertai alasan |
| Area penugasan inline | Nama petugas, badge status turunan, daftar rute dengan `n/target putaran`, indikator `Patroli berjalan`, tautan sesi patroli, waktu mulai/selesai, aksi `Tambah petugas`, `Edit rute`, `Batalkan` | Pertahankan inline expansion; tambahkan chip kunci dan empty state yang menjelaskan langkah berikutnya |
| Modal jadwal | Shift, tanggal, petugas opsional, jam dan toleransi, catatan | Pertahankan modal yang ada; validasi inline |
| Modal penugasan | Petugas (mode tambah, boleh lebih dari satu), baris rute + target putaran, aksi tambah/hapus rute | Modal adaptif; pilih banyak petugas membuat penugasan individual terpisah dengan rute/target sama; lihat Bagian 8 |

### 6.4 Personel & Tugas (`/admin/duty`)

Halaman ini menggantikan `Satpam Duty` yang hanya menampilkan presence.

**Tujuan:** menjawab `Siapa yang online, siapa yang bertugas, dan apa konteks pekerjaannya?`

| Kolom | Contoh tampilan | Sumber |
| --- | --- | --- |
| Petugas | Nama + username + perangkat | Presence / admin duty context |
| Presence | `Online · 2 mnt lalu` (ikon sinyal), `Offline · 14 mnt lalu` | Presence dengan freshness |
| Status penugasan | Badge turunan: `Sedang bertugas`, `Sedang patroli`, `Belum mulai`, `Selesai`, `Terlewat`, `Tidak lengkap`, `Dibatalkan` | `AssignmentProgressService` atau payload admin |
| Rute aktif | Nama rute + `Putaran 2/3` | Sesi patroli aktif |
| Aktivitas terakhir | `Titik A · 08.14` atau `Belum ada aktivitas` | Event/checkpoint terakhir bila tersedia |
| Aksi | Tautan `Lihat patroli` atau `Lihat jadwal` | Rute detail yang ada |

**Aturan:**

- Tampilkan semua petugas yang relevan, bukan hanya presence online, agar petugas `Sedang bertugas` dengan presence tidak segar tetap terlihat. Kelompokkan atau tandai `Online`, `Bertugas`, `Perlu perhatian`.
- Contoh baris khusus:
  - Online tanpa tugas: `Online, belum mulai tugas`.
  - Tugas aktif tanpa presence segar: `Sedang bertugas · presence tidak segar`.
  - Patroli aktif: `Sedang patroli · Rute A · putaran 2/3`.
  - Terlewat: `Terlewat · jendela waktu berakhir tanpa sesi tugas`.
- Filter: `Semua`, `Online`, `Sedang bertugas`, `Patroli berjalan`, `Perlu perhatian`. Pencarian nama, username, atau perangkat.
- Jika endpoint admin belum menyediakan konteks penugasan (Q-05), tampilkan kolom dengan state `Konteks tugas belum tersedia` dan tautan ke Jadwal, bukan menyimpulkan dari presence.
- Jangan pernah menampilkan koordinat presence sebagai peta pelacakan langsung.

### 6.5 Workspace insiden (`/incidents`, `/incidents/:id`)

**Daftar insiden:**

- Pertahankan statistik ringkas dan pencarian.
- Filter status: Semua, Terkirim, Diterima, Dalam proses, Selesai, Ditutup, Ditolak. Hitungan per status harus berasal dari filter yang sama.
- Tambahkan filter prioritas: Semua, Mendesak, Tinggi, Normal, Rendah (sesuai data prioritas).
- Tambahkan filter `Perlu konfirmasi` hanya jika payload daftar memuat informasi penerima/ack (Q-04). Jika tidak tersedia, tampilkan hitungan ack hanya pada insiden urgent di mana data tersedia, atau refresh detail saat kartu dibuka.
- Kartu urgent menampilkan `Konfirmasi 2/3` dengan ikon dan teks; ini adalah ringkasan penerima, bukan status insiden.
- Polling 15 detik yang ada harus mempertahankan posisi gulir, filter, dan pencarian. Jangan menutup modal saat data diperbarui.

**Detail insiden:**

Urutan blok yang direkomendasikan:

1. Header: nomor laporan, judul, badge status insiden, badge prioritas, tombol `Kembali`.
2. Ringkasan fakta: pelapor, ruangan, kategori, waktu diterima server, waktu perangkat, deskripsi.
3. Lokasi: tampilkan koordinat dan/atau label gedung/ruang jika ada; jangan tampilkan peta pin real-time.
4. Lampiran dan bukti: galeri foto utama, dokumen, media tindakan.
5. Tindakan cepat: `Ubah status`, `Ubah prioritas`, `Tindak lanjut`, `Catat tindakan`, `Buat PDF`.
6. Penerima broadcast: daftar penerima dengan state `Antre`, `Terkirim`, `Gagal`, `Sudah dikonfirmasi`, waktu konfirmasi.
7. Tindak lanjut insiden: state terpisah dari penugasan jadwal. Gunakan judul `Tindak lanjut insiden`, bukan `Penugasan satpam`.
8. Timeline tindakan dan perubahan status.
9. Dokumen dan zona penutupan/penolakan, hanya untuk supervisor sesuai izin.

**Pemisahan aksi triage:**

- Tombol `Ubah status` membuka modal `Ubah status insiden` dengan pilihan status valid saja. Jika transisi memerlukan alasan (misalnya tolak, tutup, buka kembali), field alasan muncul dan wajib.
- Tombol `Ubah prioritas` membuka modal `Ubah prioritas` dengan alasan wajib.
- Jika produk menyetujui endpoint triage atomik, modal gabungan boleh menampilkan dua bagian dengan satu tombol simpan dan satu transaksi. Hingga itu, jangan memanggil dua endpoint secara berurutan lalu mengklaim `Tersimpan` bila salah satu gagal.
- Status `rejected` dan aksi penutupan tetap di area terpisah dengan gaya destruktif dan penjelasan audit.

### 6.6 Patroli (`/admin/patrol`, `/admin/patrol/:id`)

- Daftar patroli menampilkan petugas, rute, penugasan terkait, nomor putaran, status sesi, dan waktu. Tambahkan filter status dan tautan breadcrumb `Jadwal / Penugasan / Rute`.
- Detail patroli mempertahankan timeline checkpoint, event, bukti, review wajah, dan force-complete beralasan.
- Tampilkan status penugasan turunan di header detail tanpa kontrol edit status.
- Modal `Hentikan patroli oleh supervisor` memuat nama petugas, rute, putaran, konsekuensi (`Sesi ditutup sebagai dihentikan supervisor`), field `Alasan wajib`, dan tombol destruktif `Hentikan patroli`. Setelah sukses, tampilkan `Patroli dihentikan supervisor · alasan tercatat`.
- Jangan menawarkan tombol force-complete bila sesi sudah selesai atau sudah dihentikan.

### 6.7 Laporan (`/admin/reports`)

- Pertahankan filter tanggal, pengelompokan, gedung, rute, dan petugas, serta `Ekspor CSV`.
- Tambahkan bagian `Eksekusi penugasan` setelah KPI utama dan sebelum rincian insiden:
  - Ringkasan: Total penugasan, Selesai, Sedang berjalan, Belum mulai, Terlewat, Tidak lengkap, Dibatalkan.
  - Tabel per petugas/rute: Petugas, Rute, Target putaran, Putaran selesai, Jumlah sesi, Status turunan, Catatan override.
  - Tabel mengikuti semua filter aktif dan menampilkan state kosong `Tidak ada penugasan pada filter ini`.
- Kolom CSV baru: status turunan, target putaran, putaran selesai, jumlah sesi, alasan force-complete bila ada. Jangan menghapus kolom lama.
- Pastikan angka laporan sama dengan ringkasan Beranda untuk filter tanggal yang sama. Bila berbeda karena definisi periode, jelaskan label periode.

### 6.8 Peta lokasi & gedung (`/map`)

- Ganti judul/label menjadi `Peta lokasi & gedung`.
- Tampilkan keterangan tetap: `Referensi lokasi dan denah gedung · bukan pelacakan langsung`.
- Hapus dari kelompok aksi cepat operasional atau beri ikon/label referensi. Jangan menambah pin petugas, jejak rute, atau insiden live sampai backend telemetry dan persetujuan privasi tersedia.
- Jika nanti overlay disetujui, itu merupakan proposal terpisah dengan klasifikasi **Pending decision**, bukan bagian rilis ini.

### 6.9 Kesiapan state dashboard

Setiap layar supervisor wajib memiliki state berikut:

| State | Perilaku |
| --- | --- |
| Memuat | Gunakan `LoadingState` atau skeleton tanpa mengubah tinggi layout secara mendadak |
| Kosong | Jelaskan mengapa kosong dan langkah berikutnya, misalnya `Belum ada penugasan hari ini · Tambah jadwal` |
| Gagal | `ErrorState` inline dengan tombol `Coba lagi`; data terakhir dipertahankan bila memungkinkan |
| Sebagian | Tampilkan bagian yang berhasil dan tandai bagian yang gagal, misalnya `Ringkasan penugasan belum tersedia` |
| Kedaluwarsa | Tampilkan waktu pembaruan terakhir dan tombol `Segarkan`, bukan status palsu |
| Sukses aksi | Pesan konkret: apa yang berubah, siapa yang terdampak, kapan perubahan terlihat |
| Izin | Gunakan `PermissionDenied` / `ReadOnlyNotice` yang ada untuk kontrol yang tidak tersedia |

---

## 7. Flutter Mobile Blueprint

### 7.1 Prinsip pengalaman mobile

- **Satu jalur tugas:** tab `Tugas` adalah satu-satunya tempat memulai tugas, memulai patroli, menyelesaikan putaran, dan check-out.
- **Satu aksi primer per kondisi:** dock aksi tunggal di bagian bawah harus menampilkan aksi yang benar-benar dapat dilakukan saat itu.
- **Tidak ada aksi mustahil:** jangan tampilkan `Konfirmasi` bagi non-penerima, `Mulai patroli` saat sudah ada patroli berjalan, atau `Check-out` saat patroli aktif.
- **Offline transparan:** simpan lokal tidak pernah diberi label `Tersinkron` atau `Terkirim ke server` sebelum receipt server diterima. `connection_state` dan `sync_state` adalah dua dimensi terpisah sesuai Bagian 11.
- **Istilah konsisten:** `Mulai tugas`, `Mulai patroli`, `Berjalan`, `Selesai`, `Selesaikan Putaran`, `Putaran`, `Check-out`, `Tersimpan di perangkat`, serta target copy `Siaga`/`Tidak siaga` (Q-12). Sampai Q-12 disetujui, pertahankan label lama; backend tetap memakai presence `online`/`offline`.

### 7.2 Shell, header, dan presence

| Elemen | Isi | Aturan |
| --- | --- | --- |
| Header identitas | Nama, peran, presence | Presence berelevansi dengan label `Online · <waktu>` / `Offline`; bukan status tugas |
| Indikator tugas | `Belum mulai tugas`, `Sedang bertugas`, `Sedang patroli`, atau `Selesai` | Diambil dari state duty/patroli lokal yang disinkronkan; tidak menggantikan presence |
| Penghitung urgent | Jumlah urgent yang memerlukan perhatian | Muncul hanya bila lebih dari nol; tetap dapat dibuka non-penerima untuk melihat |
| Indikator sinkron | Ikon + teks dua dimensi | Tampilkan `connection_state` dan `sync_state` sesuai Bagian 11; ketuk untuk membuka pusat sinkronisasi |
| Dua tab | `Peta` dan `Tugas` | Pertahankan struktur dua tab |
| Drawer | `Jadwal & Tugas`, `Semua Laporan Insiden`, `Inbox Darurat`, `Zona & Posko`, `Notifikasi`, `Rekap Kinerja`, `Target & Pencapaian`, `Profil & Verifikasi Wajah`, `Status Sinkronisasi` | `Jadwal & Tugas` harus membuka tab `Tugas`, bukan layar legacy |
| Sakelar presence | Label lama sampai Q-12 disetujui; target copy `Siaga`/`Tidak siaga` (memetakan presence backend `online`/`offline`) | Jika dimatikan saat ada tugas aktif, pertahankan dialog peringatan dengan istilah presence yang netral: `Masih ada tugas aktif. Patroli tidak bisa dimulai sampai presence aktif lagi.` Setelah Q-12 disetujui, copy boleh memakai `Siaga`. Jangan menyamakan sakelar dengan status tugas. |

**Aturan penting:** Target copy `Siaga` di sakelar (setelah Q-12 disetujui) adalah presence aplikasi (backend `online`), bukan status tugas. Presence segar diperlukan untuk mulai duty dan menjadi sumber penerima SOS; penerima siaran urgent berasal dari snapshot sesi duty aktif, bukan dari presence. `Sedang bertugas` adalah status sesi duty. Rekomendasi copy Q-12 mengganti label lama `On Duty`/`Off Duty` menjadi `Siaga`/`Tidak siaga`; sampai disetujui, pertahankan label lama sambil tetap memisahkan maknanya. Chip status tugas di dekatnya wajib memakai frasa `Sedang bertugas` atau `Belum mulai tugas`. Jangan menulis `Online` atau `Siaga` di badge yang sama dengan `Sedang bertugas`.

### 7.3 Tab Tugas dan kartu penugasan

Urutan di dalam tab:

1. **Ringkasan aktif:** jika ada duty aktif, tampilkan `Sedang bertugas`, waktu mulai, daftar rute, dan kontrol `Check-out` hanya bila tidak ada patroli berjalan.
2. **Daftar kartu jadwal:** dikelompokkan hari ini, lalu tanggal lain bila ada. Status koneksi dan status data ditampilkan terpisah pada indikator header dan kartu, tidak digabung menjadi satu badge tunggal.
3. **Panel patroli aktif:** hanya saat patroli berjalan, berisi rute, putaran, progres checkpoint, dan `Selesaikan Putaran`.
4. **Dock aksi tunggal:** aksi transformatif sesuai state (`Geser untuk presence`, `Mulai tugas`, `Mulai patroli`, `Selesaikan Putaran`, `Check-out`). Copy `Geser untuk Siaga` hanya dipakai setelah Q-12 disetujui.

**Struktur kartu jadwal/penugasan:**

```text
┌─────────────────────────────────────────────┐
│ Shift Malam · 22.00 s.d. 06.00              │
│ Status tugas: Belum mulai tugas   [ikon]   │
│ Data: Tersinkron · 21.55                    │
├─────────────────────────────────────────────┤
│ Rute A · 0/3 putaran                        │
│   [Mulai patroli]                           │
│ Rute B · 2/2 putaran              [✓ Selesai]│
├─────────────────────────────────────────────┤
│ [ Aksi primer sesuai state                  ]│
└─────────────────────────────────────────────┘
```

**Aturan kartu:**

- Badge status penugasan diturunkan dari server atau state lokal yang dipetakan: `Belum mulai`, `Sedang bertugas`, `Sedang patroli`, `Selesai`, `Terlewat`, `Tidak lengkap`, `Dibatalkan`. Jangan menampilkan status manual yang dapat diedit.
- Bila target putaran tercapai: badge `Selesai`, tidak ada tombol `Ulangi`.
- Bila patroli berjalan: rute menampilkan `Berjalan`; tombol `Mulai patroli` untuk rute lain tidak tersedia selama ada patroli aktif (satu patroli berjalan per duty).
- Bila rute/target terkunci karena sesi tugas sudah dimulai: tampilkan ikon kunci dan teks `Rute dan target dikunci karena tugas sudah dimulai`. Jangan menampilkan kontrol edit di mobile.
- Bila `Mulai tugas` tidak memenuhi syarat: tombol tetap terlihat nonaktif dengan alasan spesifik di bawahnya: `Aktifkan presence terlebih dahulu` (target copy `Aktifkan Siaga terlebih dahulu` setelah Q-12), `Di luar jendela waktu`, `Jadwal belum diterbitkan`, atau `Mulai tugas memerlukan koneksi` (sampai Q-02 diputuskan).
- Bila server menolak mulai tugas setelah sinkron: tampilkan alasan penolakan pada kartu, bukan hanya snackbar. Contoh: `Tugas tidak dapat dimulai: di luar jendela waktu`.
- Jika item sedang menunggu sinkron, jangan tampilkan sebagai gagal; tampilkan state `Menunggu sinkronisasi` dan aksi yang belum dapat dilakukan sampai konfirmasi server bila aksi tersebut bergantung server.

### 7.4 Navigasi drawer dan pensiun legacy

- Hapus tautan pengguna ke `DutyHomeScreen` dan `PatrolScreen` legacy (F-09). Drawer `Jadwal & Tugas` membuka tab `Tugas`; `Rekap Kinerja` dan `Target & Pencapaian` tetap dapat membuka layar yang ada.
- Jangan menghapus file legacy pada rilis UI pertama bila masih direferensikan test atau kode internal. Pertama, lepaskan dari seluruh navigasi dan pastikan tidak ada push tersembunyi dari `DutyHomeScreen`.
- Setelah test dan telemetry penggunaan menunjukkan tidak ada akses, lakukan pembersihan terpisah.
- Semua label status insiden dan filter menggunakan modul konstanta tunggal, bukan string tersebar.

### 7.5 Mobile incident surfaces (ringkas)

Detail lengkap di Bagian 10 dan 14.

- **Feed:** subjudul `Laporan insiden yang dapat Anda lihat`; indikator cache bila menampilkan data lokal; chip filter `Semua`, `Darurat`, `Diproses`, `Selesai` dengan `Diproses` mencakup `verified` + `in_progress` setelah Q-09 disetujui. Jika belum, chip dapat menampilkan status eksplisit tanpa ambiguitas.
- **Form laporan:** judul `Laporkan Insiden`; foto adalah bagian dari laporan utama; GPS best-effort diambil untuk semua laporan; simpan lokal dengan pesan `Laporan tersimpan lokal, akan tersinkron saat online`.
- **Detail insiden:** status kanonik dan state konfirmasi ditampilkan terpisah. Tombol `Akui insiden` hanya muncul bila `canAcknowledge` benar.
- **Inbox Darurat:** hanya penerima belum konfirmasi yang melihat `Konfirmasi`; penerima sudah konfirmasi melihat `Sudah dikonfirmasi`; non-penerima melihat `Bukan penerima · hanya dapat melihat`. Tombol `SOS` tetap menonjol dan mengikuti aturan backend.

### 7.6 Aksesibilitas dan ergonomi mobile

- Target sentuh minimal 44 x 44 dp untuk semua tombol dan ikon aksi.
- Status memakai ikon + teks; `StatusChip` sudah menyertakan ikon dan semantik, pertahankan pola tersebut.
- Jangan menaruh aksi destruktif (`Check-out` saat ada tugas, `Batalkan`) dalam jangkauan jempol tanpa dialog konfirmasi.
- Hormati `MediaQuery.disableAnimationsOf(context)` dan preferensi reduced motion yang sudah ada.
- Teks tombol tidak boleh terpotong pada lebar 360 dp; gunakan label pendek yang disepakati dan `TextOverflow` hanya untuk metadata, bukan aksi.

---

## 8. Assignment Management UX

Penugasan adalah alur dengan prioritas tertinggi karena menentukan apakah petugas menerima jadwal, rute, target, dan apakah pekerjaan lapangan tercatat. Desain harus mengurangi kesalahan input tanpa menambah langkah yang tidak perlu.

### 8.1 Perbandingan alternatif pola interaksi

Kriteria penilaian: kompleksitas operasional (banyak rute, target putaran, banyak petugas), pencegahan kesalahan, konteks jadwal, kebutuhan validasi, dan biaya implementasi pada komponen yang ada.

| Kriteria | Modal | Drawer | Halaman khusus | Wizard | Edit inline langsung |
| --- | --- | --- | --- | --- | --- |
| Kecocokan dengan kompleksitas penugasan | **Tinggi**: cukup untuk 1 petugas + beberapa rute; fokus dan validasi terkumpul | Sedang: ruang vertikal lebih panjang, tetapi baris rute dan selector dapat terpotong di layar pendek | Tinggi untuk bulk edit, tetapi berat untuk tugas harian | Sedang: baik untuk pertama kali, berlebihan untuk edit cepat | Rendah untuk baris rute/target; rawan klik tidak sengaja |
| Konteks jadwal tetap terlihat | Ya, jika modal tidak menutup seluruh halaman dan judul memuat konteks jadwal | Ya | Tidak; pengguna meninggalkan halaman jadwal | Ya, tetapi langkah menutupi konteks | Ya |
| Pencegahan kesalahan | Tinggi dengan validasi dan satu tombol simpan | Tinggi | Tinggi | Tinggi | Rendah, terutama untuk target putaran dan tombol hapus |
| Kebutuhan menambah banyak petugas | Sedang: multi-select petugas sudah didukung | Sedang | Tinggi | Tinggi | Rendah |
| Biaya perubahan dari implementasi sekarang | **Rendah**: `ModalDialog.vue` sudah ada | Sedang: belum ada pola drawer form yang konsisten | Tinggi: rute baru, state navigasi, redirect | Sedang: komponen stepper baru | Sedang: butuh mode edit per baris dan penguncian |
| Risiko regresi | Rendah | Sedang | Tinggi | Sedang | Tinggi |

### 8.2 Keputusan pola: inline expansion + modal adaptif

**Pilihan:** pertahankan halaman `Jadwal` sebagai workspace, tampilkan daftar penugasan secara **inline** di dalam kartu jadwal yang diperluas, dan gunakan **modal adaptif** untuk menambah atau mengedit penugasan.

- Di desktop (>= 960 px), modal `size="lg"` tetap terpusat. Di layar kecil (<= 768 px), modal menjadi lembar layar penuh dengan header lengket dan tombol aksi di bawah.
- Modal tambah penugasan dapat memilih beberapa petugas sekaligus, menyalin rute default shift, dan menerapkan target per rute. Memilih beberapa petugas membuat **penugasan individual terpisah** dengan `assignment_id`, sesi duty, progres rute, dan siklus patroli masing-masing; semua petugas terpilih menerima rute dan target yang sama. Modal edit hanya untuk satu petugas dan rute; field rute/target dikunci bila sesi tugas sudah dimulai.
- **Semantik batch dan batas API:** Implementasi dashboard saat ini mengirim `guard_user_ids` lalu memanggil `POST /admin/assignments` untuk setiap petugas secara paralel (`Promise.all`) dengan payload `routes` yang sama; server menerima satu `guard_user_id` per permintaan. Jalur pembuatan jadwal (`POST /admin/schedules` dengan `guard_user_ids[]`) berbeda: server membuat beberapa penugasan dalam satu transaksi. Jangan mencampur kedua jalur. Untuk penambahan penugasan, UI tidak boleh menjanjikan atomisitas, rollback penuh, atau rute/target berbeda per petugas. Kegagalan sebagian ditampilkan per petugas dan penugasan yang sudah dibuat tidak dihapus otomatis. Penugasan dengan rute/target berbeda per petugas dilakukan satu per satu melalui modal. Batch terdiferensiasi atau atomik memerlukan kontrak API additive dan persetujuan Q-11.
- Inline editing langsung tidak dipakai untuk mengubah rute/target karena rawan salah klik dan sulit menampilkan validasi per baris. Inline hanya untuk membaca, membuka modal, dan aksi status seperti `Terbitkan`, `Batalkan`, `Hapus`.
- Halaman khusus penugasan (`/admin/assignments/:id`) ditunda. Jika kebutuhan bulk edit lintas jadwal muncul, itu menjadi proposal terpisah dengan evaluasi sendiri.
- Wizard bukan pilihan utama. Untuk pengguna baru, tambahkan teks bantuan dan contoh di dalam modal, bukan langkah tambahan.

**Klasifikasi:** `Improve` untuk pola modal yang ada, `Improve` untuk inline expansion, `Pending decision` untuk kebutuhan bulk edit di luar cakupan.

### 8.3 Alur kerja supervisor

```mermaid
flowchart TD
    A[Buka Jadwal dan pilih tanggal] --> B{Filter status eksekusi?}
    B -- Ya --> B1[Daftar tersaring<br/>chip status aktif]
    B -- Tidak --> C[Lihat kartu jadwal]
    B1 --> C
    C --> D{Jadwal sudah ada?}
    D -- Belum --> E[Tambah jadwal]
    E --> E1[Isi shift · tanggal · jam · toleransi]
    E1 --> E2[Petugas opsional dan rute default shift]
    E2 --> F[Simpan draft]
    D -- Sudah --> G[Buka detail penugasan inline]
    F --> G
    G --> H{Tambah atau edit penugasan?}
    H -- Tambah --> I[Modal Tambah petugas<br/>satu/beberapa petugas · rute · target 1 s.d. 50<br/>penugasan individual terpisah]
    H -- Edit --> J{Ada sesi tugas?}
    J -- Belum --> K[Modal Edit rute penugasan]
    J -- Ya --> L[Field rute/target terkunci<br/>tampilkan alasan]
    I --> M[Validasi server per penugasan: overlap · rute aktif · petugas aktif]
    K --> M
    M -- Gagal --> N[Tampilkan error per field / ringkasan validasi]
    N --> I
    M -- Lolos --> O[Simpan · muat ulang jadwal]
    O --> P{Jadwal siap diterbitkan?}
    P -- Ya --> Q[Terbitkan · tampilkan dampak ke petugas]
    P -- Belum --> R[Tampilkan syarat yang belum terpenuhi]
```

### 8.4 Spesifikasi field modal penugasan

| Field | Wajib | Aturan | Contoh copy |
| --- | --- | --- | --- |
| Petugas | Ya saat tambah; read-only saat edit | Hanya petugas aktif; nonaktifkan petugas yang sudah ditugaskan atau tidak tersedia; dukung pilih banyak untuk membuat penugasan individual terpisah dengan rute/target yang sama; bukan penugasan tim atau batch atomik | `Pilih petugas` / `Tidak ada petugas aktif yang dapat ditugaskan` |
| Rute | Ya, minimal satu | Hanya rute aktif; urutan rute dipertahankan; rute duplikat dinormalkan oleh server atau ditolak dengan pesan | `Tambah rute` / `Belum ada rute pada penugasan ini` |
| Target putaran | Ya per rute | Bilangan bulat 1 s.d. 50; tampilkan `putaran` | `Target putaran` / `Target 1 s.d. 50 putaran` |
| Catatan penugasan | Tidak | Opsional bila field tersedia; jangan mengarang field baru | `Catatan (opsional)` |
| Konteks jadwal | Read-only | Tanggal, shift, jam | `Senin, 21 Desember 2026 · Shift Malam` |

**Validasi dan pesan:**

- Overlap petugas: `Petugas ini sudah memiliki penugasan yang beririsan pada waktu tersebut.` Tampilkan di atas baris petugas dan ringkasan validasi.
- Petugas nonaktif: `Petugas tidak aktif dan tidak dapat ditugaskan.`
- Rute kosong: `Pilih minimal satu rute.`
- Target di luar rentang: `Target putaran harus antara 1 dan 50.`
- Rute/target terkunci: `Rute dan target terkunci karena tugas sudah dimulai.` Tampilkan chip kunci pada kartu penugasan; field tetap terlihat read-only.
- Saat submit: tombol `Simpan penugasan` menampilkan `Menyimpan...` dan nonaktif; tidak boleh ada pemanggilan ganda.
- Jika sebagian petugas berhasil dan sebagian gagal dalam satu batch tambah, muat ulang daftar dan tampilkan `n petugas ditambahkan · m gagal: <alasan>` per petugas; jangan menutup modal bila masih ada kegagalan yang dapat diperbaiki. Penugasan yang sudah berhasil tetap ada karena setiap petugas adalah permintaan terpisah, bukan transaksi atomik.
- Petugas yang sudah ditugaskan pada jadwal yang sama ditolak server dengan `GUARD_ALREADY_ASSIGNED`; overlap waktu ditolak dengan `GUARD_SCHEDULE_OVERLAP`. Tampilkan pesan per petugas, bukan satu error generik.
- Rute berbeda per petugas tidak tersedia dalam satu pengiriman batch; arahkan supervisor membuat penugasan terpisah sampai kontrak Q-11 disetujui.

**Rekonsiliasi batch (Q-11):**

- Setiap petugas memiliki hasil sendiri: `dibuat` dengan `assignment_id`, `sudah ada` bila penugasan untuk petugas dan jadwal itu ditemukan, atau `gagal` dengan alasan.
- Bila permintaan berhasil di server tetapi respons hilang atau timeout, jangan langsung mengirim ulang. Muat ulang daftar penugasan jadwal (`GET /admin/assignments?schedule_id=...`) dan cocokkan `guard_user_id`. Bila sudah ada, tampilkan `sudah ada`, bukan `gagal`, dan jangan membuat duplikat.
- Retry hanya untuk petugas berstatus `gagal`, setelah rekonsiliasi. Jangan mengulang seluruh batch hanya karena satu permintaan gagal.
- Endpoint `POST /admin/assignments` saat ini tidak menerima idempotency key. Jangan mengasumsikan dukungan itu. Bila retry aman membutuhkannya, ajukan sebagai kontrak API additive A-14 dan tunggu persetujuan.

### 8.5 Aksi jadwal dan penugasan

| Aksi | Syarat | Copy sebelum aksi | Copy setelah sukses | Copy error yang dipetakan |
| --- | --- | --- | --- | --- |
| `Terbitkan` | Draft, minimal satu penugasan aktif | `Terbitkan jadwal ini? Petugas akan menerima jadwal saat sinkronisasi.` | `Jadwal diterbitkan · n petugas akan menerima jadwal saat sinkronisasi.` | `Minimal 1 penugasan aktif diperlukan untuk menerbitkan.` |
| `Batalkan` jadwal/penugasan | Tidak ada duty/patroli aktif | `Batalkan penugasan ini? Tindakan ini tidak dapat diurungkan.` | `Penugasan dibatalkan.` | `Tidak dapat dibatalkan: masih ada tugas atau patroli berjalan.` |
| `Hapus` | Jadwal batal tanpa penugasan aktif | `Hapus jadwal yang dibatalkan?` | `Jadwal dihapus.` | `Jadwal tidak dapat dihapus karena masih memiliki penugasan.` |
| `Edit rute` | Belum ada sesi tugas | `Ubah rute dan target hanya sebelum tugas dimulai.` | `Rute penugasan diperbarui.` | `Rute dan target terkunci karena tugas sudah dimulai.` |

Aturan tambahan:

- Tombol `Batalkan` boleh dinonaktifkan saat UI mengetahui ada tugas aktif, tetapi tetap tangani error backend bila data UI tertinggal.
- Setelah `Terbitkan`, `Batalkan`, atau `Hapus`, muat ulang data dan pertahankan filter aktif.
- Jangan menambahkan kontrol status eksekusi manual dalam bentuk apa pun.

### 8.6 Filter status eksekusi

Chip filter memakai status turunan: `Semua`, `Belum mulai`, `Sedang bertugas`, `Sedang patroli`, `Selesai`, `Terlewat`, `Tidak lengkap`, `Dibatalkan`. Semua label diambil dari `lib/assignmentStatus.ts` yang sudah ada. Filter harus dapat diisi dari query string agar tautan dari Beranda dan Laporan langsung membuka daftar tersaring.

---

## 9. Patrol Execution UX

### 9.1 Model mental petugas

Petugas harus memahami urutan sebagai satu perjalanan linear dengan satu cabang pengulangan putaran:

```mermaid
stateDiagram-v2
    [*] --> BelumMulai: Kartu jadwal diterima
    BelumMulai --> MenungguSyarat: Buka tab Tugas
    MenungguSyarat --> SedangBertugas: Mulai tugas diterima server
    SedangBertugas --> SedangPatroli: Mulai patroli
    SedangPatroli --> SedangPatroli: Selesaikan checkpoint / putaran berikutnya
    SedangPatroli --> SedangBertugas: Selesaikan Putaran terakhir rute
    SedangBertugas --> Selesai: Check-out dengan target terpenuhi
    SedangBertugas --> TidakLengkap: Check-out di bawah target
    SedangPatroli --> DihentikanSupervisor: Force-complete beralasan
    DihentikanSupervisor --> SedangBertugas: Sesi ditutup
    BelumMulai --> Terlewat: Jendela waktu berakhir tanpa sesi
    BelumMulai --> Dibatalkan: Penugasan dibatalkan
```

Status di atas adalah representasi UI dari nilai turunan; jangan menambah field status manual.

### 9.2 Mulai tugas

- Tombol `Mulai tugas` hanya muncul pada kartu yang memenuhi syarat lokal dan server.
- Bila presence belum aktif: tombol nonaktif dan helper default `Aktifkan presence terlebih dahulu`; copy `Aktifkan Siaga terlebih dahulu` hanya setelah Q-12 disetujui.
- Bila di luar jendela waktu: helper `Di luar jendela waktu · mulai tersedia pukul <waktu>` atau `Jendela waktu telah berakhir`.
- Bila offline dan Q-02 belum diputuskan: helper `Mulai tugas memerlukan koneksi` dan tombol nonaktif. Jangan mengantrekan duty start lalu menampilkan seolah sudah aktif.
- Saat ditekan: tombol berubah `Memulai tugas...`, nonaktif, dan tidak dapat ditekan ulang.
- Setelah server menerima: tampilkan `Sedang bertugas` pada kartu dan ringkasan aktif. Rute dan target terkunci dengan ikon kunci.
- Jika server menolak: tampilkan alasan di kartu, pertahankan data lokal, dan jangan membuat sesi satisfy palsu.

### 9.3 Mulai patroli dan putaran

- Tombol `Mulai patroli` tampil per rute yang belum memenuhi target.
- Jika ada patroli lain berjalan: tombol rute lain nonaktif dengan helper `Selesaikan patroli berjalan terlebih dahulu` (satu patroli berjalan per duty).
- Sebelum sesi dimulai, tampilkan dialog konfirmasi singkat: `Mulai patroli Rute A?` dengan isi `Putaran ke-<n> dari <target> akan dimulai.` Tombol `Batal` dan `Mulai patroli`.
- Saat berjalan, rute menampilkan badge `Berjalan`, bukan `Mulai patroli`. Jangan menampilkan tombol `Ulangi`.
- Panel patroli aktif menampilkan nama rute, `Putaran <n> dari <target>`, progres checkpoint (`<selesai>/<total> checkpoint`), checkpoint berikutnya, dan tombol `Selesaikan Putaran`.
- Tombol `Selesaikan Putaran` hanya aktif jika semua checkpoint wajib selesai; jika belum, tampilkan `Selesaikan semua checkpoint wajib terlebih dahulu` dan daftar checkpoint yang tersisa.
- Dialog konfirmasi: judul `Selesaikan putaran?`, isi `Semua checkpoint wajib sudah selesai. Putaran ini akan ditutup.`, tombol `Batal` dan `Selesaikan`.
- Setelah putaran selesai dan target belum tercapai: tampilkan `Putaran selesai · <completed>/<target> putaran` dan tombol `Mulai patroli` untuk putaran berikutnya.
- Setelah target tercapai: rute menampilkan badge `Selesai`; kartu penugasan menampilkan `Selesai` bila semua rute memenuhi target.
- Jika patroli dihentikan supervisor: tampilkan `Dihentikan supervisor` dengan alasan, waktu, dan langkah berikutnya. Kunci event baru untuk sesi tersebut.

### 9.4 Eksekusi checkpoint (scanner, checklist, bukti)

Alur yang sudah ada dipertahankan dengan penegasan state:

1. Petugas memilih `Scan QR` pada panel patroli aktif.
2. Kamera mendeteksi QR otomatis. Jika QR tidak valid atau bukan untuk rute/sesi: `QR tidak dikenali untuk rute ini` dengan tombol `Coba lagi`.
3. Setelah QR valid, tampilkan ringkasan titik: nama checkpoint, urutan, instruksi, status geofence. Jika di luar geofence, tampilkan peringatan best-effort yang jelas; jangan memblokir secara diam-diam tanpa penjelasan.
4. Checklist dibuka sebagai bottom sheet jika checkpoint memiliki item wajib. Tombol `Lanjutkan` nonaktif sampai item wajib diisi; tampilkan jumlah tersisa.
5. Ambil foto atau selfie sesuai konfigurasi checkpoint. Jika foto tidak dapat diambil, wajib pilih alasan ketidaktersediaan yang tersedia; jangan memalsukan bukti.
6. Saat capture, tampilkan status lokal `Tersimpan di perangkat · menunggu sinkronisasi` pada event. Jangan menampilkan `Tersinkron` sampai receipt server diterima.
7. Setelah selesai, kembali ke panel patroli aktif dengan progres checkpoint terbaru dan `Selesaikan Putaran` bila semua wajib selesai.
8. Foto preview dan kompresi tetap seperti yang ada. Jangan menambah jalur unggah foto di luar alur checkpoint.

### 9.5 Check-out dan status tidak lengkap

- `Check-out` hanya tampil di ringkasan tugas aktif ketika tidak ada patroli berjalan.
- Jika target semua rute belum terpenuhi dan petugas menekan `Check-out`, tampilkan dialog konsekuensi: `Target patroli belum terpenuhi. Tugas akan tercatat sebagai Tidak lengkap.` Tombol `Batal` dan `Tetap Check-out`.
- Jika patroli masih berjalan, kontrol check-out tidak tersedia. Di dekat area check-out, tampilkan `Selesaikan putaran atau hubungi supervisor sebelum check-out.`
- Setelah check-out berhasil, kartu menampilkan `Selesai` atau `Tidak lengkap` berdasarkan hasil server/lokal yang dipetakan. Jangan menampilkan `Selesai` jika target belum terpenuhi.
- Jika check-out antre offline dan memerlukan konfirmasi server, tampilkan state `Menunggu sinkronisasi` dan jangan menghapus bukti lokal.

### 9.6 Pemetaan istilah patroli

| Keadaan | Label UI | Aksi tersedia | Tidak boleh tampil |
| --- | --- | --- | --- |
| Belum ada duty | `Belum mulai tugas` | `Mulai tugas` atau `Geser untuk presence` (target copy `Geser untuk Siaga` setelah Q-12) | `Check-out`, `Selesaikan Putaran` |
| Duty aktif, tanpa patroli | `Sedang bertugas` | `Mulai patroli`, `Check-out` | `Mulai patroli` untuk rute yang sudah memenuhi target |
| Patroli berjalan | `Sedang patroli` / `Berjalan` | `Scan QR`, `Selesaikan Putaran` bila memenuhi syarat | `Mulai patroli` rute lain, `Check-out` |
| Target rute tercapai | `Selesai` | Rute lain bila belum capai, `Check-out` bila tidak ada patroli | `Ulangi`, `Mulai patroli` untuk rute itu |
| Duty selesai di bawah target | `Tidak lengkap` | Lihat ringkasan, hubungi supervisor | `Selesai`, kontrol edit status |
| Duty selesai memenuhi target | `Selesai` | Lihat ringkasan | Kontrol edit status |
| Dihentikan supervisor | `Dihentikan supervisor` | Lihat alasan, hubungi supervisor | Event baru untuk sesi itu |
| Jendela waktu lewat tanpa duty | `Terlewat` | Lihat jadwal | `Mulai tugas` |

---

## 10. Incident and Emergency UX

### 10.1 Siklus status insiden dan acknowledgement

**Status insiden** mengikuti enam nilai kanonik backend: `submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected`. **Acknowledgement** adalah state per penerima dan tidak mengubah status insiden. Transisi di bawah adalah usulan yang menunggu Q-01.

```mermaid
stateDiagram-v2
    [*] --> submitted: Petugas mengirim laporan
    submitted --> verified: Supervisor memverifikasi
    submitted --> rejected: Supervisor menolak (alasan wajib)
    verified --> in_progress: Supervisor memulai tindak lanjut
    verified --> rejected: Menunggu keputusan Q-01
    in_progress --> resolved: Supervisor menandai selesai
    resolved --> closed: Supervisor menutup
    resolved --> in_progress: Buka kembali (alasan wajib)
    closed --> in_progress: Buka kembali (alasan wajib, menunggu Q-01)
    rejected --> submitted: Buka kembali (alasan wajib, menunggu Q-01)
    note right of submitted
      Acknowledgement penerima disimpan terpisah.
      Acknowledgement tidak mengubah status insiden.
    end note
```

**Klasifikasi:** `Pending decision` untuk matriks transisi penuh (Q-01); `Improve` untuk pemisahan status dan acknowledgement.

**State acknowledgement penerima:**

| State | Kondisi | Label UI | Aksi |
| --- | --- | --- | --- |
| `not_recipient` | Tidak ada baris penerima untuk pengguna | `Bukan penerima · hanya dapat melihat` | Tidak ada tombol konfirmasi |
| `pending` | Penerima ada, belum konfirmasi | `Perlu konfirmasi` | `Konfirmasi` |
| `syncing` | Konfirmasi tersimpan lokal, menunggu sinkron | `Konfirmasi menunggu sinkronisasi` | Tidak ada klik ganda; detail alasan di pusat sinkronisasi |
| `acknowledged` | Server mencatat `acknowledged_at` | `Sudah dikonfirmasi · <waktu>` | Tidak ada aksi |
| `rejected` | Server menolak terminal | `Konfirmasi ditolak · perlu tindak lanjut` | `Lihat alasan`, `Segarkan data` |

**Sumber penerima siaran (terverifikasi backend):**

- **Urgent** (`IncidentService::create()` saat prioritas `broadcast_to_on_duty`, dan `changePriority()` bila belum ada penerima): snapshot baris `duty_sessions` berstatus `active` dengan `check_in_server_at` <= waktu diterima. Nama flag `broadcast_to_on_duty` mengacu pada sesi duty aktif, bukan presence. Pelapor dikecualikan, `incident_recipients.duty_session_id` diisi sesi duty, dan perangkat aktif dipilih. Presence online tidak diperiksa.
- **SOS** (`IncidentService::sos()`): snapshot `guard_presences` berstatus `online` dengan `last_seen_at` dalam 10 menit terakhir. Pelapor dikecualikan, perangkat aktif yang tertaut presence dipilih bila ada, dan `incident_recipients.duty_session_id` bernilai `null`.
- Status patroli bukan syarat penerima pada kedua alur. Petugas online tanpa duty dapat menerima SOS; petugas dengan duty aktif dapat menerima urgent meski presence tidak segar. Jangan menampilkan `Siaga` sebagai syarat penerima urgent.
- Kontrak ack saat ini belum seragam: `show()` membatasi `can_acknowledge` ke insiden urgent berstatus `submitted`, bukan pelapor, dan penerima belum ack; `acknowledge()` hanya memeriksa baris penerima. Jangan menambah guard baru sebelum aturan dipilih (Q-01).

### 10.2 Dashboard daftar insiden

- Status filter harus konsisten dengan label kanonik dan mengikuti status aktif di server.
- Tampilkan badge konfirmasi hanya pada insiden yang memiliki data penerima. Jangan menampilkan `0/0` seolah tidak ada penerima tanpa penjelasan.
- Indikator urgent di kartu menggunakan ikon dan teks, bukan garis warna saja.
- `Perlu konfirmasi` pada filter berarti penerima belum mengonfirmasi; jangan mencampurnya dengan status `submitted`.
- Saat data diperbarui oleh polling, badge konfirmasi dapat berubah tanpa mengubah filter atau posisi pengguna.

### 10.3 Detail insiden dan triage

**Aksi supervisor:**

| Aksi | Modal/field | Validasi | Hasil |
| --- | --- | --- | --- |
| `Verifikasi insiden` | Modal status: pilih `Diterima` | Transisi valid sesuai Q-01; catatan opsional | Status `verified`, timeline mencatat aktor dan waktu |
| `Mulai tindak lanjut` | Modal status: pilih `Dalam proses` | Transisi valid; catatan opsional | Status `in_progress` |
| `Tandai selesai` | Modal status: pilih `Selesai` | Transisi valid; catatan opsional | Status `resolved` |
| `Tutup insiden` | Modal status/penutupan | Alasan wajib bila kebijakan menetapkan; dokumen bila diperlukan | Status `closed` |
| `Tolak insiden` | Dialog destruktif terpisah | Alasan wajib; konfirmasi eksplisit | Status `rejected`, audit |
| `Buka kembali` | Modal status | Alasan wajib; hanya status yang diizinkan Q-01 | Status sesuai kebijakan |
| `Ubah prioritas` | Modal prioritas | Alasan wajib | Prioritas berubah, status tidak berubah |
| `Tindak lanjut` | Modal pilih petugas | Petugas aktif, belum ditugaskan pada insiden ini | Baris tindak lanjut baru |
| `Catat tindakan` | Modal jenis tindakan, catatan, lampiran | Jenis dari daftar yang ada; catatan sesuai jenis | Timeline bertambah |
| `Buat PDF` | Dialog konfirmasi | Izin supervisor | Dokumen baru muncul di daftar |

**Aturan triage:**

- Jangan meminta alasan perubahan prioritas saat pengguna hanya mengubah status, kecuali transisi tersebut memang mewajibkan alasan.
- Jika modal gabungan tetap dipakai atas persetujuan produk, simpan dalam satu permintaan atomik. Jika endpoint atomik belum tersedia, pecah menjadi dua aksi yang jelas dan jangan mengklaim keduanya berhasil bila hanya satu yang berhasil.
- Pilihan status hanya menampilkan transisi yang diizinkan. Sampai Q-01 dijawab, desain dapat menampilkan semua status server yang ada dengan peringatan `Perubahan status akan divalidasi server`, tetapi label larangan tidak boleh dikarang.
- Setelah sukses, perbarui data tanpa menutup posisi atau filter daftar yang mendasari; tampilkan pesan inline di halaman detail.
- Kesalahan validasi ditampilkan di `ValidationSummary` dan di dekat field; jangan hanya memakai alert browser.

### 10.4 Tindak lanjut insiden

- Ganti judul `Penugasan satpam` menjadi `Tindak lanjut insiden`.
- State tindak lanjut yang ditampilkan: `Ditugaskan`, `Diterima`, `Dikerjakan`, `Selesai`, `Dibatalkan`. Jangan memakai badge status eksekusi penugasan jadwal.
- Daftar tindak lanjut dibaca dari relasi `assignments` pada `GET /incidents/{incident}`; jangan memanggil `GET /admin/incidents/{id}/assignments` yang tidak ada di `routes/api.php`.
- Aksi `Tindak lanjut` untuk menambah petugas tetap memakai `POST /admin/incidents/{incident}/assignments` yang sudah ada dan hanya menerima satu `assigned_to_user_id` per permintaan.
- Aksi penyelesaian `Tandai selesai` dan pembatalan hanya tampil bila route pembaruan tervalidasi tersedia (A-13 opsi A). Sampai itu tersedia, **fallback aman (A-13 opsi B)**: tampilkan daftar tindak lanjut sebagai read-only, sembunyikan tombol `Tandai selesai` dan `Batalkan`, dan tampilkan catatan `Pembaruan status tindak lanjut belum tersedia`. Jangan memanggil `PATCH /admin/incidents/{incident}/assignments/{assignment}` yang belum ada.
- Bila A-13 opsi A disetujui, aksi penyelesaian memerlukan dialog dengan catatan penyelesaian bila Q-03 disetujui. Jika Q-03 belum disetujui atau field belum didukung, jangan menampilkan field palsu; tampilkan konfirmasi dan catat hasil sesuai kemampuan backend.
- Aksi pembatalan tindak lanjut, setelah route tersedia, memakai dialog konfirmasi.
- Tampilkan perbedaan visual dan teks bahwa tindak lanjut insiden dikelola manual oleh supervisor, bukan status turunan dari sesi patroli.

### 10.5 Laporan insiden mobile

**Struktur form:**

1. `Detail kejadian`: Judul Temuan, Deskripsi Kejadian, Tingkat Prioritas.
2. `Lokasi`: Gedung, Zona, Lantai, Ruangan, lokasi GPS best-effort.
3. `Bukti foto`: foto melekat pada laporan utama. Tidak ada bagian terpisah untuk foto tambahan di luar laporan.
4. Tombol `Simpan Laporan` dan `Batal`.

**Aturan lokasi dan offline:**

- Untuk semua laporan, termasuk laporan teks saja, coba ambil lokasi best-effort saat menyimpan. Jika izin ditolak atau GPS tidak tersedia, simpan laporan dengan `Lokasi tidak tersedia` dan jangan memblokir simpan.
- Jangan meminta pengguna menambahkan foto hanya untuk memicu GPS. Teks bantuan: `Lokasi diambil otomatis bila tersedia. Foto bersifat opsional.`
- Validasi: Judul wajib, Deskripsi wajib, Prioritas harus tersedia. Jika prioritas belum tersinkron dan tidak ada data lokal, tampilkan `Prioritas belum tersinkron. Tarik data saat online.` dan nonaktifkan simpan bila prioritas wajib.
- Setelah simpan lokal: snackbar `Laporan tersimpan lokal, akan tersinkron saat online` dan kartu riwayat menampilkan badge `Menunggu sinkronisasi`.
- Jika foto ada, media diunggah sebelum `incident.created` sesuai urutan outbox yang sudah ada. Jangan menampilkan status terkirim penuh sebelum server memberi receipt.

### 10.6 Feed insiden mobile

- Judul: `Semua Laporan Insiden`.
- Subjudul: `Laporan insiden yang dapat Anda lihat`, bukan `Riwayat laporan di perangkat ini`.
- Jika menampilkan data cache saat offline: banner kecil `Data tersimpan di perangkat · dapat belum terbaru` dan indikator sinkron di header.
- Filter:
  - `Semua`: semua insiden yang dapat dilihat.
  - `Darurat`: prioritas urgent yang belum selesai/ditutup/ditolak sesuai data prioritas.
  - `Diproses`: setelah Q-09 disetujui, `verified` + `in_progress`. Jika belum, gunakan chip terpisah `Diterima` dan `Dalam proses` untuk menghindari definisi yang tidak sah.
  - `Selesai`: `resolved` + `closed`.
- Status pill memetakan `submitted` -> `Terkirim`, `verified` -> `Diterima`, `in_progress` -> `Dalam proses`, `resolved` -> `Selesai`, `closed` -> `Ditutup`, `rejected` -> `Ditolak`. `acknowledged` tidak pernah menjadi status insiden.
- Kartu riwayat menampilkan badge sinkron per item bila belum tersinkron: `Menunggu sinkronisasi`, `Sedang sinkron`, `Perlu tindak lanjut`, atau `Tersinkron`.

### 10.7 Detail insiden dan inbox darurat mobile

- Detail menampilkan dua chip terpisah: status insiden dan state konfirmasi pengguna. Contoh: `[ikon] Terkirim` dan `[ikon] Sudah dikonfirmasi`.
- Tombol `Akui insiden` atau `Konfirmasi` hanya tampil jika `canAcknowledge` benar dan state lokal belum acknowledged. Saat ditekan: nonaktif, teks `Mengonfirmasi...`; jangan mengubah status insiden lokal.
- Jika permintaan konfirmasi gagal karena 4xx terminal (misalnya `NOT_A_RECIPIENT`), jangan menampilkan tombol retry tanpa akhir. Tampilkan `Konfirmasi tidak dapat dilakukan: Anda bukan penerima siaran ini.` dan segarkan detail.
- Inbox Darurat:
  - Penerima belum konfirmasi: tombol `Konfirmasi`. `SOS` adalah aksi darurat terpisah yang membuat siaran baru, bukan konfirmasi insiden yang sedang dibuka.
  - Penerima sudah konfirmasi: chip `Sudah dikonfirmasi` dan waktu.
  - Non-penerima: baris informasi `Bukan penerima · hanya dapat melihat`; insiden tetap dapat dibuka untuk dibaca.
  - Jika daftar urgent belum memuat field penerima, ambil detail saat item dibuka sebelum menampilkan tombol; jangan menampilkan `Konfirmasi` berdasarkan asumsi.
- Di level repository/lokal: acknowledgement hanya mengubah field konfirmasi, bukan `incident.status`. Migrasi lokal memetakan baris lama berstatus `acknowledged` ke status kanonik dari pull terakhir atau `submitted` bila belum pernah tersinkron, ditambah flag konfirmasi.

### 10.8 Darurat/SOS

- Tombol `SOS` dan `Panggil Posko (SOS)` mempertahankan perilaku backend: penerima SOS adalah petugas dengan presence online segar (10 menit) dan pelapor dikecualikan; penerima siaran urgent biasa berasal dari sesi duty aktif. Hanya penerima yang dapat mengonfirmasi. Jangan menyamakan kedua sumber penerima ini.
- UI tidak boleh menjanjikan bahwa SOS akan terkirim offline. Jika offline, tampilkan `SOS memerlukan koneksi internet` dan arahkan ke tindakan aman yang tersedia; jangan mengantrekan SOS sebagai kejadian biasa tanpa kebijakan produk.
- Setelah SOS terkirim, tampilkan status penerimaan yang jelas dan jangan menampilkan `Terkirim` sebelum server mengonfirmasi.

---

## 11. Offline Synchronization UX

### 11.1 Prinsip

1. **Lokal dulu untuk pekerjaan lapangan yang sudah diizinkan:** checkpoint, checklist, media, dan laporan insiden disimpan lokal lalu masuk outbox.
2. **Simpan lokal bukan tersinkron:** UI wajib membedakan data yang hanya ada di perangkat dari data yang sudah diterima server.
3. **Dua dimensi, tujuh label baku:** `connection_state` memiliki 2 label (`Tersambung`, `Tidak ada koneksi`) dan `sync_state` memiliki 5 label (`Tersinkron`, `Menunggu sinkronisasi`, `Sedang sinkron`, `Mencoba kembali`, `Perlu tindak lanjut`). Ketujuhnya label baku, tetapi bukan tujuh state saling eksklusif; keduanya dapat tampil bersamaan.
4. **Kegagalan terminal harus terlihat:** item 4xx non-retry tidak boleh menghilang di balik layar `Tersinkron` atau tertutup banner koneksi.
5. **Bukti outbox dilindungi:** item ditolak, arsip, dan bukti lapangan tidak boleh dihapus diam-diam saat logout, bersihkan cache, atau migrasi. Aksi `Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, dan `Hapus permanen` memiliki konsekuensi berbeda dan tidak boleh digabung menjadi satu tombol buang.
6. **Server tetap otoritatif** untuk status insiden, status penugasan, lock, sesi, dan override supervisor.

### 11.2 Dua dimensi: `connection_state` dan `sync_state`

#### 11.2.1 `connection_state` (2 label)

| State | Pemicu | Tampilan | Aksi | Keluar |
| --- | --- | --- | --- | --- |
| **Tersambung** | Perangkat dapat menjangkau server | Indikator koneksi netral `Tersambung`; status data ditampilkan terpisah | Tidak ada | Berubah ke `Tidak ada koneksi` saat jaringan/server tidak terjangkau |
| **Tidak ada koneksi** | Tidak ada jaringan atau server tidak terjangkau | Banner `Tidak ada koneksi · data tersimpan di perangkat`; status data tetap terlihat | `Coba lagi` untuk memeriksa koneksi | Kembali ke `Tersambung` saat koneksi pulih; retry data berjalan sesuai kebijakan `sync_state` |

#### 11.2.2 `sync_state` (5 label)

| State | Pemicu | Tampilan | Aksi | Keluar |
| --- | --- | --- | --- | --- |
| **Menunggu sinkronisasi** | Ada item outbox berstatus `pending` yang belum dikirim dan belum ada upaya aktif | Chip `Menunggu sinkronisasi · n item`; badge per item | `Sinkron sekarang` bila tersambung | Menjadi `Sedang sinkron` saat push dimulai |
| **Sedang sinkron** | Proses push/pull sedang berjalan | `Sedang sinkron · i/n`; spinner halus, non-blokir | Tidak ada aksi ganda | Menjadi `Tersinkron`, `Mencoba kembali`, atau `Perlu tindak lanjut` |
| **Mencoba kembali** | Kegagalan retryable (network, 408, 429, 5xx) dan ada jadwal retry | `Mencoba kembali · percobaan ke-n` dengan alasan singkat | `Coba lagi` manual; saat offline tampil `dijeda sampai tersambung` | `Sedang sinkron` bila berhasil dimulai |
| **Perlu tindak lanjut** | Ada item ditolak terminal (4xx selain 408/429) | Chip merah dengan ikon + `Perlu tindak lanjut · n item`; tidak pernah ditutupi `Tersinkron` atau status koneksi | `Lihat detail` membuka pusat sinkronisasi; per item lihat alasan, perbaiki, coba lagi, arsipkan, atau hapus permanen sesuai aturan | Aktif menjadi `Tersinkron` hanya bila tidak ada item aktif tersisa; item arsip pindah ke arsip bukti |
| **Tersinkron** | Tidak ada item pending, tidak ada item ditolak aktif, tidak ada proses berjalan, dan pull terakhir berhasil | `Tersinkron · terakhir <waktu>` | `Sinkron sekarang` opsional | Kembali ke `Menunggu sinkronisasi` saat ada tulis lokal atau pull tertunda |

Catatan `arsip`: item yang diarsipkan tidak dihitung sebagai kegagalan aktif, tetapi tetap disimpan dan terlihat di `Arsip bukti`; jangan menampilkan `Tersinkron` seolah arsip tidak ada. Jumlah arsip ditampilkan terpisah di pusat sinkronisasi.

#### 11.2.3 Matriks kombinasi dan prioritas tampilan

| `connection_state` | `sync_state` | Tampilan header/banner | Aturan prioritas |
| --- | --- | --- | --- |
| Tersambung | Tersinkron | `Tersambung · Tersinkron · terakhir <waktu>` | Tidak ada banner; keduanya terlihat terpisah |
| Tersambung | Menunggu sinkronisasi | `Tersambung` + `Menunggu sinkronisasi · n item` | Banner info bila n > 0; aksi `Sinkron sekarang` tersedia |
| Tersambung | Sedang sinkron | `Tersambung` + `Sedang sinkron · i/n` | Spinner hanya pada indikator data; koneksi tidak berkedip |
| Tersambung | Mencoba kembali | `Tersambung` + `Mencoba kembali · percobaan ke-n` | Tampilkan alasan singkat; `Coba lagi` manual tersedia |
| Tersambung | Perlu tindak lanjut | `Tersambung` + `Perlu tindak lanjut · n item` | Banner merah persisten; `Tersinkron` dilarang sampai item aktif ditangani |
| Tidak ada koneksi | Tersinkron | `Tidak ada koneksi · data terakhir tersinkron <waktu>` | Tetap tampilkan waktu; jangan mengklaim data segar atau `Tersinkron` tanpa konteks waktu |
| Tidak ada koneksi | Menunggu sinkronisasi | `Tidak ada koneksi · n item menunggu sinkronisasi` | Dua status tampil bersamaan; jangan menampilkan spinner atau `Mencoba kembali` tanpa henti |
| Tidak ada koneksi | Sedang sinkron (terputus di tengah) | `Tidak ada koneksi · n item menunggu sinkronisasi` | Hentikan spinner; turunkan deterministik ke `Menunggu sinkronisasi` bila item masih ada, atau `Mencoba kembali` dijeda bila jadwal retry ada |
| Tidak ada koneksi | Mencoba kembali | `Tidak ada koneksi` + `Mencoba kembali · dijeda sampai tersambung` | Jadwalkan ulang saat koneksi pulih; jangan loop saat offline |
| Tidak ada koneksi | Perlu tindak lanjut | `Tidak ada koneksi` + `Perlu tindak lanjut · n item` | Status data tetap terlihat dan dapat dibuka; `Lihat alasan` dan `Arsipkan bukti` lokal tetap tersedia; perbaikan/kirim menunggu koneksi |

**Aturan prioritas deterministik:**

1. `connection_state` mengatur ikon/banner koneksi; `sync_state` mengatur status data dan tidak boleh ditimpa oleh status koneksi.
2. Bila keduanya ada, tampilkan dua label berdampingan atau banner gabungan dengan koneksi lebih dulu, misalnya `Tidak ada koneksi · 2 item menunggu sinkronisasi`.
3. `Perlu tindak lanjut` adalah prioritas data tertinggi dan selalu terlihat; tidak boleh tersembunyi di balik `Tersinkron`, banner offline, atau filter.
4. `Sedang sinkron` hanya tampil selama permintaan aktif. Saat koneksi putus, spinner berhenti dan state diturunkan sesuai matriks.
5. `Tersinkron` hanya sah bila tidak ada item aktif pending/ditolak dan pull terakhir berhasil. Saat offline, `Tersinkron` wajib disertai waktu terakhir dan tidak boleh dianggap data terbaru.
6. `Coba lagi` koneksi hanya memeriksa ulang koneksi; retry data hanya untuk item retryable atau item yang sudah diperbaiki. Item terminal tidak pernah di-retry otomatis.
7. Perubahan kombinasi state diumumkan satu kali ke pembaca layar dengan urutan: koneksi, lalu data.

```mermaid
stateDiagram-v2
    [*] --> Tersambung
    Tersambung --> TidakAdaKoneksi: jaringan putus
    TidakAdaKoneksi --> Tersambung: jaringan pulih
```

```mermaid
stateDiagram-v2
    [*] --> Tersinkron
    Tersinkron --> MenungguSinkronisasi: tulis lokal / pull tertunda
    MenungguSinkronisasi --> SedangSinkron: push/pull dimulai
    SedangSinkron --> Tersinkron: semua diterima dan pull berhasil
    SedangSinkron --> MencobaKembali: error retryable
    MencobaKembali --> SedangSinkron: retry atau aksi manual
    SedangSinkron --> PerluTindakLanjut: item ditolak terminal
    MenungguSinkronisasi --> PerluTindakLanjut: penolakan terminal saat kirim
    PerluTindakLanjut --> SedangSinkron: item diperbaiki dan dikirim ulang
    PerluTindakLanjut --> Tersinkron: tidak ada item aktif tersisa
```

Diagram koneksi dan diagram data sengaja dipisah agar tidak ada state gabungan yang menyiratkan tujuh keadaan saling eksklusif.

### 11.3 Pusat sinkronisasi mobile

**Akses:** ketuk indikator sinkron di header atau item `Status Sinkronisasi` di drawer.

| Bagian | Isi |
| --- | --- |
| Ringkasan | `connection_state`, `sync_state`, jumlah item menunggu, jumlah item perlu tindak lanjut, jumlah arsip, waktu sinkron terakhir |
| Daftar menunggu | Entitas (`Laporan insiden`, `Checkpoint`, `Media`, `Mulai tugas`), waktu lokal, status antre |
| Daftar perlu tindak lanjut | Alasan ramah pengguna dari `last_error` atau kode yang tersedia, jumlah percobaan, waktu, referensi entitas, aksi aman per item |
| Arsip bukti | Target setelah A-07/Q-13: item terminal yang diarsipkan, alasan, waktu arsip, status pengiriman asli, referensi entitas dan media, buka bukti read-only, ekspor bila tersedia, aksi `Hapus permanen` dengan konfirmasi eksplisit dan pemeriksaan referensi media |
| Daftar selesai terbaru | Item yang diterima server dalam 24 jam terakhir, opsional untuk dukungan |
| Aksi umum | `Sinkron sekarang`, `Coba lagi` (sesuai keadaan), `Segarkan data`, `Lihat laporan` |

**Aksi per item ditolak atau diarsipkan (arsip dan hapus permanen adalah target setelah migrasi A-07):**

- `Lihat alasan`: membuka panel/lembar yang menampilkan alasan ramah pengguna, pesan teknis `last_error` bila ada, jumlah percobaan, waktu, dan referensi entitas. Tidak menghapus atau mengubah item.
- `Perbaiki data`: hanya tersedia bila penolakan disebabkan data lokal yang dapat diedit (misalnya field wajib kosong atau referensi yang perlu diperbaiki). Membuka layar/laporan terkait dalam mode edit, mempertahankan bukti, dan menandai item siap dikirim ulang. Tidak tersedia untuk penolakan yang tidak dapat diubah seperti `NOT_A_RECIPIENT`.
- `Coba lagi`: hanya untuk item retryable atau item yang sudah diperbaiki. Satu permintaan manual per tekan; jangan menawarkan retry loop untuk penolakan terminal yang tidak berubah.
- `Arsipkan bukti`: memindahkan item terminal dari antrean aktif ke arsip bukti lokal setelah konfirmasi. Item tidak dikirim ke server, tetap dapat dibaca sebagai bukti, dan tidak hilang dari perangkat. Arsip mempertahankan baris outbox beserta `payload_json`, referensi media (`outbox_uploads` ke `media_assets.file_path`), berkas bukti lokal, alasan penolakan (`last_error`), waktu, `attempts`, dan status pengiriman asli. Status arsip adalah dimensi terpisah dan tidak berarti berhasil tersinkron. Jangan menghapus berkas media yang masih direferensikan item arsip. Copy konfirmasi: `Pindahkan item ini ke arsip bukti? Item tidak akan dikirim ke server dan tetap tersimpan di perangkat.`
- `Hapus permanen`: hanya tersedia dari arsip bukti, bukan dari daftar aktif. Wajib dialog destruktif yang menyebut nama entitas dan konsekuensi `Bukti ini akan dihapus permanen dari perangkat dan tidak dapat dipulihkan.` serta konfirmasi eksplisit kedua. Dialog menampilkan status pengiriman asli dan waktu arsip. Bedakan penghapusan metadata outbox dari penghapusan file fisik: sebelum menghapus file media, periksa seluruh referensi lokal (`outbox_uploads`, `media_assets`, item outbox aktif maupun arsip). File media hanya boleh dihapus bila tidak lagi direferensikan item lain; bila masih direferensikan, hapus hanya metadata/tautan item yang dipilih dan pertahankan file. Jangan menghapus item saat logout, bersihkan cache, migrasi, atau gagal kirim. Retensi sebelum hapus permanen mengikuti Q-13.
- Semua aksi destruktif menyebut objek spesifik (`Hapus permanen laporan #INC-004`, bukan `Ya`/`OK`).
- **Batasan implementasi saat ini:** tabel outbox yang terverifikasi memiliki `status` (`pending`, `synced`, `rejected`), `attempts`, dan `last_error` nullable; belum ada kolom `error_code`, status arsip, atau metadata retensi. Sebelum migrasi lokal disetujui (A-07, Q-13), tampilkan `Lihat alasan` dari `last_error` yang tersedia, sediakan `Perbaiki data`/`Coba lagi` hanya bila aman, dan jangan menampilkan aksi arsip/hapus permanen sebagai fitur yang sudah berjalan. Jangan menghapus baris outbox sebagai pengganti arsip.
- Kesalahan 4xx ditampilkan sebagai terminal. Jangan menyembunyikan dengan status `Tersinkron`.

### 11.4 Mulai tugas saat offline

Hingga Q-02 disetujui, desain aman yang direkomendasikan:

- `Mulai tugas` nonaktif saat tidak ada koneksi dengan alasan `Mulai tugas memerlukan koneksi internet`.
- Jelaskan mengapa: verifikasi jendela waktu, presence segar, dan satu tugas aktif dilakukan server.
- Jangan menampilkan sesi tugas aktif lokal yang belum dikonfirmasi server. Jangan mengizinkan checkpoint dimulai sebelum duty start diterima, agar tidak lahir event yatim.
- Jika pemilik produk menyetujui dukungan offline check-in, desain lanjutan wajib mencakup: waktu lokal (`recorded_at_device`), bukti presence lokal, kebijakan grace server, state `Menunggu sinkronisasi` pada kartu tugas, larangan memulai patroli sebelum duty start diterima (kecuali kebijakan baru menyetujui), serta tampilan alasan penolakan di kartu.
- **Klasifikasi:** `Pending decision`, dengan default UI `Improve` (pesan jelas) tanpa membuka kemampuan baru.

### 11.5 GPS dan bukti offline

- Lokasi laporan diambil best-effort; kegagalan izin atau sinyal tidak memblokir penyimpanan lokal.
- Foto, selfie, dan bukti checkpoint disimpan lokal dengan metadata yang sudah ada dan diunggah sebelum event dependen (`patrol.complete`, `incident.created`).
- Jangan menampilkan `Tersinkron` untuk laporan yang medianya sudah diunggah tetapi event utamanya belum diterima.
- Status data per item di kartu laporan/checkpoint mengikuti `sync_state` (bukan `connection_state`): `Menunggu sinkronisasi` -> `Sedang sinkron` -> `Perlu tindak lanjut` atau `Tersinkron`. Status koneksi perangkat tetap ditampilkan terpisah di header.

### 11.6 Konflik dan urutan sinkronisasi

| Situasi | Perilaku UI | Sumber kebenaran |
| --- | --- | --- |
| Ada item lokal + pull data baru | Pull tetap berjalan; item lokal tidak dihapus; state `Menunggu sinkronisasi` tetap tampil | Server untuk state entitas, klien untuk bukti yang belum dikirim |
| Rute diubah setelah duty dimulai | Server menolak lock; UI menampilkan `Rute dan target terkunci` | Server |
| Penugasan dibatalkan saat ada patroli aktif | Server menolak; UI menampilkan alasan dan tidak menghapus bukti lokal | Server |
| Force-complete supervisor saat petugas offline | Pull berikutnya menutup sesi lokal, menampilkan `Dihentikan supervisor` dan alasan; event baru diblokir | Server |
| Sinkron batch sebagian gagal | Item sukses ditandai selesai; item gagal tetap terlihat; state akhir `Perlu tindak lanjut` bila ada terminal | Server + outbox |
| Konfirmasi urgent dikirim saat pengguna bukan lagi penerima | 4xx terminal; status insiden tetap status kanonik; state konfirmasi menjadi ditolak dengan penjelasan | Server |

### 11.7 Visibilitas supervisor terhadap sinkronisasi

- Jangan menampilkan status outbox perangkat di dashboard sampai backend benar-benar memiliki sinyal rejected outbox (Q-08).
- Sebagai gantinya, dashboard menampilkan kondisi yang dapat dibuktikan server: penugasan `Terlewat`, `Tidak lengkap`, sesi patroli tanpa bukti yang diharapkan, dan item yang memang tercatat server.
- Bila Q-08 disetujui dan sinyal tersedia, tambahkan baris perhatian `Petugas melaporkan kendala sinkronisasi` dengan tautan bukti, tanpa menampilkan data biometrik atau isi perangkat mentah.

---

## 12. Cross-Platform Consistency

### 12.1 Kontrak status bersama

Sumber kebenaran adalah backend. Dashboard dan mobile hanya memetakan nilai backend ke label, ikon, dan warna semantik. Tabel di bawah memisahkan nilai backend, label yang ada saat ini, label target, dan aturan tampilan.

#### Status insiden kanonik

| Nilai backend | Label dashboard saat ini (`lib/status.ts`) | Label mobile saat ini | Label target | Ikon | Warna semantik | Catatan |
| --- | --- | --- | --- | --- | --- | --- |
| `submitted` | Terkirim | Terkirim | Terkirim | kirim / jam | netral | Menunggu verifikasi supervisor |
| `verified` | Diterima | Diterima (pill juga memetakan `acknowledged`) | Diterima | perisai centang | biru | Masuk filter `Diproses` setelah Q-09 |
| `in_progress` | Dalam proses | Dalam proses (filter feed: `Diproses`) | Dalam proses | jam / proses | amber | Tindak lanjut berjalan |
| `resolved` | Selesai | Selesai | Selesai | centang | hijau | Menunggu penutupan |
| `closed` | Ditutup | Ditutup | Ditutup | arsip / kunci | netral | Final sampai dibuka kembali |
| `rejected` | Ditolak | Ditolak | Ditolak | silang | merah | Alasan wajib, audit |

**Aturan:** `acknowledged` bukan status insiden. Nilai lama `acknowledged` di cache lokal hanya boleh hidup sebagai state konfirmasi dan dimigrasikan keluar dari kolom status.

#### Status acknowledgement penerima (terpisah dari status insiden)

| Nilai/state | Label target | Ikon | Aksi |
| --- | --- | --- | --- |
| Bukan penerima | Bukan penerima · hanya dapat melihat | informasi | Tidak ada |
| Pending | Perlu konfirmasi | belum centang | `Konfirmasi` / `Akui insiden` |
| Syncing lokal | Konfirmasi menunggu sinkronisasi | jam sinkron | Tidak ada |
| Acknowledged | Sudah dikonfirmasi · <waktu> | centang ganda | Tidak ada |
| Rejected | Konfirmasi ditolak · perlu tindak lanjut | peringatan | `Lihat alasan`, `Segarkan data` |

#### Status jadwal, baris penugasan, dan eksekusi turunan

| Konsep | Nilai backend | Label dashboard saat ini | Label mobile saat ini | Label target | Aturan |
| --- | --- | --- | --- | --- | --- |
| Jadwal | `draft` | Draf | tidak ditampilkan sebagai tugas aktif | Draf | Bisa diedit sebelum terbit |
| Jadwal | `published` | Terbit | Jadwal muncul di tab Tugas | Terbit | Pull ke perangkat |
| Jadwal | `cancelled` | Dibatalkan | Dihapus dari daftar lokal | Dibatalkan | Dicegah bila ada work aktif |
| Jadwal | `completed` | Selesai | Riwayat/arsip | Selesai | Tidak untuk diedit |
| Baris penugasan | `assigned`, `accepted`, `cancelled`, `completed` | Ditampilkan sebagai status baris | Dipetakan lokal | Tidak dijadikan badge utama | Jangan campur dengan status turunan |
| Eksekusi | `not_started` | Belum mulai | Belum mulai | Belum mulai | Turunan, read-only |
| Eksekusi | `on_duty` | Sedang bertugas | Sedang bertugas | Sedang bertugas | Duty aktif tanpa patroli |
| Eksekusi | `patrolling` | Patroli berjalan | Berjalan (level rute/ringkasan) | Sedang patroli (level penugasan); Berjalan (level rute) | Konsisten setelah modul label diperbarui |
| Eksekusi | `completed` | Selesai | Selesai | Selesai | Semua target terpenuhi |
| Eksekusi | `incomplete` | Tidak lengkap | Belum ditampilkan eksplisit | Tidak lengkap | Muncul di kartu tugas dan dashboard |
| Eksekusi | `missed` | Tidak dikerjakan | Belum ditampilkan | Terlewat | Perubahan label dashboard, nilai backend tetap `missed` |
| Eksekusi | `cancelled` | Dibatalkan | Dibatalkan | Dibatalkan | Penugasan dibatalkan |

> Catatan implementasi: perubahan `Tidak dikerjakan` -> `Terlewat`, `Patroli berjalan` -> `Sedang patroli` pada level penugasan, dan tampilan `incomplete`/`missed` di mobile adalah penyelarasan label dan presentasi. Nilai backend tidak berubah. Lakukan sebagai perubahan terkoordinasi dengan fixture bersama agar tidak ada platform yang tertinggal.

#### Presence, duty, patroli, dan sinkronisasi

| Konsep | Nilai aktual | Label target | Tidak boleh disamakan dengan |
| --- | --- | --- | --- |
| Presence online | `Presence` online + `last_seen_at` | `Online · 2 mnt lalu` | `Sedang bertugas` |
| Presence offline/stale | Tidak online / tidak segar | `Offline · terakhir 14 mnt lalu` atau `Online · presence tidak segar` bila konteks tugas | `Terlewat` |
| Duty | Duty session aktif/`in_progress` | `Sedang bertugas` | `Online` |
| Patroli | Patroli `in_progress` | `Sedang patroli` / `Berjalan` | `Online` |
| Penerima urgent | Snapshot `duty_sessions` aktif saat insiden urgent diterima | `Penerima siaran urgent` | Bukan bukti `Online` atau `Siaga` |
| Penerima SOS | Snapshot presence online segar (10 menit) saat SOS diterima | `Penerima SOS` | Bukan bukti `Sedang bertugas` atau `Sedang patroli` |
| Sakelar presence mobile | `presence_online` lokal; backend `POST /presence` `online`/`offline` | `Siaga`/`Tidak siaga` (rekomendasi Q-12; setelah disetujui) | `Sedang bertugas` |
| Sinkronisasi | `connection_state` + `sync_state` + outbox + pull | Dua dimensi Bagian 11: 2 label koneksi + 5 label data | `Tersimpan lokal` tidak sama dengan `Tersinkron`; koneksi tidak menutupi status data |

### 12.2 Prinsip konsistensi lintas platform

1. **Satu enum, banyak tampilan:** buat fixture kontrak bersama yang memetakan kode backend ke label Indonesia dan ikon. Test dashboard dan Flutter membaca fixture yang sama atau salinan yang diverifikasi test kontrak.
2. **Perbedaan platform hanya pada kepadatan, bukan makna.** Dashboard boleh menampilkan tabel; mobile menampilkan kartu. Label status, aksi, dan alasan blokir harus sama.
3. **Aksi berbeda karena peran, bukan karena platform.** Hanya supervisor yang melihat triage, dokumen, dan force-complete. Hanya petugas yang melihat `Mulai tugas`, `Mulai patroli`, `Selesaikan Putaran`, `Check-out`.
4. **Status tidak pernah disandikan warna saja.** Setiap badge memiliki ikon dan teks; warna hanya penguat. Pola ini sudah benar di `StatusChip` Flutter dan harus diterapkan pada badge dashboard yang saat ini sebagian hanya teks/warna.
5. **Copy error dipetakan sekali.** Buat kamus kode error ke pesan Indonesia di masing-masing klien yang merujuk kontrak yang sama; jangan membocorkan kode mentah ke pengguna utama.
6. **Acknowledgement terpisah di semua lapisan.** API, cache lokal, model, widget, dan test harus memperlakukan `incident.status` dan `acknowledgement_state` sebagai dua field.

### 12.3 Perbedaan yang sengaja dipertahankan

| Aspek | Dashboard | Mobile | Alasan |
| --- | --- | --- | --- |
| Navigasi | Sidebar tiga grup | Dua tab + drawer | Konteks kerja supervisor vs lapangan |
| Pembuatan laporan | Tidak ada | Form lokal-first | Petugas yang membuat laporan lapangan |
| Triage dan penutupan | Ada | Tidak ada | Kepemilikan supervisor |
| Force-complete | Ada dengan alasan | Hanya melihat hasil dan alasan | Pengaman supervisor |
| Peta | Referensi gedung/denah | Referensi lokasi | Tidak ada telemetry langsung |
| Status sinkron | Tidak menampilkan outbox perangkat | Dua dimensi lengkap: `connection_state` + `sync_state` | Hanya perangkat yang mengetahui antreannya (Q-08) |
| Live refresh | Polling 15/30 detik sesuai layar | Saat aktif dan reconnect | Jangan menjanjikan real-time |

---

## 13. Design System Specification

### 13.1 Arah visual: evaluasi rekomendasi generatif

Konsultasi design-system eksternal (ui-ux-pro-max) menyarankan arah **Data-Dense Dashboard / Real-Time Operations** dengan aksen biru `#2563EB`, latar `#F8FAFC`, dan Fira Sans/Fira Code. Rekomendasi itu hanya dipakai secara selektif:

| Rekomendasi | Keputusan | Alasan |
| --- | --- | --- |
| Kepadatan tinggi dan hierarki berbasis pemindaian | **Adopsi** | Cocok untuk supervisor yang memantau banyak status sekaligus |
| Palet biru sebagai primary | **Tolak** | Dashboard dan mobile sudah memakai primary monokrom + semantik glass; mengganti palet menciptakan sistem ganda dan menyentuh seluruh permukaan tanpa manfaat operasional |
| Latar flat `#F8FAFC` | **Tolak** | Latar glass terang/gelap adalah identitas produk yang sudah terverifikasi dan konsisten di kedua platform |
| Fira Sans / Fira Code | **Tolak untuk rilis ini** | Dashboard sudah memakai Inter + JetBrains Mono; mobile memakai tipografi Material yang disesuaikan. Menambah font berarti dependensi dan pemuatan aset baru |
| Warna aksen untuk fokus/tautan | **Adopsi terbatas** | Gunakan token semantik yang ada (`--sem-blue`, `accent`) untuk fokus/tautan, bukan menambah hex baru |
| Kartu KPI padat | **Adopsi** | Gunakan `stat-card`/`kpi-grid` yang ada dengan angka dan label yang tidak ambigu |

**Klasifikasi:** `Existing` untuk fondasi visual; `Improve` untuk kepadatan dan aturan pemakaian; `Pending decision` untuk perubahan merek besar di luar cakupan.

### 13.2 Token warna dan semantik

**Dashboard** (`apps/dashboard/src/styles.css`) sudah memiliki tema gelap dan terang. Jangan menambah warna hex baru di komponen. Gunakan token berikut:

| Peran | Token dashboard | Token mobile (`GlassColors`) | Pemakaian |
| --- | --- | --- | --- |
| Latar kanvas | `--bg-canvas` | `canvas` | Latar halaman |
| Permukaan kartu | `--glass-card` / `--glass-elevated` | `card` / `elevated` | Kartu, sheet, modal |
| Header/nav | `--glass-header`, `--bg-sidebar` | `nav` | Shell, topbar |
| Input | `--glass-input`, `--glass-border-color` | `input`, `border` | Field, filter, chip netral |
| Teks utama | `--text-primary` | `textPrimary` | Judul, angka, label aktif |
| Teks sekunder | `--text-secondary` | `textSecondary` | Deskripsi, helper |
| Teks redup | `--text-muted` | `textMuted` | Metadata, waktu |
| Sukses/selesai | `--sem-green`, `--sem-green-bg`, `--sem-green-border` | `success`, `successBg`, `successBorder` | Selesai, tersinkron, diterima |
| Bahaya/ditolak | `--sem-red`, `--sem-red-bg`, `--sem-red-border` | `danger`, `dangerBg`, `dangerBorder` | Urgent, ditolak, blokir, force-complete |
| Perhatian/proses | `--sem-amber`, `--sem-amber-bg`, `--sem-amber-border` | `warning`, `warningBg`, `warningBorder` | Menunggu, mencoba kembali, tidak lengkap, terlewat |
| Informasi/aktif | `--sem-blue`, `--sem-blue-bg`, `--sem-blue-border` | `accent`, `accentSoft`, `accentBorder` | Sedang bertugas, verified, info |
| Netral | `badge-neutral`, `--glass-input` | `input`, `textSecondary` | Belum mulai, draf, ditutup |
| Overlay modal | `--glass-modal`, `--glass-shadow-modal` | `sheet`, `shadow` | Modal dan sheet |

**Aturan semantik:**

- **Tidak boleh hanya warna.** Setiap status memiliki ikon + teks. Contoh: badge `Terlewat` memakai ikon jam/peringatan + kata `Terlewat`, bukan hanya titik amber.
- **Kontras:** teks status harus memenuhi rasio kontras WCAG AA (4.5:1 untuk teks normal, 3:1 untuk teks besar/ikon penting) di kedua tema. Varian warna latar transparan harus diuji di atas kartu glass, bukan hanya di atas kanvas.
- **Urgensi merah tidak dipakai untuk dekorasi.** Merah hanya untuk urgent, gagal/ditolak, destruktif, atau blokir. Jangan memakai merah untuk `Sedang bertugas` atau `Dalam proses`.
- **Tidak ada token baru sebelum persetujuan.** Token yang diusulkan di bawah adalah alias semantik dari token yang sudah ada, bukan perubahan nilai.

### 13.3 Tipografi

| Peran | Dashboard | Mobile | Aturan |
| --- | --- | --- | --- |
| Judul halaman | Inter 19/700 (gaya `h1` yang ada) | `headlineSmall` 18/700 | Satu judul per layar |
| Judul kartu | 15/700 (`h2`) | `titleLarge` 15/600 | Jangan memakai ukuran judul halaman untuk kartu |
| Judul bagian | 13.5/700 (`h3`) | `titleMedium` 14/600 | Boleh disertai ikon |
| Isi | 13.5-14/400 | `bodyLarge` 13.5, `bodyMedium` 12.5 | Baris nyaman; hindari teks < 11.5 untuk isi |
| Metadata | `.meta` 12 | `bodySmall` 11.5 | Waktu, ID, perangkat |
| Kode/nomor | `.mono` JetBrains Mono 12 | gunakan gaya monospace yang ada bila tersedia | Nomor laporan, ID sesi, koordinat |
| Eyebrow/label | `.nav-label`/eyebrow 10.5-11, uppercase, tracking | `Eyebrow` 10.5 uppercase | Jangan dipakai untuk kalimat panjang |

- Gunakan `font-variant-numeric: tabular-nums` untuk angka KPI dan waktu di dashboard agar kolom tidak melompat saat polling.
- Jangan memakai huruf kapital semua untuk tombol; label aksi memakai kapital awal.
- Jangan menambah font eksternal baru.

### 13.4 Spacing, radius, elevasi, dan gerak

| Aspek | Dashboard | Mobile | Rekomendasi |
| --- | --- | --- | --- |
| Skala spacing | Kelipatan 4/8 pada layout dan gap | `AppSpacing.xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=24`, `xxl=32` | Gunakan token; jangan angka ajaib |
| Radius | `--radius-xs=6`, `sm=10`, `md=14`, `lg=18`, `pill=9999` | `AppRadius.sm=8`, `md=12`, `lg=16`, `pill=999` | Kartu glass mempertahankan radius 15 di `GlassCard`; badge 6 |
| Elevasi | Shadow glass + border | `GlassCard` blur hanya untuk nav/topbar/sheet | Jangan menambah bayangan ganda pada kartu di dalam kartu |
| Durasi | `--dur-fast=160ms`, `--dur-med=280ms`, easing spring | `AppDuration.fast=150ms`, `normal=250ms` | Animasi hanya untuk perubahan state, bukan dekorasi |
| Reduced motion | `@media (prefers-reduced-motion: reduce)` sudah ada | `MediaQuery.disableAnimationsOf(context)` | Hormati di semua komponen baru; tidak ada animasi wajib |

### 13.5 Komponen dan matriks layar

| Komponen | Sumber yang ada / usulan | Klasifikasi | Perubahan spesifik |
| --- | --- | --- | --- |
| Badge status dashboard | Kelas `.badge`, `.badge-*`, `lib/status.ts` | Improve | Tambahkan ikon untuk semua status; jangan hanya warna; pertahankan label |
| Badge eksekusi penugasan | `lib/assignmentStatus.ts` + `.badge` | Improve | Selaraskan label target (`Terlewat`, `Sedang patroli`); read-only |
| Chip acknowledgement | Usulan komponen kecil yang membungkus badge/`StatusChip` | New | State `Bukan penerima`, `Perlu konfirmasi`, `Sudah dikonfirmasi`, `Ditolak`; terpisah dari status insiden |
| `ModalDialog.vue` | `apps/dashboard/src/components/ui/ModalDialog.vue` | Existing + Improve | Fokus awal, focus trap, `Esc`, ukuran adaptif di <= 768px; dipakai untuk penugasan, status, prioritas, force-complete |
| `ConfirmDialog.vue` | `components/state/ConfirmDialog.vue` | Existing | Dipakai untuk cancel/purge/check-out/force-complete dengan copy spesifik |
| State views | `LoadingState`, `EmptyState`, `ErrorState`, `PermissionDenied`, `ReadOnlyNotice`, `ValidationSummary` | Existing | Wajib dipakai di semua layar yang diubah |
| `PageTopbar.vue` | `components/layout/PageTopbar.vue` | Existing | Menampilkan waktu pembaruan dan aksi halaman |
| `StatusChip` Flutter | `core/widgets/status_chip.dart` | Existing | Sudah ikon + teks + semantik; jangan regresi |
| `GlassCard` Flutter | `core/widgets/glass_card.dart` | Existing | Pertahankan; jangan menambah blur di daftar panjang |
| `IdentityHeader` Flutter | `shell/presentation/widgets/identity_header.dart` | Improve | Pisahkan presence, duty, dan sinkron; tambah akses ke pusat sinkronisasi |
| `SyncBanner` Flutter | `shell/presentation/widgets/sync_banner.dart` | Improve | Gunakan dua dimensi Bagian 11: label koneksi dan data terpisah; `Perlu tindak lanjut` membuka pusat sinkronisasi |
| Pusat sinkronisasi Flutter | Usulan layar baru di area sync | New | Ringkasan dua dimensi, daftar menunggu/tindak lanjut/arsip, alasan penolakan, aksi aman berbeda per item |
| Strip ringkasan penugasan dashboard | Usulan komponen di area overview | New | Tujuh hitungan turunan + tautan drill-down |
| Tabel `Personel & Tugas` | Perluas `DutyMonitorPage.vue` | Redesign | Presence dan konteks tugas terpisah; state data belum tersedia |
| Kartu penugasan inline | Perluas `ScheduleAdmin.vue` | Improve | Chip kunci, filter status, progress `n/target putaran`, tautan sesi |
| Modal penugasan multi-petugas | Perluas modal `ScheduleAdmin.vue` | Improve | Jelaskan bahwa setiap petugas menjadi penugasan individual dengan rute/target sama; tampilkan hasil sebagian per petugas |
| Bagian `Eksekusi penugasan` laporan | Perluas `ReportsPage.vue` | New | Ringkasan + tabel + kolom CSV |
| Dialog catatan penyelesaian tindak lanjut | Usulan modal | Pending decision | Hanya dibangun setelah Q-03 dan dukungan backend dipastikan |
| `TriageDialog` terpisah | Usulan pemisahan modal di `IncidentDetailPage.vue` | Redesign | Dua modal/aksi terpisah, atau satu modal atomik bila endpoint disetujui |

**Matriks cakupan layar dan komponen:**

| Layar | State views | Badge status | Assignment execution | Ack chip | Sync UI | Modal/dialog | Tabel/kartu |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Beranda | Ya | Ya | Ya (baru) | Tidak | Tidak | Tidak | Kartu + strip |
| Jadwal | Ya | Ya | Ya | Tidak | Tidak | Ya (jadwal, penugasan, konfirmasi) | Kartu inline |
| Personel & Tugas | Ya | Ya | Ya | Tidak | Tidak | Tidak | Tabel/kartu |
| Daftar insiden | Ya | Ya | Tidak | Ya bila data ada | Tidak | Tidak | Daftar |
| Detail insiden | Ya | Ya | Tidak | Ya | Tidak | Ya (status, prioritas, tindak lanjut, tindakan) | Fakta + timeline |
| Detail patroli | Ya | Ya | Ya (konteks) | Tidak | Tidak | Ya (force-complete) | Timeline |
| Laporan | Ya | Ya | Ya (baru) | Tidak | Tidak | Tidak | Tabel |
| Peta | Ya | Tidak | Tidak | Tidak | Tidak | Tidak | Kanvas referensi |
| Mobile Tugas | Ya | Ya | Ya | Tidak | Ya | Ya (konfirmasi) | Kartu |
| Mobile Patroli aktif | Ya | Ya | Ya (rute) | Tidak | Ya | Ya | Panel |
| Mobile Feed | Ya | Ya | Tidak | Ya | Ya | Tidak | Kartu |
| Mobile Form laporan | Ya | Ya | Tidak | Tidak | Ya | Ya | Form |
| Mobile Detail/Urgent | Ya | Ya | Tidak | Ya | Ya | Ya | Detail |
| Mobile Pusat sinkron | Ya | Ya | Tidak | Tidak | Ya | Ya | Daftar item |

### 13.6 Ikonografi

Pertahankan `@lucide/vue` di dashboard dan ikon Material di mobile; jangan menambah pustaka ikon baru. Pemetaan semantik yang disarankan:

| Makna | Ikon dashboard (Lucide) | Ikon mobile (Material) | Catatan |
| --- | --- | --- | --- |
| Online (presence); target copy `Siaga` setelah Q-12 | `Radio` | `Icons.sensors` | Selalu bersama teks status presence |
| Tersambung | `Wifi` | `Icons.wifi` | Indikator koneksi netral; selalu bersama teks |
| Offline (presence) | `WifiOff` | `Icons.wifi_off` | Jangan merah untuk offline biasa; gunakan netral/amber |
| Tidak ada koneksi | `WifiOff` | `Icons.wifi_off` | Status koneksi; jangan dicampur dengan status data |
| Menunggu sinkron | `Clock` | `Icons.schedule` | Amber |
| Sedang sinkron | `RefreshCw` | `Icons.sync` | Animasi boleh, hormati reduced motion |
| Mencoba kembali | `RotateCw` | `Icons.refresh` | Amber |
| Perlu tindak lanjut | `AlertTriangle` | `Icons.error_outline` | Merah + teks |
| Tersinkron | `CheckCheck` | `Icons.check_circle_outline` | Hijau + teks |
| Terkunci | `Lock` | `Icons.lock_outline` | Netral/amber |
| Force-complete | `OctagonX` / `Ban` | `Icons.block` | Merah, hanya supervisor |
| Urgent | `Siren` / `AlertTriangle` | `Icons.warning_amber_rounded` | Teks `Urgent` wajib |
| Sedang bertugas | `UserCheck` | `Icons.badge_outlined` | Biru |
| Sedang patroli | `Route` | `Icons.route_outlined` | Biru/amber sesuai konteks |

### 13.7 Aturan copy dan format

- **Bahasa:** seluruh UI pengguna dalam Bahasa Indonesia. Kode error teknis hanya di detail bantuan, bukan pesan utama.
- **Pemisah:** gunakan `·` untuk metadata, `s.d.` untuk rentang waktu/tanggal, koma untuk desimal. Jangan memakai em dash atau en dash di teks UI.
- **Waktu:** konsisten dengan `formatDateTime` yang ada; tampilkan zona waktu hanya bila relevan. Jangan menampilkan waktu relatif tanpa waktu absolut pada data kritis.
- **Nada:** netral, spesifik, tanpa menyalahkan pengguna. Contoh: `Tidak dapat dibatalkan: masih ada patroli berjalan`, bukan `Error 422`.
- **Tombol:** kata kerja + objek bila perlu: `Simpan penugasan`, `Terbitkan jadwal`, `Selesaikan Putaran`, `Tandai selesai`, `Hentikan patroli`.
- **Konfirmasi destruktif:** sebutkan objek dan konsekuensi, lalu tombol destruktif spesifik (`Batalkan penugasan`, `Hentikan patroli`), bukan `Ya`/`OK`.
- **Presence vs tugas:** sakelar presence memakai rekomendasi `Siaga`/`Tidak siaga` setelah Q-12 disetujui; `Online`/`Offline` tetap dipakai untuk status koneksi presence dan bukan status tugas. Jangan menulis `On Duty` untuk status sesi.
- **Bukti outbox:** jangan memakai `Buang dari antrean`; gunakan aksi spesifik `Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, dan `Hapus permanen` sesuai Bagian 11.3. Jangan menghapus bukti diam-diam.
- **Jangan memakai:** `Live`, `Real-time`, `Tersinkron` untuk data lokal, `Selesai` untuk status turunan yang belum memenuhi target, atau `Online` untuk sesi tugas.
- **Angka dan status:** `2/3 putaran`, `2 dari 3 penerima sudah konfirmasi`, `Online · 2 mnt lalu`, `Diperbarui 14.05`.

### 13.8 Aturan aksesibilitas komponen

- Semua status memiliki nama aksesibel yang menyebut label dan maknanya, misalnya `Tidak lengkap, 1 dari 3 putaran`.
- Modal dan dialog memiliki judul yang dirujuk `aria-labelledby`, focus trap, tombol tutup, dan fokus kembali ke pemicu.
- Filter chip dapat dijangkau keyboard; state terpilih diumumkan (`aria-pressed` atau `aria-current`).
- Jangan menyembunyikan informasi penting hanya di tooltip hover; sediakan teks atau elemen yang dapat difokuskan.
- Animasi spinner dan transisi mematuhi reduced motion.
- Gunakan elemen semantik (`button`, `table`, `label`) dan hindari `div` yang dapat diklik.

---

## 14. Screen-by-Screen Wireframes

### 14.1 Konvensi wireframe

- Wireframe bersifat struktural, bukan mockup visual final. Semua label adalah contoh copy Indonesia yang dapat langsung dipakai.
- `[ikon]` menandai tempat ikon wajib, `[...]` menandai kontrol, `(...)` menandai metadata.
- Dashboard digambarkan pada lebar desktop 1280 px dengan sidebar betahap; mobile pada lebar 360-430 dp.
- Setiap status pada wireframe harus memiliki teks; warna hanya penguat.
- Modal digambarkan terpisah di bawah layar induknya.

### 14.2 Wireframe dashboard

#### D-01 Beranda (`/overview`)

```text
+----------------------+--------------------------------------------------------------------+
| SECPAT               | Beranda                                       Diperbarui 14.05 [Segarkan] |
|                      | Ringkasan operasi keamanan hari ini                                |
| OPERASIONAL          +--------------------------------------------------------------------+
| > Beranda            | KESIAPAN SHIFT HARI INI                                            |
|   Personel & Tugas   | [Belum mulai 4] [Sedang bertugas 2] [Sedang patroli 1]             |
|   Jadwal             | [Selesai 3] [Terlewat 1] [Tidak lengkap 1] [Dibatalkan 0]          |
|   Patroli            |                                                                    |
|   Insiden            | +---------------+ +---------------+ +---------------+ +------------+ |
|   Peta lokasi &      | | Petugas online| | Petugas       | | Patroli hari  | | Urgent     | |
|   gedung             | | 5             | | bertugas 3    | | ini 6         | | belum      | |
|                      | | Aplikasi online| | Sesi tugas   | | 2 berjalan    | | dikonfirmasi| |
| KONFIGURASI          | +---------------+ +---------------+ +---------------+ | 2          | |
|   Shift, Rute, ...   |                                                   +------------+ |
|                      | +--------------------------------+ +----------------------------+ |
| LAPORAN & AUDIT      | | PRIORITAS PERHATIAN            | | SEDANG BERJALAN            | |
|   Laporan, Audit     | | [!] 2 urgent belum dikonfirmasi| | Budi · Rute A · 2/3 putaran | |
|                      | |     -> Lihat insiden           | | Sari · Rute B · 1/2 putaran | |
|                      | | [!] 1 penugasan Terlewat       | | -> Lihat semua patroli     | |
|                      | |     -> Lihat jadwal            | +----------------------------+ |
|                      | | [!] 1 Tidak lengkap            | +----------------------------+ |
|                      | | [i] 3 review wajah             | | AKSES CEPAT                | |
|                      | +--------------------------------+ | [Peta lokasi & gedung]     | |
|                      | +--------------------------------+ | [Insiden] [Patroli]        | |
|                      | | INSIDEN URGENT                 | | [Personel & Tugas] [Jadwal]| |
|                      | | #INC-001 Judul · 14.02         | +----------------------------+ |
|                      | | [ikon] Konfirmasi 1/3          |                               |
|                      | +--------------------------------+                               |
+----------------------+--------------------------------------------------------------------+
```

#### D-02 Jadwal dan penugasan (`/admin/schedules`)

```text
+---------------------------------------------------------------------------------------------------+
| Jadwal                                             [Tambah jadwal]                                 |
| Kelola jadwal dan penugasan petugas                                                               |
+---------------------------------------------------------------------------------------------------+
| Desember 2026                 | Senin, 21 Desember 2026                                          |
| [<]  [Kalender bulan]  [>]    | Status eksekusi: [Semua] [Belum mulai] [Sedang bertugas]          |
|  Sen Sel Rab Kam Jum Sab Min  | [Sedang patroli] [Selesai] [Terlewat] [Tidak lengkap] [Dibatalkan]|
|   ...                         |                                                                    |
|                               | +--------------------------------------------------------------+  |
|                               | | SHIFT MALAM · 22.00 s.d. 06.00      [Terbit] [Batalkan]      |  |
|                               | | 2 petugas · 2/4 putaran selesai                              |  |
|                               | |                                                              |  |
|                               | |  [Budi Santoso]                 [ikon] Sedang patroli        |  |
|                               | |  Rute A · 2/3 putaran · [Patroli berjalan]                   |  |
|                               | |  Putaran 2 · [Dalam proses] -> Lihat patroli                 |  |
|                               | |  [ikon kunci] Rute terkunci karena sesi tugas sudah dimulai  |  |
|                               | |                                                              |  |
|                               | |  [Sari Dewi]                    [ikon] Belum mulai           |  |
|                               | |  Rute B · 0/1 putaran                                        |  |
|                               | |  [Edit rute] [Batalkan]                                      |  |
|                               | +--------------------------------------------------------------+  |
|                               |                                                                    |
|                               | [Tambah petugas]                                                   |
+---------------------------------------------------------------------------------------------------+

MODAL TAMBAH PETUGAS (adaptif; desktop tengah, mobile layar penuh)
+---------------------------------------------------------------+
| Tambah petugas                                           [x] |
| Senin, 21 Desember 2026 · Shift Malam                         |
+---------------------------------------------------------------+
| Jadwal & petugas                                              |
| [x] Budi Santoso  budi     [ ] Sari Dewi  sari                |
|                                                               |
| Rute & target putaran                         [+ Tambah rute] |
| [Rute A v]  Target putaran [ 2 ]  [Hapus]                     |
| [Rute B v]  Target putaran [ 1 ]  [Hapus]                     |
|                                                               |
| [Validation summary bila ada error]                           |
|                                  [Batal]  [Simpan penugasan]  |
+---------------------------------------------------------------+
```

#### D-03 Personel & Tugas (`/admin/duty`)

```text
+---------------------------------------------------------------------------------------------------+
| Personel & Tugas                                                       Diperbarui 14.05 [Segarkan]|
| Presence dan konteks tugas petugas                                                                 |
+---------------------------------------------------------------------------------------------------+
| [Online 5] [Sedang bertugas 3] [Patroli berjalan 1] [Perlu perhatian 2]                            |
| Cari petugas: [ Nama, username, perangkat... ]   Filter: [Semua v]                                 |
+---------------------------------------------------------------------------------------------------+
| Petugas             | Presence            | Status tugas       | Rute aktif        | Aktivitas  |
+---------------------+---------------------+--------------------+-------------------+------------+
| Budi Santoso        | Online · 1 mnt lalu | Sedang patroli     | Rute A · 2/3      | Titik B    |
| budi                |                     | [ikon] [ikon]      | [Lihat patroli]   | 14.02      |
+---------------------+---------------------+--------------------+-------------------+------------+
| Sari Dewi           | Offline · 14 mnt    | Sedang bertugas    | -                 | Belum ada  |
| sari                | presence tidak segar| [peringatan]       |                   | aktivitas  |
+---------------------+---------------------+--------------------+-------------------+------------+
| Andi Pratama        | Online · 1 mnt lalu | Online, belum      | -                 | -          |
| andi                |                     | mulai tugas        |                   |            |
+---------------------+---------------------+--------------------+-------------------+------------+
```

#### D-04 Daftar insiden (`/incidents`)

```text
+---------------------------------------------------------------------------------------------------+
| Insiden                                                   [ikon] 3 Urgent aktif                  |
| Ringkasan triage dan tindak lanjut                                                                |
+---------------------------------------------------------------------------------------------------+
| [3 Urgent aktif] [12 Total insiden] [4 Dalam proses] [5 Selesai / ditutup]                         |
+---------------------------------------------------------------------------------------------------+
| Status [Semua v]  Prioritas [Semua v]  Konfirmasi [Semua v]  Cari [..............]  Diperbarui    |
+---------------------------------------------------------------------------------------------------+
| +---------------------------------------------------------------------------------------------+ |
| | #INC-001  Judul insiden                    [ikon] Urgent  [ikon] Terkirim  [!] 1/3 konfirmasi| |
| | Pelapor · 14.02 · Kategori · Ruangan                                                        | |
| +---------------------------------------------------------------------------------------------+ |
| | #INC-002  Judul insiden                    [ikon] Normal  [ikon] Dalam proses                 | |
| +---------------------------------------------------------------------------------------------+ |
+---------------------------------------------------------------------------------------------------+
```

#### D-05 Detail insiden (`/incidents/:id`)

```text
+---------------------------------------------------------------------------------------------------+
| Detail insiden                                     [< Kembali]                                    |
| #INC-001 · Judul laporan                                                                          |
+---------------------------------------------------------------------------------------------------+
| +---------------------------------------------------+ +-----------------------------------------+ |
| | #INC-001  Judul laporan                           | | TINDAKAN CEPAT                          | |
| | [ikon] Urgent   [ikon] Terkirim                   | | [Ubah status]   [Ubah prioritas]        | |
| |                                                   | | [Tindak lanjut] [Catat tindakan]        | |
| | Pelapor: ...      Ruangan: ...                    | | [Buat PDF]                              | |
| | Kategori: ...     Diterima server: 14.02          | |                                         | |
| | Lokasi: -6.2, 106.8 (bila tersedia)               | | PENERIMA BROADCAST                      | |
| | Deskripsi: ...                                    | | 1/3 sudah konfirmasi                    | |
| |                                                   | | Budi  Sudah dikonfirmasi · 14.04        | |
| | LAMPIRAN                                          | | Sari  Terkirim · Belum                  | |
| | [foto] [foto]                                     | | Andi  Antre · Belum                     | |
| |                                                   | |                                         | |
| | TIMELINE TINDAKAN                                 | | TINDAK LANJUT INSIDEN                   | |
| | 14.03 Aksi dicatat oleh Supervisor                | | Sari [ikon] Diterima                    | |
| | 14.02 Status diubah: Diterima                     | | [Tandai selesai] [Batalkan]             | |
| +---------------------------------------------------+ +-----------------------------------------+ |
+---------------------------------------------------------------------------------------------------+
CATATAN A-13: [Tandai selesai] dan [Batalkan] hanya tampil bila route update opsi A
tersedia. Fallback B menyembunyikannya dan menampilkan "Pembaruan status tindak
lanjut belum tersedia" di area TINDAK LANJUT INSIDEN.

MODAL UBAH STATUS (terpisah dari prioritas)
+-----------------------------------------------------------+
| Ubah status insiden                                   [x] |
| Status saat ini: Terkirim                                 |
| Status berikutnya: [ Diterima v ]                         |
| Alasan (muncul hanya bila transisi mewajibkan) [.......]  |
| Catatan (opsional) [..................................]    |
|                                  [Batal]  [Simpan status] |
+-----------------------------------------------------------+
```

#### D-06 Detail patroli (`/admin/patrol/:id`)

```text
+---------------------------------------------------------------------------------------------------+
| Patroli > Detail patroli                             [< Kembali ke Patroli]                       |
| Jadwal / Penugasan: Budi Santoso / Rute A / Putaran 2                                             |
+---------------------------------------------------------------------------------------------------+
| +----------------------------------------------------+ +----------------------------------------+ |
| | Sesi patroli                                       | | KONTEKS PENUGASAN                      | |
| | Budi Santoso · Rute A · Putaran 2                  | | Status: Sedang patroli (read-only)     | |
| | [ikon] Dalam proses · Mulai 14.00                  | | Target putaran: 3                      | |
| |                                                    | | Putaran selesai: 2                     | |
| | CHECKPOINT                                         | | Jadwal: Shift Malam                    | |
| | [v] Titik A  14.01  Bukti 2 foto                   | | [Lihat penugasan]                      | |
| | [v] Titik B  14.02  Selfie [tinjau]                | |                                        | |
| | [ ] Titik C  Belum                                 | | [Hentikan patroli oleh supervisor]     | |
| +----------------------------------------------------+ +----------------------------------------+ |
+---------------------------------------------------------------------------------------------------+

DIALOG HENTIKAN PATROLI
+-------------------------------------------------------------------+
| Hentikan patroli oleh supervisor?                             [x] |
| Sesi Budi Santoso · Rute A · Putaran 2 akan ditutup sebagai       |
| dihentikan supervisor. Tindakan dicatat di audit.                  |
| Alasan wajib [..................................................]  |
|                                  [Batal]  [Hentikan patroli]       |
+-------------------------------------------------------------------+
```

#### D-07 Laporan (`/admin/reports`)

```text
+---------------------------------------------------------------------------------------------------+
| Laporan                                                             [Ekspor CSV]                  |
| Periode [18 Des 2026] s.d. [18 Des 2026]  Kelompok [Hari v]  Gedung [Semua v]               |
| Rute [Semua v]  Petugas [Semua v]                                    [Terapkan filter]         |
+---------------------------------------------------------------------------------------------------+
| [Kepatuhan penyelesaian 82%] [Kunjungan 120] [Total insiden 8] [Rata-rata selesai 35 mnt]           |
+---------------------------------------------------------------------------------------------------+
| EKSEKUSI PENUGASAN                                                                                 |
| [Total 12] [Selesai 7] [Sedang berjalan 2] [Belum mulai 1] [Terlewat 1] [Tidak lengkap 1] [Batal 0]|
| +-----------------------------------------------------------------------------------------------+ |
| | Petugas | Rute | Target | Putaran selesai | Sesi | Status turunan | Catatan override           | |
| | Budi    | Rute A| 3     | 3               | 2    | Selesai        | -                          | |
| | Sari    | Rute B| 2     | 1               | 1    | Tidak lengkap  | -                          | |
| +-----------------------------------------------------------------------------------------------+ |
+---------------------------------------------------------------------------------------------------+
| PER PERIODE | PER PETUGAS | PER RUTE | INSIDEN PER KATEGORI | INSIDEN PER PRIORITAS               |
+---------------------------------------------------------------------------------------------------+
```

#### D-08 Peta lokasi & gedung (`/map`)

```text
+---------------------------------------------------------------------------------------------------+
| Peta lokasi & gedung                                                                               |
| Referensi lokasi dan denah gedung · bukan pelacakan langsung                                      |
+---------------------------------------------------------------------------------------------------+
| [Gedung v] [Lantai v] [Zona v]                                  [Reset tampilan]                  |
| +-----------------------------------------------------------------------------------------------+ |
| |                                                                                               | |
| |                    KANVAS DENAH / SITE MAP YANG ADA                                          | |
| |          (tanpa pin petugas, tanpa jejak rute langsung, tanpa overlay insiden)                | |
| |                                                                                               | |
| +-----------------------------------------------------------------------------------------------+ |
| Keterangan: gunakan halaman ini untuk mengetahui lokasi ruangan, titik, dan gedung.               |
+---------------------------------------------------------------------------------------------------+
```

### 14.3 Wireframe mobile

#### M-01 Shell dan tab Tugas

```text
+--------------------------------------+
| [Av] Budi Santoso     Online · 1 mnt |
|      Satpam           Sedang bertugas|
|      [ikon] Tersambung · Tersinkron  |
|      [ikon] 1 urgent            [=]  |
+--------------------------------------+
|         [ Peta ]   [ Tugas ]         |
+--------------------------------------+
| RINGKASAN AKTIF                      |
| Sedang bertugas · mulai 22.02        |
| Rute A · 2/3 putaran                 |
| Rute B · 0/2 putaran                 |
|                                      |
| KARTU JADWAL                         |
| Shift Malam · 22.00 s.d. 06.00       |
| [ikon] Sedang bertugas               |
| Rute A                   2/3 putaran |
|   [ Berjalan ]                       |
| Rute B                   0/2 putaran |
|   [ Mulai patroli ]                  |
|                                      |
| [           Check-out            ]   |
+--------------------------------------+

DRAWER
+--------------------------------------+
| Budi Santoso                         |
| Presence [sakelar]                  |
| Jadwal & Tugas                       |
| Semua Laporan Insiden                |
| Inbox Darurat                  (1)   |
| Status Sinkronisasi                  |
| Zona & Posko                         |
| Notifikasi                           |
| Rekap Kinerja                        |
| Target & Pencapaian                  |
| Profil & Verifikasi Wajah            |
| Panggil Posko (SOS)                  |
+--------------------------------------+
```

#### M-02 Patroli aktif dan scanner

```text
PANEL PATROLI AKTIF
+--------------------------------------+
| PATROLI AKTIF                        |
| Rute A · Putaran 2 dari 3            |
| Progres checkpoint: 1/3 selesai      |
|                                      |
| [v] Titik A      14.01   Tersinkron  |
| [ ] Titik B      Berikutnya          |
| [ ] Titik C      Belum               |
|                                      |
| [ikon] 1 checkpoint menunggu sinkron |
|                                      |
| [          Scan QR          ]        |
| [      Selesaikan Putaran      ]     |
|                                      |
| Check-out tidak tersedia saat patroli|
| berjalan. Selesaikan putaran dahulu. |
+--------------------------------------+

SCANNER / CHECKPOINT
+--------------------------------------+
| < Tutup        Scan Titik B          |
|            [ KAMERA QR ]             |
|                                      |
| Arahkan kamera ke QR checkpoint      |
|                                      |
| [Pilih dari daftar]                  |
+--------------------------------------+

BOTTOM SHEET CHECKPOINT
+--------------------------------------+
| Titik B                          [x] |
| Urutan 2 dari 3 · Rute A             |
| [ ] Pintu terkunci?         (wajib)  |
| [ ] Kondisi area aman?      (wajib)  |
|                                      |
| Foto bukti                           |
| [Ambil foto] [Tidak tersedia: alasan]|
|                                      |
| [        Lanjutkan / Simpan         ]|
+--------------------------------------+
```

#### M-03 Feed insiden

```text
+--------------------------------------+
| <        Semua Laporan Insiden       |
| Laporan insiden yang dapat Anda lihat|
+--------------------------------------+
| [Data tersimpan di perangkat ·       |
|  dapat belum terbaru]  (bila offline)|
| [Semua] [Darurat] [Diproses] [Selesai]|
+--------------------------------------+
| +----------------------------------+ |
| | #INC-001  Judul insiden          | |
| | [ikon] Urgent  [ikon] Terkirim   | |
| | [ikon] Perlu konfirmasi          | |
| | 14.02 · Kategori · Ruangan       | |
| +----------------------------------+ |
| +----------------------------------+ |
| | #INC-002  Judul insiden          | |
| | [ikon] Normal  [ikon] Diterima   | |
| | [ikon] Bukan penerima            | |
| | [ikon] Menunggu sinkronisasi     | |
| +----------------------------------+ |
|                                      |
| [ + Laporkan Insiden ]               |
+--------------------------------------+
```

#### M-04 Form laporan insiden

```text
+--------------------------------------+
| <        Laporkan Insiden            |
+--------------------------------------+
| DETAIL KEJADIAN                      |
| Judul Temuan *                       |
| [...................................]|
| Deskripsi Kejadian *                 |
| [...................................]|
| [...................................]|
| Tingkat Prioritas *                  |
| [ Urgent v ]                         |
|                                      |
| LOKASI                               |
| Gedung (opsional) [ Batal v ]        |
| Zona (opsional)   [ Batal v ]        |
| Lantai (opsional) [ Batal v ]        |
| Ruangan (opsional)[ Batal v ]        |
| [ikon] Lokasi GPS: diambil saat simpan bila tersedia |
|                                      |
| BUKTI FOTO (opsional, bagian laporan utama) |
| [ + Tambah foto ]  [thumbnail]       |
| Foto melekat pada laporan ini.       |
|                                      |
| [ Batal ]       [ Simpan Laporan ]   |
+--------------------------------------+
```

#### M-05 Detail insiden dan Inbox Darurat

```text
DETAIL INSIDEN
+--------------------------------------+
| <        #INC-001                    |
| Judul insiden                        |
| [ikon] Terkirim   [ikon] Sudah dikonfirmasi · 14.04 |
|                                      |
| Deskripsi ...                        |
| Pelapor · Ruangan · 14.02            |
| Lokasi: -6.2, 106.8                  |
| [Foto laporan]                       |
|                                      |
| KONFIRMASI ANDA                      |
| Sudah dikonfirmasi pukul 14.04       |
| (atau)                               |
| Bukan penerima · hanya dapat melihat |
| (atau)                               |
| [ Konfirmasi ]                       |
+--------------------------------------+

INBOX DARURAT
+--------------------------------------+
| < Inbox Darurat              [SOS]   |
| Peringatan prioritas tinggi          |
+--------------------------------------+
| #INC-001  Judul insiden              |
| [ikon] Urgent · 14.02                |
| Deskripsi singkat ...                |
| [ikon] Penerima belum konfirmasi     |
| [ Konfirmasi ]                       |
| ------------------------------------ |
| #INC-003  Judul insiden              |
| [ikon] Urgent · 14.01                |
| [ikon] Bukan penerima · hanya dapat melihat |
+--------------------------------------+
```

#### M-06 Pusat sinkronisasi

```text
+--------------------------------------+
| <       Status Sinkronisasi          |
+--------------------------------------+
| KONEKSI: Tersambung                  |
| DATA: Perlu tindak lanjut · 1 item   |
| Terakhir tersinkron: 14.05           |
| [ Sinkron sekarang ]                 |
+--------------------------------------+
| [PERLU TINDAK LANJUT (1)]            |
| Laporan insiden #INC-004             |
| Ditolak 14.03 · bukan penerima       |
| Alasan: Anda bukan penerima siaran   |
| [Lihat alasan] [Perbaiki data]       |
| [Coba lagi] [Arsipkan bukti]         |
+--------------------------------------+
| [MENUNGGU SINKRONISASI (2)]          |
| Checkpoint Titik B · 14.04           |
| Foto bukti · 14.04                   |
+--------------------------------------+
| [ARSIP BUKTI (1)]                    |
| Laporan #INC-002 · diarsipkan 13.00  |
| [Lihat arsip] [Hapus permanen]       |
+--------------------------------------+
| [MENCOBA KEMBALI]                    |
| - (kosong)                           |
+--------------------------------------+
```

### 14.4 Register spesifikasi layar (18 field per layar)

Setiap layar penting memakai 18 field yang sama: kode dan nama, peran, tujuan, titik masuk, klasifikasi, tata letak, aksi primer, aksi sekunder, konten/data, state wajib, aturan interaksi, copy kunci, komponen/token, ketergantungan API/data, aturan bisnis/izin, aksesibilitas, responsif, dan kriteria penerimaan.

#### D-01 Beranda

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-01 Beranda (`/overview`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Mengetahui kondisi shift dan tindakan yang perlu diambil sekarang |
| 4. Titik masuk | Login supervisor, sidebar `Beranda`, tautan dari laporan/insiden |
| 5. Klasifikasi desain | Improve (komposisi Beranda) + New (strip ringkasan eksekusi penugasan) |
| 6. Tata letak | Topbar; strip kesiapan 7 status; baris KPI; grid utama: prioritas + sedang berjalan + aksen cepat/insiden urgent |
| 7. Aksi primer | `Segarkan` dan klik kartu status untuk drill-down ke Jadwal/Insiden |
| 8. Aksi sekunder | Buka tautan cepat yang relevan: Personel & Tugas, Patroli, Jadwal |
| 9. Konten & data | Waktu pembaruan, presence online, petugas bertugas, patroli hari ini, urgent belum dikonfirmasi, review wajah, hitungan eksekusi penugasan, daftar terlewat/tidak lengkap |
| 10. State wajib | Loading, error dengan retry, data kosong, sebagian data belum tersedia, data kedaluwarsa, sukses refresh |
| 11. Aturan interaksi | Refresh tidak menggeser layout; link drill-down membawa filter tanggal/status; tidak ada kontrol manual status eksekusi |
| 12. Copy kunci | `Petugas online` subjudul `Aplikasi online`; `Petugas bertugas` subjudul `Sesi tugas aktif`; `Ringkasan penugasan belum tersedia` |
| 13. Komponen & token | `PageTopbar`, `stat-card`, `card`, `EmptyState`, `ErrorState`, `LoadingState`, badge dengan ikon; komponen baru `AssignmentSummaryStrip` |
| 14. Ketergantungan API/data | `GET /admin/overview`; perlu field additive ringkasan eksekusi dari `AssignmentProgressService`; konteks duty/patroli; Q-07 untuk kadensi refresh |
| 15. Aturan bisnis & izin | Hanya supervisor; status eksekusi read-only; jangan tampilkan klaim live atau data outbox perangkat |
| 16. Aksesibilitas | Setiap angka memiliki label lengkap; tombol refresh memiliki nama; strip dapat dijangkau keyboard; status tidak hanya warna |
| 17. Responsif | >= 1200 px grid 4 KPI; 768-1199 px 2 kolom; < 768 px satu kolom dengan urutan prioritas lebih dulu |
| 18. Kriteria penerimaan | Ketujuh status tampil dengan angka yang sama seperti Laporan/Jadwal untuk tanggal sama; online dan bertugas terpisah; semua tautan membuka daftar terfilter; tidak ada teks `live` |

#### D-02 Jadwal dan Penugasan

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-02 Jadwal & Penugasan (`/admin/schedules`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Membuat jadwal, menugaskan petugas ke rute, memantau eksekusi turunan, menerbitkan/membatalkan dengan aman |
| 4. Titik masuk | Sidebar `Jadwal`, drill-down Beranda, `/admin/assignments` redirect, tautan dari Laporan |
| 5. Klasifikasi desain | Improve (halaman + modal) / Pending decision (bulk edit di luar cakupan; Q-11 untuk batch terdiferensiasi atau atomik) |
| 6. Tata letak | Kolom kiri kalender; kolom kanan daftar jadwal dan filter status; kartu jadwal dengan daftar penugasan inline; modal jadwal dan modal penugasan adaptif |
| 7. Aksi primer | `Tambah jadwal` (kosong) atau `Terbitkan` (draft siap) |
| 8. Aksi sekunder | `Tambah petugas`, `Edit rute`, `Batalkan`, `Hapus`, filter status, tautan `Lihat patroli` |
| 9. Konten & data | Shift, tanggal, jam, toleransi, catatan, petugas, rute, target putaran, badge status turunan, progres `n/target putaran`, waktu mulai/selesai, tautan sesi patroli |
| 10. State wajib | Loading, error, kosong (`Belum ada jadwal`), tidak ada penugasan, terkunci, overlap, target invalid, sedang menyimpan, sukses |
| 11. Aturan interaksi | Modal tidak dapat ditutup saat submit; multi-petugas membuat penugasan individual terpisah dengan rute/target sama; field rute/target terkunci setelah duty dimulai; tombol publish nonaktif dengan alasan; cancel memakai konfirmasi; error backend dipetakan ke Indonesia; hasil batch dilaporkan per petugas (`dibuat`/`sudah ada`/`gagal`), respons hilang direkonsiliasi sebelum retry, dan retry hanya untuk petugas gagal |
| 12. Copy kunci | `Rute dan target terkunci karena tugas sudah dimulai.`; `Tidak dapat dibatalkan: masih ada tugas atau patroli berjalan.`; `Minimal 1 penugasan aktif diperlukan untuk menerbitkan.` |
| 13. Komponen & token | `ModalDialog`, `ConfirmDialog`, `ValidationSummary`, `DateTimeField`, `.slot/field/badge`, `assignmentStatus.ts`; chip kunci dengan ikon |
| 14. Ketergantungan API/data | Endpoint admin schedules/assignments yang ada; `POST /admin/assignments` menerima satu `guard_user_id` per permintaan dan dipanggil per petugas dengan payload rute sama; publish, update, cancel/purge; daftar rute/petugas/shift; `GUARD_ALREADY_ASSIGNED`, `GUARD_SCHEDULE_OVERLAP`, lock/cancel; drill-down query filter |
| 15. Aturan bisnis & izin | Hanya supervisor; overlap dicegah; target 1 s.d. 50; multi-petugas bukan tim gabungan dan bukan transaksi atomik; rute berbeda per petugas dilakukan terpisah sampai Q-11 disetujui; tanpa kontrol status eksekusi manual; cancel/purge dibatasi work aktif |
| 16. Aksesibilitas | Modal focus trap, `Esc`, fokus kembali; error diumumkan; label field eksplisit; checkbox petugas dapat dijangkau keyboard |
| 17. Responsif | >= 960 px dua kolom; < 960 px kalender di atas daftar; modal penugasan layar penuh <= 768 px |
| 18. Kriteria penerimaan | Multi-rute tersimpan dengan target benar; multi-petugas menghasilkan penugasan individual terpisah dengan rute/target sama dan hasil per petugas (`dibuat`/`sudah ada`/`gagal`); respons hilang direkonsiliasi dari daftar jadwal sebelum retry dan retry hanya petugas gagal; overlap menampilkan pesan spesifik; lock dan blokir cancel terlihat sebelum dan sesudah error; tidak ada tombol ubah status eksekusi; filter drill-down bekerja |

#### D-03 Personel & Tugas

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-03 Personel & Tugas (`/admin/duty`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Membedakan petugas online dari petugas yang benar-benar bertugas dan melihat konteks rute/patroli |
| 4. Titik masuk | Sidebar `Personel & Tugas`, kartu KPI Beranda |
| 5. Klasifikasi desain | Redesign (menggantikan tampilan presence-only) |
| 6. Tata letak | Topbar; KPI ringkas; bar filter; tabel desktop dengan kolom Petugas, Presence, Status tugas, Rute aktif, Aktivitas terakhir, Aksi; kartu bertumpuk di layar kecil |
| 7. Aksi primer | Memilih baris/tombol `Lihat patroli` atau `Lihat jadwal` |
| 8. Aksi sekunder | Filter kelompok, pencarian, `Segarkan` |
| 9. Konten & data | Nama, username, perangkat, presence + waktu terakhir, status turunan penugasan, rute aktif, putaran, aktivitas terakhir, tautan ke patroli/jadwal |
| 10. State wajib | Loading, error, kosong, filter tanpa hasil, konteks tugas belum tersedia, presence tidak segar |
| 11. Aturan interaksi | Menampilkan semua baris relevan; filter tidak memicu fetch berulang tanpa perlu; tidak ada peta live; waktu pembaruan terlihat |
| 12. Copy kunci | `Online · 2 mnt lalu`; `Sedang bertugas · presence tidak segar`; `Online, belum mulai tugas`; `Konteks tugas belum tersedia` |
| 13. Komponen & token | `PageTopbar`, `LoadingState`, `EmptyState`, `ErrorState`, `.badge`, `StatusChip`-style icon+text; komponen baru `PersonnelDutyTable` |
| 14. Ketergantungan API/data | `GET /admin/presences` (terverifikasi), `GET /admin/duty-sessions`, `GET /admin/patrol-sessions` (terverifikasi); penggabungan atau endpoint additive Q-05; field aktivitas terakhir perlu verifikasi |
| 15. Aturan bisnis & izin | Hanya supervisor; presence bukan duty; status turunan read-only; data GPS presence tidak dipakai untuk pelacakan |
| 16. Aksesibilitas | Tabel memakai header semantik; badge ikon+teks; tautan aksi memiliki nama lengkap (`Lihat patroli Budi Santoso`) |
| 17. Responsif | Tabel penuh >= 960 px; kartu bertumpuk < 960 px; kolom penting (petugas, status, aksi) muncul lebih dulu |
| 18. Kriteria penerimaan | Petugas online tanpa tugas dan petugas bertugas dengan presence tidak segar tampil benar; tidak ada penyamaan online dengan bertugas; tautan membuka detail yang relevan; state data tidak tersedia jujur |

#### D-04 Daftar Insiden

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-04 Daftar Insiden (`/incidents`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Menemukan dan memprioritaskan insiden yang perlu triage atau konfirmasi |
| 4. Titik masuk | Sidebar `Insiden`, kartu urgent Beranda |
| 5. Klasifikasi desain | Improve; filter prioritas dan konfirmasi `Pending decision` bila data list belum tersedia (Q-04) |
| 6. Tata letak | Topbar dengan badge urgent; empat kartu statistik; toolbar filter (status, prioritas, konfirmasi, cari, reset, refresh, waktu); daftar kartu insiden |
| 7. Aksi primer | Membuka detail insiden |
| 8. Aksi sekunder | Mengubah filter, mencari, reset, menyegarkan |
| 9. Konten & data | Status kanonik, prioritas, ringkasan penerima/ack bila tersedia, nomor laporan, pelapor, waktu, kategori/ruangan, thumbnail |
| 10. State wajib | Loading, error, kosong, filter tanpa hasil, pembaruan senyap, data konfirmasi tidak tersedia |
| 11. Aturan interaksi | Polling 15 detik mempertahankan filter, pencarian, gulir; badge urgent memakai ikon+teks; jangan menghitung ulang status lokal di luar data server |
| 12. Copy kunci | `Semua`, `Terkirim`, `Diterima`, `Dalam proses`, `Selesai`, `Ditutup`, `Ditolak`; `Konfirmasi 1/3`; `Belum ada insiden yang cocok dengan filter ini.` |
| 13. Komponen & token | `PageTopbar`, `stat-card`, `triage-item`, `.badge`, `AuthorizedImage`, state views |
| 14. Ketergantungan API/data | `GET /incidents` yang ada; filter server opsional; field/query prioritas dan ack butuh Q-04; jangan mengandalkan field yang belum terverifikasi |
| 15. Aturan bisnis & izin | Hanya supervisor; aksi triage tidak di daftar; status dan ack tidak dicampur |
| 16. Aksesibilitas | Filter berlabel; `aria-live` untuk jumlah hasil setelah refresh; kartu adalah tautan yang dapat difokuskan; waktu absolut tersedia |
| 17. Responsif | Toolbar wrap; kartu tetap satu kolom; statistik 4 kolom -> 2 kolom -> 1 kolom |
| 18. Kriteria penerimaan | Label filter cocok dengan status kanonik; konfirmasi tidak mengubah status; filter dan posisi gulir bertahan setelah polling; tidak ada aksi manual yang tidak sah |

#### D-05 Detail Insiden dan Triage

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-05 Detail Insiden (`/incidents/:id`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Memverifikasi, memprioritaskan, menugaskan tindak lanjut, mencatat aksi, membuat dokumen, dan menutup insiden |
| 4. Titik masuk | Daftar insiden, Beranda urgent, tautan dari notifikasi/audit |
| 5. Klasifikasi desain | Redesign (pemisahan triage dan tindak lanjut) + Pending decision (Q-01, Q-03) |
| 6. Tata letak | Header; kolom utama: fakta, deskripsi, lokasi, lampiran, timeline; aside: tindakan cepat, penerima broadcast, tindak lanjut insiden, zona tolak/tutup |
| 7. Aksi primer | Sesuai state: `Verifikasi insiden`, `Mulai tindak lanjut`, `Tutup insiden`; `Tandai selesai` hanya bila A-13 opsi A tersedia (fallback B menyembunyikannya) |
| 8. Aksi sekunder | `Ubah prioritas`, `Tindak lanjut`, `Catat tindakan`, `Buat PDF`, `Buka kembali`, `Tolak insiden` |
| 9. Konten & data | Nomor laporan, status, prioritas, pelapor, ruangan, kategori, waktu server/perangkat, deskripsi, koordinat/lokasi bila ada, lampiran, recipients + ack, follow-up, actions, documents, audit timeline |
| 10. State wajib | Loading, error, sukses aksi, validasi gagal, transisi tidak diizinkan, sedang menyimpan, tindak lanjut tanpa catatan belum didukung, dokumen belum ada |
| 11. Aturan interaksi | Modal status dan prioritas terpisah sampai endpoint atomik tersedia; alasan prioritas hanya untuk perubahan prioritas; pilihan status mengikuti transisi valid; submit sekali; busy reset di `finally`; muat ulang data setelah sukses; tindak lanjut fallback B bersifat read-only |
| 12. Copy kunci | `Ubah status insiden`; `Ubah prioritas`; `Alasan perubahan prioritas wajib diisi`; `Tindak lanjut insiden`; `Tandai selesai`; `Status berikutnya`; `Pembaruan status tindak lanjut belum tersedia` |
| 13. Komponen & token | `ModalDialog`, `ConfirmDialog`, `ValidationSummary`, `AuthorizedImage`, `.timeline`, `.badge`, chip ack terpisah |
| 14. Ketergantungan API/data | `GET /incidents/:id` (termasuk relasi `assignments`); `PATCH /admin/incidents/:id/priority`, `PATCH /admin/incidents/:id/status`, `POST /admin/incidents/:id/assignments` (satu petugas per permintaan), `POST /admin/incidents/:id/actions`, dokumen; endpoint triage atomik diusulkan; Q-01, Q-03, Q-04. Route khusus daftar/update tindak lanjut yang dipanggil dashboard tidak ada (A-13); fallback: baca daftar dari detail, sembunyikan aksi status manual |
| 15. Aturan bisnis & izin | Hanya supervisor; triage, dokumen, penutupan milik supervisor; tindak lanjut manual terpisah dari eksekusi jadwal; tidak ada pengubahan status insiden oleh petugas |
| 16. Aksesibilitas | Modal berjudul dan focus trap; error diumumkan; timeline terurut semantik; gambar memiliki alt; status + ack tidak hanya warna |
| 17. Responsif | Dua kolom >= 1100 px; satu kolom di bawahnya dengan tindakan cepat tetap di atas atau lengket; modal penuh di layar kecil |
| 18. Kriteria penerimaan | Perubahan status tanpa perubahan prioritas tidak meminta alasan prioritas; kegagalan salah satu langkah tidak menampilkan sukses palsu; hanya status valid yang ditawarkan setelah Q-01; ack tidak mengubah status; tindak lanjut tidak memakai istilah status penugasan jadwal; fallback A-13 tidak memanggil route 404 dan menyembunyikan aksi manual yang belum didukung |

#### D-06 Detail Patroli

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-06 Detail Patroli (`/admin/patrol/:id`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Memeriksa bukti patroli, memastikan kepatuhan, dan menghentikan sesi hanya bila perlu dengan alasan tercatat |
| 4. Titik masuk | Daftar Patroli, tautan sesi dari Jadwal/Personel & Tugas/Beranda |
| 5. Klasifikasi desain | Improve |
| 6. Tata letak | Breadcrumb; header sesi; kolom utama timeline checkpoint/event/bukti; aside konteks penugasan read-only dan aksi force-complete |
| 7. Aksi primer | Review bukti/checkpoint (tidak ada aksi normal selain membaca) |
| 8. Aksi sekunder | `Hentikan patroli oleh supervisor`, kembali ke daftar, buka penugasan |
| 9. Konten & data | Petugas, rute, putaran, status sesi, waktu mulai/selesai, checkpoint, event, foto, selfie, review wajah, alasan force-complete, konteks target penugasan |
| 10. State wajib | Loading, error, sesi aktif, selesai, dihentikan supervisor, bukti belum ada, aksi tidak tersedia untuk sesi selesai |
| 11. Aturan interaksi | Force-complete hanya untuk sesi berjalan; alasan wajib; konfirmasi destruktif; setelah sukses tampilkan alasan dan waktu; status penugasan tidak dapat diedit |
| 12. Copy kunci | `Hentikan patroli oleh supervisor?`; `Sesi ... akan ditutup sebagai dihentikan supervisor.`; `Alasan wajib`; `Patroli dihentikan supervisor · alasan tercatat` |
| 13. Komponen & token | `PageTopbar`, `ConfirmDialog` atau modal khusus, `.timeline`, `.evidence-grid`, badge ikon+teks |
| 14. Ketergantungan API/data | `GET /admin/patrol-sessions/:id`, `POST force-complete`; konteks assignment dapat disusun dari data yang ada atau payload additive Q-05 |
| 15. Aturan bisnis & izin | Supervisor satu-satunya yang dapat force-complete; alasan wajib; audit; setelah dihentikan tidak ada event baru untuk sesi |
| 16. Aksesibilitas | Dialog destruktif jelas; alasan memiliki label dan error; timeline terbaca urut; bukti gambar memiliki alt/keterangan |
| 17. Responsif | Dua kolom >= 960 px; satu kolom di mobile web/tablet dengan aksi berisiko di bawah konteks |
| 18. Kriteria penerimaan | Force-complete tidak dapat dikirim tanpa alasan; sesi selesai tidak menampilkan aksi; konteks penugasan cocok dengan Jadwal; alasan terlihat di mobile setelah pull |

#### D-07 Laporan

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-07 Laporan (`/admin/reports`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Mengevaluasi kepatuhan patroli, eksekusi penugasan, dan insiden dalam periode terfilter |
| 4. Titik masuk | Sidebar `Laporan`, `/admin/audit-logs` terkait |
| 5. Klasifikasi desain | New (bagian `Eksekusi penugasan`) + Improve (CSV) |
| 6. Tata letak | Topbar + ekspor; bar filter; KPI; bagian `Eksekusi penugasan` (ringkasan + tabel); bagian per periode/petugas/rute; breakdown insiden |
| 7. Aksi primer | `Terapkan filter` |
| 8. Aksi sekunder | `Ekspor CSV`, atur ulang |
| 9. Konten & data | Filter tanggal/kelompok/gedung/rute/petugas; KPI; status turunan, target vs putaran selesai, jumlah sesi, catatan override; tabel yang ada |
| 10. State wajib | Loading, error, kosong untuk filter, ekspor gagal, ekspor sukses |
| 11. Aturan interaksi | Semua bagian memakai filter yang sama; angka cocok dengan Beranda/Jadwal; CSV mempertahankan kolom lama + kolom baru; tidak ada data karangan bila field belum tersedia |
| 12. Copy kunci | `Eksekusi penugasan`; `Target putaran`; `Putaran selesai`; `Status turunan`; `Catatan override`; `Tidak ada penugasan pada filter ini` |
| 13. Komponen & token | `PageTopbar`, `.filter-bar`, `.stat-card`, tabel yang ada, `.badge`, state views |
| 14. Ketergantungan API/data | `GET /admin/reports/operations` dan CSV; verifikasi payload sudah memuat rincian target/sesi; jika belum, field additive; definisi periode harus konsisten |
| 15. Aturan bisnis & izin | Hanya supervisor; status turunan read-only; catatan override berasal dari audit force-complete |
| 16. Aksesibilitas | Tabel memiliki caption/heading; tombol ekspor memiliki status sibuk; ringkasan angka dapat dibaca tanpa warna |
| 17. Responsif | Tabel dapat digulir horizontal dengan header tetap; filter wrap; grid KPI responsif |
| 18. Kriteria penerimaan | Untuk filter sama, angka Beranda, Jadwal, dan Laporan identik; CSV berisi kolom target/selesai/status; filter kosong menampilkan pesan jelas |

#### D-08 Peta Lokasi & Gedung

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | D-08 Peta lokasi & gedung (`/map`) |
| 2. Peran utama | Supervisor |
| 3. Tujuan pengguna | Melihat referensi gedung, lantai, ruangan, zona, dan titik |
| 4. Titik masuk | Sidebar, akses cepat Beranda |
| 5. Klasifikasi desain | Improve (label dan ekspektasi) |
| 6. Tata letak | Topbar dengan subjudul keterangan statis; filter gedung/lantai/zona; kanvas peta/denah yang ada; keterangan bawah |
| 7. Aksi primer | Menelusuri peta referensi dan memilih gedung/lantai |
| 8. Aksi sekunder | Reset tampilan, membuka direktori gedung/ruangan |
| 9. Konten & data | Site map/denah yang ada, label gedung/lantai/zona |
| 10. State wajib | Loading, error, gedung belum memiliki denah, filter kosong |
| 11. Aturan interaksi | Tidak ada pin petugas/insiden langsung; tidak ada polling; keterangan statis selalu terlihat |
| 12. Copy kunci | `Peta lokasi & gedung`; `Referensi lokasi dan denah gedung · bukan pelacakan langsung` |
| 13. Komponen & token | `PageTopbar`, `MapPage` yang ada, filter yang ada |
| 14. Ketergantungan API/data | Endpoint gedung/direktori yang ada; tidak perlu backend baru untuk rilis ini; overlay adalah proposal terpisah |
| 15. Aturan bisnis & izin | Hanya supervisor; tidak ada klaim live tracking |
| 16. Aksesibilitas | Kanvas memiliki alternatif teks/daftar lokasi; kontrol filter berlabel |
| 17. Responsif | Kanvas menyesuaikan lebar; panel filter wrap; tidak menyebabkan scroll horizontal halaman |
| 18. Kriteria penerimaan | Tidak ada teks `Peta` polos di navigasi/akses cepat; keterangan statis tampil; tidak ada elemen yang menyiratkan pelacakan langsung |

#### M-01 Shell, Header, dan Tab Tugas

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | M-01 Shell dan Tab Tugas |
| 2. Peran utama | Petugas |
| 3. Tujuan pengguna | Melihat presence, status tugas, sinkron, lalu menjalankan tugas dan patroli dari satu jalur |
| 4. Titik masuk | Setelah login; tab `Tugas`; drawer `Jadwal & Tugas` |
| 5. Klasifikasi desain | Improve (header, kartu tugas, drawer) + Pending decision untuk mulai tugas offline (Q-02) |
| 6. Tata letak | Header identitas (presence, status tugas, indikator sinkron, urgent, drawer); dua tab `Peta`/`Tugas`; ringkasan aktif; daftar kartu jadwal; panel patroli aktif; dock aksi tunggal |
| 7. Aksi primer | Satu aksi sesuai state: `Geser untuk presence` (target copy `Geser untuk Siaga` setelah Q-12), `Mulai tugas`, `Mulai patroli`, `Selesaikan Putaran`, atau `Check-out` |
| 8. Aksi sekunder | Buka drawer, buka pusat sinkronisasi, buka detail insiden/urgent, lihat rute |
| 9. Konten & data | Nama, peran, presence, status turunan penugasan, shift dan jam, rute, `n/target putaran`, badge rute, sync state, jumlah urgent, alasan blokir |
| 10. State wajib | Loading, kosong (`Tidak ada jadwal patroli hari ini.`), error, kedua dimensi sinkron (koneksi: tersambung/tidak ada koneksi; data: tersinkron/menunggu/sedang sinkron/mencoba kembali/perlu tindak lanjut), selesai, terlewat, tidak lengkap, terkunci |
| 11. Aturan interaksi | Hanya satu patroli berjalan; check-out hanya tanpa patroli aktif; route target tercapai tanpa `Ulangi`; tombol tidak tersedia diberi alasan; drawer tidak membuka layar legacy; Q-02 default menonaktifkan `Mulai tugas` offline |
| 12. Copy kunci | `Mulai tugas`; `Mulai patroli`; `Berjalan`; `Selesai`; `Selesaikan Putaran`; `Rute dan target dikunci karena tugas sudah dimulai`; `Aktifkan presence terlebih dahulu` (target copy `Aktifkan Siaga terlebih dahulu` setelah Q-12); target label sakelar `Siaga`/`Tidak siaga`; status presence tetap `Online`/`Offline` |
| 13. Komponen & token | `MainShell`, `IdentityHeader`, `GlassCard`, `StatusChip`, `SlideActionDock`, `TasksTab`, `SyncBanner`, `AppSpacing`, `AppRadius` |
| 14. Ketergantungan API/data | Bootstrap, `GET /my/schedules`, presence, duty start/end, patrol start/complete, sync push/pull; SQLite lokal; Q-02, Q-06 |
| 15. Aturan bisnis & izin | Kepemilikan penugasan; satu duty aktif; satu patroli berjalan; check-out diblokir saat patroli; tidak ada edit status manual; petugas tidak dapat mengubah jadwal/rute |
| 16. Aksesibilitas | Status ikon+teks; tombol utama 44 dp; alasan blokir terbaca screen reader; target sentuh dock besar; tidak hanya warna untuk offline/error |
| 17. Responsif | 360-430 dp; kartu satu kolom; dock aman dari area gestur bawah; teks tombol tidak terpotong |
| 18. Kriteria penerimaan | Hanya ada satu jalur tugas; `Check-out` tidak muncul saat patroli; mulai tugas offline menampilkan alasan sampai Q-02; status derived tampil benar; sakelar presence tidak disamakan dengan status tugas; indikator sinkron menampilkan dimensi koneksi dan data terpisah serta membuka pusat sinkronisasi; tidak ada akses pengguna ke `PatrolScreen`/`DutyHomeScreen` legacy |

#### M-02 Patroli Aktif, Scanner, dan Checkpoint

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | M-02 Patroli Aktif, Scanner, dan Checkpoint |
| 2. Peran utama | Petugas yang memiliki duty aktif |
| 3. Tujuan pengguna | Menyelesaikan checkpoint dan putaran patroli dengan bukti yang valid meski sinyal tidak stabil |
| 4. Titik masuk | Tombol `Mulai patroli` di kartu tugas; panel patroli aktif |
| 5. Klasifikasi desain | Existing (alur scanner/checkpoint) + Improve (state sinkron, copy, larangan check-out) |
| 6. Tata letak | Panel patroli aktif dengan daftar checkpoint; layar scanner QR; bottom sheet checklist; kamera bukti/selfie; tombol `Selesaikan Putaran` |
| 7. Aksi primer | `Scan QR` atau `Selesaikan Putaran` bila semua checkpoint wajib selesai |
| 8. Aksi sekunder | Pilih checkpoint dari daftar, tutup scanner, isi checklist, ambil foto, pilih alasan foto tidak tersedia |
| 9. Konten & data | Rute, nomor putaran, target, daftar checkpoint, status per checkpoint, checklist, foto, selfie, geofence warning, dwell, status sinkron item |
| 10. State wajib | QR tidak valid, di luar geofence, checklist belum lengkap, izin kamera ditolak, foto tidak tersedia dengan alasan, event menunggu sinkron, event ditolak, sesi dihentikan supervisor |
| 11. Aturan interaksi | Scan valid membuka ringkasan/checklist; item wajib memblokir `Lanjutkan`; jangan memalsukan bukti; event disimpan lokal lalu outbox; tidak ada check-out di panel ini; setelah putaran selesai kembali ke panel atau tampilkan tombol putaran berikutnya |
| 12. Copy kunci | `Scan QR`; `Titik B`; `Checklist wajib`; `Tersimpan di perangkat · menunggu sinkronisasi`; `QR tidak dikenali untuk rute ini`; `Selesaikan putaran?` |
| 13. Komponen & token | Widget scanner/checkpoint yang ada, `StatusChip`, `GlassCard`, `AppSpacing`, kamera yang ada; tambahkan indikator state sinkron per item |
| 14. Ketergantungan API/data | `POST /patrol-sessions`, events, complete; outbox dan upload media; validasi urutan, geofence, dwell, selfie di server; pull force-complete |
| 15. Aturan bisnis & izin | Satu patroli berjalan per duty; urutan checkpoint; bukti dan alasan wajib; tidak ada event artificial; supervisor satu-satunya yang dapat force-complete |
| 16. Aksesibilitas | Tombol besar; status checkpoint ikon+teks; peringatan geofence diumumkan; kamera memiliki alternatif input manual sesuai yang ada |
| 17. Responsif | Kamera adaptif orientasi; bottom sheet dapat digulir pada layar pendek; tombol aksi tetap terlihat |
| 18. Kriteria penerimaan | Event offline tersimpan dan ditandai menunggu; event ditolak muncul di `Perlu tindak lanjut`; tidak ada checkpoint yang bisa dilewati tanpa aturan; panel tidak menampilkan check-out; setelah force-complete supervisor event baru terkunci |

#### M-03 Feed Insiden

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | M-03 Feed Insiden |
| 2. Peran utama | Petugas (penerima maupun non-penerima) |
| 3. Tujuan pengguna | Melihat insiden yang dapat diakses, memfilter berdasarkan keadaan, dan membuka detail |
| 4. Titik masuk | Drawer `Semua Laporan Insiden`; tab insiden pada layar laporan |
| 5. Klasifikasi desain | Improve + Pending decision untuk definisi `Diproses` (Q-09) |
| 6. Tata letak | Header dengan subjudul baru; banner cache bila offline; chip filter; daftar kartu insiden; tombol `Laporkan Insiden` |
| 7. Aksi primer | Membuka detail insiden |
| 8. Aksi sekunder | Ganti filter, tarik untuk refresh, buka form laporan |
| 9. Konten & data | Nomor laporan, judul, prioritas, status kanonik, state konfirmasi bila tersedia, badge sinkron item, waktu, kategori/ruangan |
| 10. State wajib | Loading, kosong, error, cache/offline, filter kosong, item menunggu sinkron, item ditolak |
| 11. Aturan interaksi | Data server di-cache; filter `Diproses` memakai `verified` + `in_progress` setelah Q-09; tidak ada status `acknowledged`; kartu menampilkan badge sinkron hanya untuk item lokal yang belum final |
| 12. Copy kunci | `Laporan insiden yang dapat Anda lihat`; `Data tersimpan di perangkat · dapat belum terbaru`; `Semua`, `Darurat`, `Diproses`, `Selesai` |
| 13. Komponen & token | `IncidentFeedScreen`, `GlassCard`, `PageHeader`, filter chip, pill status kanonik, badge sinkron |
| 14. Ketergantungan API/data | `GET /incidents` via repository/cache lokal; prioritas lokal; state konfirmasi butuh payload `canAcknowledge`/recipient (Q-04) |
| 15. Aturan bisnis & izin | Semua petugas dapat melihat insiden; tidak ada aksi triage; filter tidak mengubah data server |
| 16. Aksesibilitas | Chip filter dapat dijangkau dan state terpilih diumumkan; status tidak hanya warna; kartu memiliki label lengkap |
| 17. Responsif | Satu kolom; chip dapat digulir horizontal dengan indikator; teks subjudul membungkus tanpa terpotong |
| 18. Kriteria penerimaan | Subjudul tidak menyebut riwayat perangkat; insiden `verified` muncul di `Diproses` (setelah Q-09) atau chip terpisah; status `acknowledged` tidak pernah muncul sebagai status; cache offline jelas |

#### M-04 Form Laporan Insiden

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | M-04 Form Laporan Insiden (`Laporkan Insiden`) |
| 2. Peran utama | Petugas |
| 3. Tujuan pengguna | Menyimpan laporan insiden lengkap secara lokal lalu mengirimkannya saat online |
| 4. Titik masuk | Tombol `Laporkan Insiden` di feed; aksi cepat yang ada |
| 5. Klasifikasi desain | Improve (GPS untuk semua laporan, copy offline, validasi) |
| 6. Tata letak | Header; bagian Detail kejadian; Lokasi; Bukti foto; tombol `Batal` dan `Simpan Laporan` |
| 7. Aksi primer | `Simpan Laporan` |
| 8. Aksi sekunder | Tambah/hapus foto, pilih lokasi opsional, batal |
| 9. Konten & data | Judul, deskripsi, prioritas, gedung/zona/lantai/ruangan opsional, lokasi GPS best-effort, foto laporan utama |
| 10. State wajib | Loading prioritas, prioritas belum tersinkron, validasi field wajib, izin lokasi ditolak, GPS tidak tersedia, menyimpan, sukses lokal, gagal lokal |
| 11. Aturan interaksi | Foto hanya melekat pada laporan utama; GPS dicoba untuk semua laporan; kegagalan lokasi tidak memblokir; simpan lokal sukses menampilkan snackbar dan badge menunggu sinkron; jangan menampilkan sukses server |
| 12. Copy kunci | `Lokasi diambil otomatis bila tersedia. Foto bersifat opsional.`; `Lokasi tidak tersedia`; `Laporan tersimpan lokal, akan tersinkron saat online` |
| 13. Komponen & token | `IncidentReportScreen`, `GlassCard`, `PageHeader`, `IncidentPhotoSection`, input yang ada |
| 14. Ketergantungan API/data | Repository lokal + outbox `incident.created`; `GET /incident-priorities`; media upload sebelum created; backend menerima field lokasi opsional |
| 15. Aturan bisnis & izin | Laporan milik pelapor; foto hanya dari media pelapor; tidak ada jalur foto terpisah; prioritas mengikuti master data server |
| 16. Aksesibilitas | Label field eksplisit; error di dekat field; tombol simpan 44 dp; snackbar juga dapat dibaca melalui live region |
| 17. Responsif | Form satu kolom; area foto dapat digulir; keyboard tidak menutup tombol simpan secara permanen |
| 18. Kriteria penerimaan | Laporan teks saja mencoba mengambil GPS dan tetap bisa disimpan tanpa GPS; foto tetap di laporan utama; status setelah simpan adalah menunggu sinkron, bukan tersinkron; validasi judul/deskripsi/prioritas bekerja |

#### M-05 Detail Insiden dan Inbox Darurat

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | M-05 Detail Insiden dan Inbox Darurat |
| 2. Peran utama | Petugas (penerima dan non-penerima) |
| 3. Tujuan pengguna | Memahami insiden, mengetahui apakah dirinya penerima, dan mengonfirmasi hanya bila berhak |
| 4. Titik masuk | Feed insiden, notifikasi, drawer `Inbox Darurat`, badge urgent |
| 5. Klasifikasi desain | Improve + Pending decision (field penerima/ack di daftar, Q-04) |
| 6. Tata letak | Detail: header, status + chip konfirmasi, deskripsi/lokasi/lampiran, panel `Konfirmasi Anda`. Inbox: header + `SOS`, daftar kartu urgent dengan state per pengguna |
| 7. Aksi primer | `Konfirmasi` atau `Akui insiden` hanya untuk penerima belum konfirmasi |
| 8. Aksi sekunder | Buka detail, `Segarkan data`, `SOS` di inbox, kembali |
| 9. Konten & data | Status kanonik, prioritas, waktu, deskripsi, lokasi, foto, state konfirmasi, waktu konfirmasi, alasan penolakan |
| 10. State wajib | Loading, error, non-penerima, penerima pending, konfirmasi menunggu sinkron, sudah dikonfirmasi, konfirmasi ditolak, offline, data detail belum termuat |
| 11. Aturan interaksi | Tidak ada tombol konfirmasi untuk non-penerima; konfirmasi tidak mengubah status insiden; tekan sekali dan nonaktifkan saat proses; 4xx terminal tidak di-retry loop; SOS memakai presence online segar untuk memilih penerima, sedangkan urgent memakai sesi duty aktif; keduanya tidak diklaim bisa offline |
| 12. Copy kunci | `Bukan penerima · hanya dapat melihat`; `Perlu konfirmasi`; `Konfirmasi`; `Sudah dikonfirmasi · 14.04`; `Konfirmasi menunggu sinkronisasi`; `Konfirmasi tidak dapat dilakukan: Anda bukan penerima siaran ini.` |
| 13. Komponen & token | `IncidentDetailSheet`, `UrgentInboxScreen`, `StatusChip` (dua chip terpisah), state lokal terstruktur |
| 14. Ketergantungan API/data | `GET /incidents/:id`, `GET /incidents/urgent`, `POST acknowledge`; payload `canAcknowledge`/recipient; cache lokal field status + ack terpisah; Q-04 |
| 15. Aturan bisnis & izin | Semua petugas dapat melihat; hanya penerima yang dapat acknowledge; status insiden tidak berubah karena ack; SOS mengecualikan pelapor dan memakai presence segar; urgent memakai sesi duty aktif |
| 16. Aksesibilitas | Dua chip dibacakan terpisah; tombol konfirmasi memiliki label aksi lengkap; status tidak hanya warna; snackbar/error terbaca screen reader |
| 17. Responsif | Detail dapat digulir; bottom sheet tidak menutupi tombol konfirmasi; kartu inbox satu kolom |
| 18. Kriteria penerimaan | Non-penerima tidak pernah melihat tombol konfirmasi; acknowledgement lokal tidak mengubah status; setelah pull status dan ack tetap benar; konfirmasi ganda tidak terkirim; penolakan terminal terlihat dan tidak loop |

#### M-06 Pusat Sinkronisasi

| Field | Spesifikasi |
| --- | --- |
| 1. Kode & nama | M-06 Pusat Sinkronisasi |
| 2. Peran utama | Petugas |
| 3. Tujuan pengguna | Mengetahui state koneksi dan state data secara terpisah, memahami item tertunda/retry/tindak lanjut, serta mengambil tindakan aman tanpa menghilangkan bukti |
| 4. Titik masuk | Indikator sinkron di header; drawer `Status Sinkronisasi`; banner state `Perlu tindak lanjut` |
| 5. Klasifikasi desain | New + Pending decision (persistensi alasan Q-06, retensi Q-13, kebijakan offline Q-02, visibilitas supervisor Q-08) |
| 6. Tata letak | Header; ringkasan `connection_state` dan `sync_state`; tombol `Sinkron sekarang`; daftar `Perlu tindak lanjut`; daftar `Menunggu sinkronisasi`; daftar `Arsip bukti`; daftar `Mencoba kembali` |
| 7. Aksi primer | `Sinkron sekarang` atau `Coba lagi` saat retryable |
| 8. Aksi sekunder | `Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, `Hapus permanen` (hanya dari arsip), `Lihat laporan`, `Segarkan data` |
| 9. Konten & data | `connection_state`, `sync_state`, jumlah item aktif dan arsip, waktu sinkron terakhir, tipe entitas, waktu lokal, alasan/`last_error`, jumlah percobaan, referensi entitas, status arsip |
| 10. State wajib | 2 label `connection_state`; 5 label `sync_state`; kosong (`Tidak ada item tertunda`); arsip kosong; alasan penolakan tidak tersedia; proses berjalan; selesai; arsip tersedia |
| 11. Aturan interaksi | Koneksi dan data tidak dicampur; `Coba lagi` hanya untuk item retryable atau yang sudah diperbaiki; item `NOT_A_RECIPIENT` tidak di-retry loop; `Arsipkan bukti` memindahkan item ke arsip tanpa menghapus; `Hapus permanen` hanya dari arsip dengan konfirmasi eksplisit; tidak ada penghapusan otomatis saat logout/cache/migrasi; semua aksi nonaktif saat proses berjalan |
| 12. Copy kunci | `Tersambung`; `Tidak ada koneksi`; `Menunggu sinkronisasi`; `Sedang sinkron`; `Mencoba kembali`; `Perlu tindak lanjut`; `Tersinkron`; `Lihat alasan`; `Perbaiki data`; `Coba lagi`; `Arsipkan bukti`; `Hapus permanen`; `Pindahkan item ini ke arsip bukti? Item tidak akan dikirim ke server dan tetap tersimpan di perangkat.`; `Bukti ini akan dihapus permanen dari perangkat dan tidak dapat dipulihkan.` |
| 13. Komponen & token | `GlassCard`, `StatusChip`, `PageHeader`, tombol yang ada, `AppSpacing`; komponen baru `SyncStateIndicator`, `SyncItemTile`, `SyncActionSheet` |
| 14. Ketergantungan API/data | Outbox/sync lokal; receipt `SyncPushService`; retry policy network/408/429/5xx; `last_error` tersedia, sedangkan `error_code`, arsip, dan retensi memerlukan migrasi A-07; count dan waktu dari repository; Q-06, Q-13 |
| 15. Aturan bisnis & izin | Tidak menampilkan sinyal ini ke supervisor tanpa backend (Q-08); media selalu sebelum event dependen; tidak mengubah status server secara lokal; bukti tidak dihapus tanpa aksi eksplisit |
| 16. Aksesibilitas | State koneksi dan state data diumumkan terpisah; daftar item memiliki heading; konfirmasi arsip dan hapus permanen jelas; target sentuh 44 dp; fokus kembali ke item setelah aksi |
| 17. Responsif | Daftar dapat digulir; ringkasan tetap terlihat di atas; item panjang membungkus tanpa memotong alasan |
| 18. Kriteria penerimaan | Kedua dimensi tampil sesuai kondisi dan tidak saling menutupi; kelima label data baku tampil sesuai kondisi; item ditolak tidak pernah tersembunyi di balik `Tersinkron`; aksi outbox sesuai jenis dan konfirmasi; tidak ada bukti hilang tanpa konfirmasi; state setelah reconnect akurat |

---

## 15. Interaction and State Specification

### 15.1 Daftar interaksi kunci

| # | Interaksi | Pemicu | Umpan balik utama | Nonaktif / error | Perilaku offline | Aksesibilitas |
| --- | --- | --- | --- | --- | --- | --- |
| I-01 | Buka detail penugasan inline | Klik kartu jadwal atau `Lihat penugasan` | Area penugasan terbuka; fokus tetap di pemicu | Error muat menampilkan retry inline | Data jadwal dari cache terakhir; tandai waktu | `aria-expanded` pada pemicu |
| I-02 | Tambah/edit penugasan | `Tambah petugas` atau `Edit rute` | Modal terbuka dengan fokus di field pertama; multi-petugas menjelaskan penugasan individual terpisah dengan rute sama | Submit nonaktif saat menyimpan; validasi per field; hasil sebagian per petugas | Memerlukan koneksi; tampilkan alasan | Focus trap; `Esc` menutup bila tidak submit |
| I-03 | Terbitkan jadwal | Klik `Terbitkan` lalu konfirmasi | `Jadwal diterbitkan · n petugas akan menerima jadwal saat sinkronisasi.` | Nonaktif disertai syarat; error server dipetakan | Memerlukan koneksi | Dialog berjudul; fokus kembali ke tombol |
| I-04 | Batalkan penugasan/jadwal | Klik `Batalkan` | Dialog konfirmasi, lalu hasil | Bila work aktif: `Tidak dapat dibatalkan: masih ada tugas atau patroli berjalan.` | Memerlukan koneksi; jangan menghapus data lokal | Dialog destruktif dengan label spesifik |
| I-05 | Drill-down ringkasan Beranda | Klik angka status di strip | Navigasi ke Jadwal dengan filter tanggal/status | Bila filter tidak valid, tampilkan `Filter tidak dikenali` dan reset | Tidak berlaku | Tautan berbentuk tombol/tautan nyata |
| I-06 | Buka konteks petugas | Klik baris Personel & Tugas | Detail patroli atau jadwal terfilter | Bila tidak ada sesi: `Belum ada patroli untuk petugas ini` | Data terakhir; jangan klaim live | Nama tautan menyertakan nama petugas |
| I-07 | Ubah status insiden | Klik `Ubah status` di detail | Modal status; pilihan valid; simpan sekali | Transisi tidak valid: pesan `Status tidak dapat diubah dari <status> ke <status>.` | Memerlukan koneksi | Radio/select berlabel; error diumumkan |
| I-08 | Ubah prioritas insiden | Klik `Ubah prioritas` | Modal prioritas dengan alasan wajib | Alasan kosong: `Alasan perubahan prioritas wajib diisi.` | Memerlukan koneksi | Field wajib ditandai teks, bukan hanya warna |
| I-09 | Tandai tindak lanjut selesai | Klik `Tandai selesai` (hanya bila A-13 opsi A tersedia) | Dialog konfirmasi; catatan bila Q-03 disetujui | Tanpa catatan saat diwajibkan: validasi inline; bila route belum ada aksi tidak ditampilkan | Memerlukan koneksi | Judul dialog menyebut petugas tujuan |
| I-10 | Force-complete patroli | Klik `Hentikan patroli oleh supervisor` | Dialog destruktif dengan alasan wajib | Alasan kosong dan sesi selesai ditolak di UI | Memerlukan koneksi | Fokus di field alasan; error terbaca |
| I-11 | Mulai tugas mobile | Dock `Mulai tugas` | Tombol sibuk `Memulai tugas...`; lalu `Sedang bertugas` | Alasan spesifik di kartu; Q-02 default butuh koneksi | Nonaktif dengan alasan `Memerlukan koneksi` | Tombol 44 dp; alasan terkait tombol |
| I-12 | Mulai patroli mobile | Tombol rute `Mulai patroli` + konfirmasi | Dialog `Mulai patroli Rute A?`; lalu badge `Berjalan` | Bila patroli lain aktif: tombol rute lain nonaktif dan beralasan | Mengikuti aturan server; jangan membuat sesi palsu | Fokus di tombol konfirmasi |
| I-13 | Scan QR / isi checkpoint | Tombol `Scan QR` | Kamera, ringkasan titik, checklist, foto/selfie, status lokal | QR invalid/geofence/checklist belum lengkap punya pesan spesifik | Event dan media disimpan lokal untuk outbox | Tombol kamera besar; alternatif input yang ada |
| I-14 | Selesaikan putaran | Tombol `Selesaikan Putaran` | Dialog konfirmasi; progres `n/target putaran` naik | Checkpoint wajib belum selesai: pesan dan daftar tersisa | Tersimpan lokal; badge `Menunggu sinkronisasi` bila perlu | Status tombol dan alasan terbaca |
| I-15 | Check-out | Tombol `Check-out` di ringkasan tugas | Dialog bila target belum terpenuhi; hasil `Selesai`/`Tidak lengkap` | Tidak tampil saat patroli berjalan | Mengikuti outbox; jangan hapus bukti | Konfirmasi konsekuensi jelas |
| I-16 | Konfirmasi urgent | Tombol `Konfirmasi`/`Akui insiden` | Tombol sibuk; chip berubah setelah sukses | Non-penerima tidak melihat aksi; 4xx terminal menjelaskan alasan | State `Konfirmasi menunggu sinkronisasi`; status insiden tetap | Dua chip terpisah; pengumuman sukses/gagal |
| I-17 | Sinkronkan manual | Tombol `Sinkron sekarang`/`Coba lagi` | State `Sedang sinkron`; koneksi dan data diumumkan terpisah; hasil data salah satu dari lima `sync_state` | Aksi nonaktif saat proses berjalan; item terminal tidak di-retry loop | Data tetap menunggu; koneksi `Tidak ada koneksi` terlihat | Perubahan state diumumkan; tombol tidak dobel |
| I-18 | Kelola item outbox | Aksi per item: `Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, `Hapus permanen` | Panel alasan, mode edit, status percobaan, atau dialog konfirmasi arsip/hapus | `Coba lagi` nonaktif saat proses berjalan atau offline; `Hapus permanen` hanya dari arsip dengan konfirmasi eksplisit | `Lihat alasan` dan `Arsipkan bukti` lokal dapat dilakukan offline; kirim menunggu koneksi | Setiap aksi memiliki label objek spesifik dan fokus kembali ke item |
| I-19 | Filter insiden mobile | Ketuk chip `Diproses` | Chip terpilih; daftar berubah tanpa kehilangan gulir | Bila definisi Q-09 belum final, gunakan chip terpisah | Filter bekerja pada cache | `aria-pressed`/state terpilih diumumkan |
| I-20 | Simpan laporan insiden | Tombol `Simpan Laporan` | Snackbar lokal; kartu menampilkan `Menunggu sinkronisasi` | Validasi field; prioritas belum tersinkron | Lokal-first, GPS tidak tersedia tidak memblokir | Error fieldInText; tombol sibuk nonaktif |

### 15.2 Aturan umpan balik dan dialog

- **Satu niat, satu submit:** tombol submit langsung nonaktif saat ditekan dan kembali di `finally`. Jangan ada dua panggilan yang hasilnya diklaim sebagai satu sukses.
- **Pesan sukses konkret:** sebut objek dan dampak, misalnya `Jadwal diterbitkan · 2 petugas akan menerima jadwal saat sinkronisasi.` Hindari `Berhasil!`.
- **Pesan error spesifik:** petakan kode server ke penyebab dan langkah berikutnya. Tampilkan error di dekat konteks; gunakan `role="alert"` untuk error yang harus segera diketahui.
- **Konfirmasi destruktif:** semua aksi yang membatalkan, menghapus, menghentikan, atau mengakhiri dengan konsekuensi wajib memiliki dialog dengan judul, konsekuensi, dan tombol berlabel spesifik.
- **Tidak ada toast untuk error yang membutuhkan tindakan:** error lock, cancel, ack ditolak, atau sync ditolak harus persisten sampai pengguna menutup, memperbaiki, atau menyegarkan.
- **Polling tidak mengganggu:** jangan menutup modal, mereset filter, atau melompatkan posisi gulir saat data diperbarui.
- **Disabled harus menjelaskan:** kontrol nonaktif karena aturan bisnis wajib memiliki teks alasan yang terlihat atau terhubung lewat `aria-describedby`.
- **Koneksi dan data tidak dicampur:** banner koneksi tidak boleh menutupi status data; `Perlu tindak lanjut` selalu terlihat.
- **Bukti outbox dilindungi:** tidak ada aksi tunggal `Buang dari antrean`; arsip dan hapus permanen adalah aksi berbeda dengan konsekuensi yang dinyatakan eksplisit.

### 15.3 Matriks cakupan state per layar

| Layar | Memuat | Kosong | Error | Offline / sinkron | Sebagian | Izin / terkunci | Sukses aksi |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Beranda | Ya | Ya | Ya | Tidak ada UI khusus | Ya (ringkasan belum tersedia) | Tidak | Refresh dan drill-down |
| Jadwal | Ya | Ya | Ya | Indikator data terakhir | Ya (sebagian batch gagal) | Ya (rute terkunci, cancel diblokir) | Terbit/cancel/simpan |
| Personel & Tugas | Ya | Ya | Ya | Tidak ada UI khusus | Ya (konteks belum tersedia) | Tidak | Segarkan |
| Daftar insiden | Ya | Ya | Ya | Tidak ada UI khusus | Ya (ack belum tersedia) | Tidak | Filter/refresh |
| Detail insiden | Ya | Tidak berlaku | Ya | Tidak ada UI khusus | Ya | Ya (transisi tidak valid) | Status/prioritas/tindak lanjut/dokumen |
| Detail patroli | Ya | Ya | Ya | Tidak | Ya | Ya (sesi selesai) | Force-complete |
| Laporan | Ya | Ya | Ya | Tidak | Tidak | Tidak | Ekspor |
| Peta | Ya | Ya | Ya | Tidak | Tidak | Tidak | Reset/filter |
| Mobile Tugas | Ya | Ya | Ya | Ya (dua dimensi: koneksi + data) | Ya (alasan blokir) | Ya (rute terkunci) | Mulai/selesai/check-out |
| Mobile Patroli aktif | Ya | Ya | Ya | Ya | Ya (event tertunda) | Ya (geofence/checklist) | Checkpoint/putaran |
| Mobile Feed | Ya | Ya | Ya | Ya (cache) | Ya | Tidak | Filter/refresh |
| Mobile Form laporan | Ya | Tidak berlaku | Ya | Ya | Ya (GPS tidak tersedia) | Ya (prioritas belum sinkron) | Simpan lokal |
| Mobile Detail/Urgent | Ya | Ya | Ya | Ya | Ya | Ya (non-penerima) | Konfirmasi |
| Mobile Pusat sinkron | Ya | Ya | Ya | Ya (dua dimensi) | Ya | Ya (item terminal) | Sinkron/coba lagi/lihat alasan/perbaiki/arsipkan/hapus permanen |

### 15.4 Kamus pemetaan error ke copy Indonesia

| Kode / kondisi | Konteks | Copy UI | Tindakan berikutnya |
| --- | --- | --- | --- |
| `ASSIGNMENT_ROUTES_LOCKED` | Edit rute/target | `Rute dan target terkunci karena tugas sudah dimulai.` | Tutup modal, tampilkan read-only |
| `ASSIGNMENT_HAS_ACTIVE_WORK` | Cancel jadwal/penugasan | `Tidak dapat dibatalkan: masih ada tugas atau patroli berjalan.` | Tetap di halaman, segarkan status |
| `PATROL_SESSION_IN_PROGRESS` | End duty/check-out atau cancel | `Selesaikan patroli yang sedang berjalan terlebih dahulu.` | Arahkan ke patroli aktif |
| `GUARD_SCHEDULE_OVERLAP` | Tambah penugasan | `Petugas ini sudah memiliki penugasan yang beririsan pada waktu tersebut.` | Pilih petugas/waktu lain |
| `GUARD_ALREADY_ASSIGNED` | Tambah penugasan | `Petugas ini sudah memiliki penugasan pada jadwal tersebut.` | Tampilkan per petugas; lanjutkan petugas lain |
| Sebagian batch penugasan gagal | Tambah multi-petugas | `n petugas ditambahkan · m gagal: <alasan>` | Penugasan berhasil tetap tersimpan; perbaiki petugas yang gagal |
| `NOT_A_RECIPIENT` | Acknowledgement | `Hanya petugas yang menerima siaran yang dapat mengonfirmasi insiden ini.` | Segarkan data, tandai terminal |
| `INVALID_SEQUENCE` | Event checkpoint | `Urutan checkpoint tidak sesuai. Selesaikan checkpoint sebelumnya terlebih dahulu.` | Kembali ke daftar checkpoint |
| `CHECKPOINT_NOT_IN_SESSION` | Event checkpoint | `Checkpoint ini bukan bagian dari rute sesi yang sedang berjalan.` | Scan ulang QR yang benar |
| `FIXED_ROUTE_ORDER_VIOLATION` | Event checkpoint | `Checkpoint ini harus diselesaikan sesuai urutan rute.` | Tampilkan checkpoint berikutnya |
| Validasi 422 umum | Form | Tampilkan pesan per field dari server di `ValidationSummary` + field terkait | Perbaiki input, pertahankan nilai lain |
| 403 peran | Aksi terlarang | `Anda tidak memiliki akses untuk tindakan ini.` | Kembali ke halaman yang diizinkan |
| 409 konflik / transisi tidak valid | Status/aksi | `Aksi tidak dapat dilakukan pada status saat ini. Segarkan data untuk melihat status terbaru.` | Segarkan detail |
| 429 / 408 / 5xx | Sync atau request | `Server sedang sibuk atau tidak merespons. Data akan dicoba lagi.` | Retry otomatis; `Coba lagi` manual |
| Jaringan putus | Request/sync | `Tidak ada koneksi · data tersimpan di perangkat` | Tampilkan state koneksi; coba saat pulih |
| Error lokal penyimpanan | Form mobile | `Laporan gagal disimpan di perangkat. Coba lagi.` | Pertahankan input pengguna |
| Kode tidak dikenal | Semua | `Terjadi kendala. Coba lagi.` + detail teknis di area bantuan | Log dan retry aman |

> Kode transisi tidak valid dan kode error lokal tambahan belum terverifikasi di sumber; implementasi harus memeriksa nama kode aktual dan memakai pemetaan ini sebagai kontrak copy, bukan mengarang respons server.

### 15.5 Aturan keyboard dan fokus dashboard

- `Tab` mengikuti urutan visual: topbar, filter, aksi utama, konten, aksi sekunder.
- Modal: fokus masuk ke field pertama yang relevan atau tombol tutup; `Tab` berputar di dalam modal; `Esc` menutup bila bukan submit berjalan; fokus kembali ke pemicu setelah tutup.
- `Enter` pada form mengirim satu kali; `Space`/`Enter` pada chip dan tautan berfungsi.
- Lightbox bukti: panah kiri/kanan, `Esc` menutup (sudah ada di detail insiden).
- Jangan menggunakan `outline: none` tanpa pengganti `:focus-visible`.

---

## 16. API and Data Dependencies

### 16.1 Prinsip

- Blueprint ini tidak mengubah API, database, migrasi, atau dependensi. Semua endpoint di bawah adalah kontrak yang sudah ada atau usulan **additive** yang harus disetujui sebelum implementasi.
- Backend tetap sumber kebenaran untuk status insiden, status penugasan turunan, sesi, lock, dan override.
- Jangan membangun UI yang bergantung pada field yang belum diverifikasi. Gunakan state `belum tersedia` dan tautan ke sumber yang ada.
- Semua field waktu memakai format yang sudah dipakai klien (ISO 8601 dari server, diformat lokal oleh `formatDateTime`/DateFormatter yang ada).

### 16.2 Endpoint dan layanan yang sudah terverifikasi

Prefix versi API adalah `/api/v1`; path di bawah ditulis relatif terhadap prefix tersebut. Tabel ini memuat endpoint yang diverifikasi di `apps/server/routes/api.php`, bukan usulan.

| Area | Endpoint / layanan | Status | Dipakai oleh |
| --- | --- | --- | --- |
| Auth & bootstrap | `POST /auth/login`, `GET /auth/me`, `GET /bootstrap` | `[source]` ada di `routes/api.php` | Shell, login, pull awal |
| Darurat / SOS | `POST /sos` (khusus peran guard) | `[source]` | Tombol SOS, Inbox Darurat |
| Jadwal petugas | `GET /my/schedules` | `[source]` | Tab Tugas |
| Presence | `GET /presence`, `POST /presence` (`status`: `online`/`offline`) | `[source]`; `online` adalah gerbang mulai duty dan sumber penerima SOS; penerima urgent berasal dari sesi duty aktif; presence terpisah dari sesi tugas | Sakelar presence (target copy `Siaga`/`Tidak siaga`, Q-12), header |
| Duty | `POST /duty-sessions/start`, `POST /duty-sessions/{dutySession}/end` | `[source]` | Tab Tugas, check-out |
| Patroli petugas | `POST /patrol-sessions`, `POST /patrol-sessions/{patrolSession}/events`, `POST /patrol-sessions/{patrolSession}/complete` | `[source]` | Scanner/panel patroli |
| Insiden petugas | `GET /incidents`, `GET /incidents/urgent`, `GET /incidents/{incident}`, `POST /incidents/{incident}/acknowledge` | `[source]` | Feed, Inbox Darurat, detail |
| Sync & media | `POST /sync/push`, `GET /sync/pull`, `GET /sync/status`, upload media (`upload-sessions`, `content`, `complete`, `download`) | `[source]` | Outbox, laporan, bukti |
| Master data petugas | `GET /incident-priorities`, `GET /checkpoints`, `GET /routes/{route}`, `GET /checkpoints/qr-keys` | `[source]` | Form laporan, checkpoint |
| Overview | `GET /admin/overview` | `[source]` | Beranda |
| Presence admin | `GET /admin/presences` | `[source]` | Personel & Tugas |
| Duty & patrol admin | `GET /admin/duty-sessions`, `GET /admin/patrol-sessions`, `GET /admin/patrol-sessions/{id}`, `POST /admin/patrol-sessions/{id}/force-complete` | `[source]` | Personel & Tugas, Patroli, Detail Patroli |
| Jadwal & penugasan admin | Resource `/admin/schedules`, `/admin/assignments`, `POST /admin/schedules/{schedule}/publish`, `DELETE /admin/schedules/{schedule}/purge`, `DELETE /admin/assignments/{assignment}/purge` | `[source]`; `POST /admin/assignments` menerima satu `guard_user_id` per permintaan dan tidak ada endpoint batch atomik | Jadwal & Penugasan |
| Insiden admin | `GET /admin/incidents`, `PATCH /admin/incidents/{incident}/priority`, `PATCH /admin/incidents/{incident}/status`, `POST /admin/incidents/{incident}/assignments`, `POST /admin/incidents/{incident}/actions`, dokumen (`GET /admin/incidents/{incident}/documents`, `POST /admin/incidents/{incident}/documents`, `GET /admin/documents/{document}/download`); detail dibaca lewat `GET /incidents/{incident}` yang memuat relasi `assignments` | `[source]`; `POST` menugaskan satu `assigned_to_user_id` per permintaan; route daftar/update tindak lanjut yang dipanggil dashboard tidak ditemukan (lihat A-13) | Daftar/Detail Insiden |
| Laporan | `GET /admin/reports/operations` (`format=json` atau `format=csv`) | `[source]` | Laporan |
| Layanan turunan | `AssignmentProgressService` (derived execution + summary), `IncidentService` (status kanonik), `OperationsReportService` (metrik), `SyncPushService`, `DutySessionService`, `PatrolSessionService` | `[source]` diverifikasi audit | Semua tampilan status |
| Master admin lain | `/admin/guards`, `/admin/shifts`, `/admin/routes`, `/admin/checkpoints`, `/admin/buildings`, `/admin/zones`, `/admin/devices`, `/admin/face-verifications` | `[source]` di rute | Layar konfigurasi yang ada |

### 16.3 Kebutuhan data additive dan usulan kontrak

| # | Kebutuhan desain | Kondisi saat ini | Usulan minimal | Kompatibilitas | Pertanyaan / klasifikasi |
| --- | --- | --- | --- | --- | --- |
| A-01 | Ringkasan eksekusi penugasan di Beranda | `AssignmentProgressService::summary()` ada; payload overview belum memuatnya `[source]` | Tambahkan objek additive `assignment_summary` (hitungan per status turunan) untuk tanggal hari ini | Field opsional; UI fallback bila absen | `[derived]` Additive; tidak perlu skema baru |
| A-02 | Konteks duty/route/patrol di Personel & Tugas | `presences`, `duty-sessions`, `patrol-sessions` tersedia; bentuk penggabungan belum dipastikan `[assumption]` | Compose di klien dari endpoint yang ada bila efisien, atau endpoint admin additive berisi baris petugas + presence + assignment + patroli aktif + aktivitas terakhir | Jangan duplikasi sumber; presence tetap field terpisah | Q-05; `Pending decision` bila perlu endpoint baru |
| A-03 | Filter prioritas dan `Perlu konfirmasi` di daftar insiden | Daftar punya status dan pencarian; field ack list belum pasti `[assumption]` | Tambahkan query opsional prioritas dan ack; sertakan ringkasan penerima/ack pada item daftar bila belum ada | Additive query/field; jangan rusak respons lama | Q-04; `Pending decision` untuk field list |
| A-04 | Simpan status dan prioritas atomik | Dua endpoint terpisah dipanggil berurutan `[source]` | Endpoint triage additive yang menerapkan perubahan opsional prioritas/status dalam satu transaksi dan satu catatan perubahan | Endpoint lama dipertahankan | `[derived]`; butuh persetujuan backend |
| A-05 | Validasi transisi status | Backend membatasi nilai status; transisi belum dibatasi `[source]` | Tabel transisi di service + kode error stabil; UI hanya menawarkan transisi valid | Butuh Q-01; migrasi data lama dipertimbangkan | Q-01; `Pending decision` |
| A-06 | Catatan penyelesaian tindak lanjut | Tombol manual ada; kolom catatan belum diverifikasi `[source]` audit | Jangan tambah kolom sebelum Q-03; bila disetujui, tambah kontrak yang sesuai rencana migrasi | Additive field/endpoint | Q-03; `Pending decision` |
| A-07 | Alasan penolakan, arsip, dan retensi bukti outbox | Outbox lokal memiliki `status` (`pending`/`synced`/`rejected`), `attempts`, dan `last_error` nullable; belum ada `error_code`, status arsip, atau metadata retensi `[source]` | Bila Q-06/Q-13 disetujui, migrasi lokal additive: simpan alasan ramah + `error_code` bila tersedia, waktu percobaan terakhir, status arsip + waktu arsip, dan metadata retensi/hapus permanen. Hapus metadata dan hapus file fisik adalah dua langkah; file hanya dihapus setelah pemeriksaan referensi media. Jangan hapus baris lama saat migrasi | Hanya lokal; perilaku server tidak berubah; wajib rencana rollback | Q-06, Q-13; `Pending decision` |
| A-08 | Visibilitas kendala sinkron petugas bagi supervisor | Tidak ada sinyal rejected outbox di server `[source]` audit | Jangan tampilkan sampai ada laporan server yang eksplisit; bila disetujui, endpoint additive terbatas | Jangan kirim data biometrik/isi perangkat | Q-08; `Pending decision` |
| A-09 | Bagian eksekusi penugasan di laporan dan CSV | Metrik penugasan sudah dihitung service; bentuk payload/CSV perlu verifikasi `[assumption]` | Tambahkan field additive target/selesai/status turunan per petugas/rute dan kolom CSV | Kolom lama dipertahankan | `[derived]`; verifikasi kontrak |
| A-10 | Pemisahan status dan acknowledgement di lokal | Cache lokal mencampur `acknowledged` sebagai status `[source]` | Migrasi SQLite lokal setelah skema v7: `incident_status` kanonik + `acknowledgement_state` terpisah; pull merekonsiliasi status | Wajib untuk P0; rencanakan rollback lokal | F-06; `Improve` wajib |
| A-11 | Status `incomplete`/`missed` di mobile | Tersedia di server; belum ditampilkan eksplisit di mobile `[source]` | Sertakan status turunan read-only pada data jadwal/penugasan yang di-pull bila field sudah ada; jangan hitung manual | Additive payload bila belum ada | `[assumption]`; koordinasi dengan A-01 |
| A-12 | GPS laporan teks saja | Backend menerima field lokasi opsional `[source]`; klien hanya mengambil saat ada foto | Panggil capture lokasi best-effort untuk semua laporan | Tidak ada perubahan server | F-10; `Improve` |
| A-13 | Kontrak daftar dan pembaruan tindak lanjut insiden | `GET /incidents/{incident}` memuat relasi `assignments`; `POST /admin/incidents/{incident}/assignments` ada dan menerima satu `assigned_to_user_id`; `apps/dashboard/src/api/incidents.ts` masih menyediakan helper `GET /admin/incidents/{id}/assignments` yang tidak terpakai, dan UI detail memanggil `PATCH /admin/incidents/{incident}/assignments/{assignment}` yang tidak ada di `routes/api.php` `[source]` | Ketergantungan implementasi dengan dua alternatif: **(A)** tambahkan route additive daftar/update yang tervalidasi, terotorisasi, dan tercatat audit; **(B)** fallback aman tanpa route baru: baca daftar dari relasi `assignments` pada `GET /incidents/{incident}`, pertahankan `POST` untuk menambah, sembunyikan `Tandai selesai`/`Batalkan`, dan tampilkan `Pembaruan status tindak lanjut belum tersedia` | Pilihan A butuh test backend + kontrak tipe; pilihan B tidak mengubah backend dan tidak boleh memanggil route 404 | F-12; Q-03; `Pending decision` untuk opsi A; fallback B boleh diimplementasikan lebih dulu |
| A-14 | Batch penugasan multi-petugas dengan rute/target berbeda atau atomik | Dashboard memanggil `POST /admin/assignments` per petugas dengan payload `routes` yang sama; server menerima satu `guard_user_id` per permintaan, tidak ada endpoint batch atomik, dan tidak ada idempotency key `[source]` | Pertahankan batch fan-out individual untuk rilis ini dengan rekonsiliasi daftar sebelum retry. Bila Q-11 disetujui, tambahkan kontrak additive yang menerima daftar pasangan petugas/rute/target dengan hasil per item, idempotensi bila dibutuhkan, dan aturan kegagalan sebagian yang jelas | Additive; endpoint lama tetap; jangan mengubah arti `POST /admin/assignments` | Q-11; `Pending decision` |

### 16.4 Kontrak field yang harus konsisten

| Objek | Field wajib untuk UI | Aturan |
| --- | --- | --- |
| Incident | `id`, `report_number`, `title`, `description`, `status`, `priority`, `received_at_server`, `occurred_at_device`, `reporter`, `recipients`, `canAcknowledge` (detail), ringkasan ack (list bila tersedia) | `status` hanya enam nilai kanonik; ack tidak pernah masuk `status` |
| Incident recipient | `user_id`, `notification_status`, `acknowledged_at`, `duty_session_id` (nullable) | Nama status penerima dipetakan ke label Indonesia; jangan tampilkan kode mentah. `duty_session_id` terisi untuk penerima urgent dari sesi duty dan `null` untuk penerima SOS. |
| Assignment progress | `execution_status`, `routes[].target`, `routes[].completed_runs`, `routes[].in_progress`, sesi patroli | `execution_status` hanya tujuh nilai turunan; read-only |
| Schedule | `status`, `duty_date`, `shift`, `starts_at`, `ends_at`, penugasan | Publish/cancel mengikuti aturan server |
| Patrol session | `id`, `run_number`, `status`, `assignment_id`, `route_id`, checkpoint/event, ringkasan putaran | Status lokal `active` dipetakan ke `in_progress` server melalui mapping yang ada |
| Sync state | `connection_state`, `sync_state`, item outbox (`entity_type`, `entity_id`, `status`, `last_error`, `attempts`, `recorded_at_device`, tambahan usulan `error_code`, `archived_at`, metadata retensi) | Dua dimensi tidak boleh digabung; terminal 4xx bukan retryable; arsip mempertahankan bukti; jangan hapus alasan |
| Report metrics | metrik periode, per petugas/rute, target vs selesai, status turunan | Angka harus sama dengan sumbernya di Jadwal/Beranda |

### 16.5 Alur data ringkas

```mermaid
flowchart LR
    DB[(PostgreSQL)] --> API[Laravel API]
    API --> OV[GET /admin/overview<br/>+ assignment_summary]
    API --> ADM[Admin endpoints<br/>schedules · duty · patrol · incidents · reports]
    API --> MOB[Mobile endpoints<br/>bootstrap · my schedules · sync · incidents]
    MOB --> SQL[(SQLite lokal + outbox)]
    SQL --> UI[Mobile UI state<br/>presence · duty · patroli · sync]
    ADM --> DASH[Dashboard UI state<br/>status kanonik · derived · ack]
    OV --> DASH
    UI --> PUSH[POST /sync/push]
    PUSH --> API
```

### 16.6 Batasan yang tidak boleh dilanggar implementasi

- Jangan menambah kolom status eksekusi manual pada tabel penugasan.
- Jangan menambah dependensi UI atau mengganti framework untuk mencapai desain ini.
- Jangan membuat endpoint yang mengubah status insiden dari mobile.
- Jangan menganggap `presence` sebagai bukti duty atau sebaliknya.
- Jangan memakai data lokasi untuk pelacakan langsung tanpa desain privasi dan persetujuan produk terpisah.
- Jangan menjanjikan batch multi-petugas sebagai operasi atomik, penugasan tim, atau rute berbeda per petugas tanpa kontrak A-14/Q-11.
- Jangan memanggil route tindak lanjut yang tidak ada; gunakan fallback A-13 sampai opsi A tersedia.
- Jangan menghapus bukti outbox tanpa aksi arsip atau hapus permanen yang eksplisit dan migrasi yang disetujui.
- Semua perubahan skema, baik server maupun migrasi SQLite lokal, memerlukan rencana migrasi dan rollback sendiri sebelum dieksekusi.

---

## 17. Accessibility and Responsive Guidelines

### 17.1 Standar aksesibilitas

Target minimum adalah **WCAG 2.2 Level AA** untuk dashboard dan mobile, dengan fokus khusus pada pengguna yang bekerja cepat, di bawah tekanan, dan kadang dengan satu tangan.

| Area | Aturan wajib | Cara verifikasi |
| --- | --- | --- |
| Persepsi warna | Status selalu memiliki ikon dan teks; warna bukan satu-satunya pembeda | Periksa setiap badge/chip di mode gelap/terang dan dalam tampilan skala abu-abu |
| Kontras | Teks normal >= 4.5:1; teks besar/ikon penting >= 3:1; border kontrol >= 3:1 bila menjadi satu-satunya penanda | Ukur pasangan token di atas kartu glass dan latar kanvas, bukan hanya nilai hex mentah |
| Keyboard | Semua kontrol dapat dijangkau dan dioperasikan dengan keyboard di dashboard | Uji urutan `Tab`, `Shift+Tab`, `Enter`, `Space`, `Esc` pada setiap modal dan filter |
| Fokus | Fokus selalu terlihat; modal memerangkap fokus dan mengembalikannya ke pemicu | Uji dengan keyboard tanpa mouse |
| Bahasa | Dokumen memakai `lang="id"`; istilah teknis dijelaskan | Pemeriksaan HTML dan review copy |
| Form | Label selalu terlihat dan terasosiasi; error spesifik di dekat field; field wajib ditandai teks | Uji screen reader dan validasi kosong |
| Gerak | Hormati `prefers-reduced-motion` dan `disableAnimations`; tidak ada kedipan atau gerak otomatis berulang | Uji preferensi reduced motion |
| Ukuran target | Mobile minimal 44 x 44 dp; dashboard minimal 32 x 32 px untuk ikon, 36-40 px untuk tombol utama | Inspeksi dan uji sentuh |
| Zoom/reflow | Konten tetap dapat digunakan pada zoom 200% dan lebar 320 px tanpa kehilangan fungsi | Uji zoom browser dan layar sempit |
| Waktu | Tidak ada batas waktu buatan pada modal atau notifikasi penting; error persisten sampai ditangani | Uji modal dibiarkan terbuka |

### 17.2 Status tidak boleh mengandalkan warna

| Status | Ikon wajib | Teks wajib | Warna pendukung |
| --- | --- | --- | --- |
| Terkirim | Kirim/jam | `Terkirim` | Netral |
| Diterima | Perisai centang | `Diterima` | Biru |
| Dalam proses | Jam/proses | `Dalam proses` | Amber |
| Selesai | Centang | `Selesai` | Hijau |
| Ditutup | Arsip | `Ditutup` | Netral |
| Ditolak | Silang | `Ditolak` | Merah |
| Belum mulai | Lingkaran kosong | `Belum mulai` | Netral |
| Sedang bertugas | Lencana petugas | `Sedang bertugas` | Biru |
| Sedang patroli | Rute | `Sedang patroli` / `Berjalan` | Biru |
| Terlewat | Jam peringatan | `Terlewat` | Amber/merah sesuai konteks, selalu dengan teks |
| Tidak lengkap | Peringatan | `Tidak lengkap` | Amber |
| Dibatalkan | Silang/stop | `Dibatalkan` | Merah/netral dengan teks |
| Online (presence) | Sinyal | `Online · <waktu>` | Hijau/netral |
| Offline (presence) | Sinyal mati | `Offline · <waktu>` | Netral/amber |
| Sakelar presence aktif | Sakelar aktif | `Siaga` (rekomendasi Q-12) | Hijau/netral |
| Sakelar presence nonaktif | Sakelar nonaktif | `Tidak siaga` (rekomendasi Q-12) | Netral/amber |
| Tersambung | Sinyal | `Tersambung` | Netral |
| Tidak ada koneksi | Sinyal mati | `Tidak ada koneksi` | Netral/amber |
| Menunggu sinkron | Jam | `Menunggu sinkronisasi` | Amber |
| Sedang sinkron | Sinkron berputar | `Sedang sinkron` | Biru |
| Mencoba kembali | Ulang | `Mencoba kembali` | Amber |
| Perlu tindak lanjut | Segitiga peringatan | `Perlu tindak lanjut` | Merah |
| Tersinkron | Centang ganda | `Tersinkron` | Hijau |
| Bukan penerima | Info | `Bukan penerima · hanya dapat melihat` | Netral |
| Sudah dikonfirmasi | Centang ganda | `Sudah dikonfirmasi · <waktu>` | Hijau/biru |

**Aturan semantik:** teks status harus tetap bermakna jika ikon dan warna dihapus. Jangan memakai istilah `Status merah` atau `Badge hijau` dalam dokumentasi UI atau nama aksesibel.

### 17.3 Struktur heading dan navigasi

- Setiap halaman memiliki satu `h1` di `PageTopbar`/`TopAppBar`, judul kartu memakai `h2`, subbagian memakai `h3`. Jangan melompati level heading.
- Sidebar memiliki landmark `nav` dengan label; area konten memiliki `main`; daftar filter memiliki grup berlabel.
- Tautan `Lewati ke konten` yang ada di `AppShell` dipertahankan dan berfungsi.
- Di mobile, tombol kembali harus memiliki urutan fokus logis dan tidak menutup dialog tanpa konfirmasi bila ada perubahan belum disimpan.

### 17.4 Form, error, dan pengumuman

- Label selalu terlihat, bukan hanya placeholder. Placeholder hanya contoh.
- `ValidationSummary` merangkum error dan menautkan ke field; fokus berpindah ke ringkasan atau field pertama yang error.
- Pesan error memakai `role="alert"` atau `aria-live="assertive"` bila membutuhkan tindakan segera; pesan sukses non-kritis memakai `aria-live="polite"`.
- Di mobile, snackbar lokal tidak boleh menjadi satu-satunya indikator status penting; badge/list item harus tetap ada setelah snackbar hilang.
- Tombol sibuk memiliki `aria-busy`/state nonaktif dan teks progres, bukan hanya spinner.

### 17.5 Panduan responsif dashboard

Breakpoint berikut mengikuti aturan CSS yang sudah ada (`640px`, `960px`, `1200px` untuk shell/komponen) dan ditetapkan untuk perilaku desain. Verifikasi nilai aktual di `styles.css` sebelum menambah media query baru.

| Rentang | Perilaku shell | Grid konten | Tabel | Modal / dialog |
| --- | --- | --- | --- | --- |
| >= 1280 px | Sidebar penuh | KPI 4 kolom; Beranda 2 kolom utama + aside | Tabel penuh tanpa gulir horizontal bila muat | Modal `size="lg"` terpusat, maksimal lebar yang ada |
| 961-1279 px | Sidebar penuh atau dipadatkan sesuai shell | KPI 4 kolom; panel dapat bertumpuk bila sempit | Tabel dapat digulir horizontal | Modal terpusat dengan margin aman |
| 641-960 px | Sidebar kolaps/overlay sesuai shell | KPI 2 kolom; konten satu kolom | Tabel menjadi kartu atau gulir horizontal dengan header | Modal hampir penuh, header/aksi tetap terlihat |
| <= 640 px | Navigasi overlay/drawer | Satu kolom; aksi cepat 2 kolom | Tabel menjadi daftar kartu berlabel | Lembar layar penuh; tombol aksi lebar penuh di bawah |

**Aturan tambahan:**

- Jangan menyembunyikan kolom status penting hanya karena layar sempit; pindahkan ke baris kedua kartu.
- Toolbar filter harus membungkus baris; jangan membuat halaman melebar horizontal.
- Tabel panjang memakai kontainer gulir dengan `caption`/heading; jangan memotong teks status menjadi elipsis tanpa label lengkap di tooltip/aria.
- Kanvas peta mempertahankan rasio dan tidak memicu overflow halaman.

### 17.6 Panduan responsif mobile

| Aspek | Aturan |
| --- | --- |
| Lebar utama | Optimalkan untuk 360-430 dp; tidak ada teks atau tombol yang terpotong pada 360 dp |
| Tablet/landscape | Konten tetap satu kolom yang nyaman dibaca; panel dapat memanfaatkan lebar tetapi tombol tetap dalam jangkauan |
| Safe area | Hormati status bar, notch, dan area gestur bawah; dock aksi berada di atas inset bawah |
| Keyboard | Field yang difokuskan tetap terlihat; tombol simpan dapat dijangkau saat keyboard terbuka |
| Bottom sheet | Tinggi maksimal 85-90% layar, dapat digulir, header dan tombol aksi tetap terlihat |
| Kamera | Preview mengikuti rasio yang ada; kontrol tutup dan lampu senter dapat dijangkau satu tangan |
| Daftar panjang | Gunakan daftar yang ada atau `ListView`; jangan membuat semua kartu glass berat dengan blur di daftar panjang |
| Teks besar | Hormati skala teks sistem; tombol boleh membungkus dua baris tetapi tidak terpotong |

### 17.7 Daftar periksa QA aksesibilitas

- [ ] Semua status di layar yang diubah memiliki ikon + teks dan lolos uji skala abu-abu.
- [ ] Semua modal dapat dibuka, dioperasikan, dan ditutup dengan keyboard; fokus kembali ke pemicu.
- [ ] Semua field memiliki label; error terhubung ke field dan ringkasan.
- [ ] Semua tombol ikon memiliki nama aksesibel.
- [ ] Tidak ada informasi penting yang hanya ada saat hover.
- [ ] Preferensi reduced motion dihormati oleh spinner/transisi/animasi.
- [ ] Target sentuh mobile minimal 44 dp.
- [ ] Halaman lolos zoom 200% dan lebar 320/360 dp tanpa kehilangan fungsi.
- [ ] Kontras teks dan kontrol diuji pada tema gelap dan terang.
- [ ] Perubahan state sinkron diumumkan tanpa membanjiri screen reader.
- [ ] Sakelar presence (target copy `Siaga`) mengumumkan status aktif/nonaktif dan tidak tertukar dengan chip status tugas.
- [ ] Dimensi koneksi dan data dapat dibedakan tanpa warna dan tidak saling menutupi.

---

## 18. Open Questions and Product Decisions

Semua pertanyaan di bawah masih **Pending decision** sampai dijawab oleh pemilik produk. Rekomendasi di kolom terakhir adalah default desain yang aman, bukan keputusan yang sudah disetujui.

### Q-01: Matriks transisi status insiden

- **Dampak:** menentukan pilihan status yang muncul di UI, validasi backend, alasan wajib, test kontrak, dan apakah insiden dapat dibuka kembali.
- **Alternatif:** (A) hanya transisi maju dasar tanpa buka kembali; (B) matriks usulan Bagian 10.1 dengan buka kembali beralasan; (C) tetap mengizinkan semua enam status seperti sekarang.
- **Konsekuensi:** A paling mudah diaudit tetapi menghambat koreksi kesalahan; B memberi alur yang jelas tetapi butuh validasi service, test matriks, dan penanganan data lama; C mempertahankan risiko lompatan status yang tidak valid.
- **Rekomendasi:** Setujui matriks Bagian 10.1 sebagai dasar validasi service, lalu tinjau khusus `verified -> rejected`, `resolved -> rejected`, pembukaan kembali `closed`, dan `rejected -> submitted`. Wajibkan alasan untuk tolak, buka kembali, dan perubahan prioritas.
- **Persetujuan product owner:** **Ya, wajib.**

### Q-02: Kebijakan mulai tugas saat offline

- **Dampak:** apakah `Mulai tugas` tersedia tanpa koneksi; risiko event patroli yatim; pengalaman petugas di area tanpa sinyal; kebutuhan grace policy server.
- **Alternatif:** (A) wajib koneksi untuk mulai tugas; (B) antre mulai tugas offline dengan waktu perangkat, bukti presence lokal, dan jendela grace server; (C) aturan berbeda per situs/penugasan.
- **Konsekuensi:** A aman dan sederhana tetapi memblokir petugas di area blank spot; B mendukung lapangan tetapi melemahkan kesegaran presence dan membutuhkan kebijakan, test, serta kemungkinan perubahan kontrak; C paling kompleks dan sulit dijelaskan.
- **Rekomendasi:** Gunakan A untuk rilis saat ini dengan copy `Mulai tugas memerlukan koneksi internet`. Aktifkan B hanya jika operasi menegaskan mulai tugas offline sebagai kebutuhan wajib dan menyetujui jendela grace serta bukti presence.
- **Persetujuan product owner:** **Ya, wajib.**

### Q-03: Catatan penyelesaian tindak lanjut insiden

- **Dampak:** apakah dialog `Tandai selesai` memiliki field catatan wajib; kebutuhan kolom/endpoint backend; kualitas audit tindak lanjut manual.
- **Alternatif:** (A) catatan penyelesaian wajib; (B) catatan opsional; (C) tanpa catatan, hanya waktu dan aktor.
- **Konsekuensi:** A memberi jejak audit terbaik tetapi menambah friksi dan membutuhkan dukungan penyimpanan; B seimbang tetapi tidak menjamin konteks; C paling ringan tetapi tidak menjelaskan apa yang diselesaikan.
- **Rekomendasi:** Wajibkan catatan singkat bila skema/endpoint mendukung; jangan menampilkan field catatan sampai Q-03 disetujui dan migrasi direncanakan. Jika tidak didukung, gunakan konfirmasi + timeline aktor/waktu dan catat sebagai batasan.
- **Persetujuan product owner:** **Ya, wajib.**

### Q-04: Field penerima/acknowledgement pada payload daftar insiden

- **Dampak:** apakah daftar insiden dapat menampilkan jumlah konfirmasi dan filter `Perlu konfirmasi`; apakah mobile dapat menyembunyikan tombol `Konfirmasi` tanpa membuka detail; menghindari N+1 request.
- **Alternatif:** (A) tambahkan field penerima/ack ringkas pada payload daftar; (B) ambil detail setiap item saat dibuka; (C) jangan tampilkan state konfirmasi di daftar.
- **Konsekuensi:** A paling baik untuk pengalaman dan performa bila field sudah tersedia; B menambah latensi dan beban; C mengurangi kejelasan tetapi aman.
- **Rekomendasi:** Verifikasi bentuk daftar saat ini; bila belum ada, tambahkan field additive ringkas (`can_acknowledge`, ringkasan penerima/ack) tanpa mengubah field lama. Untuk inbox urgent mobile, tetap ambil detail bila field daftar tidak lengkap, dan jangan tampilkan tombol sebelum status penerima diketahui.
- **Persetujuan product owner:** **Tidak wajib untuk verifikasi teknis; perlu kesadaran produk.** Persetujuan diperlukan bila menambah filter atau memperluas data yang ditampilkan di daftar.

### Q-05: Sumber data konteks tugas untuk Personel & Tugas

- **Dampak:** apakah tabel dapat menampilkan status penugasan, rute aktif, putaran, dan aktivitas terakhir; kebutuhan endpoint baru atau penggabungan di klien; beban request.
- **Alternatif:** (A) gabungkan `presences`, `duty-sessions`, `patrol-sessions` di klien; (B) tambahkan endpoint admin additive berisi baris konteks; (C) tetap presence-only.
- **Konsekuensi:** A menghindari endpoint baru tetapi bisa boros dan rumit; B lebih bersih tetapi menambah pekerjaan backend; C tidak memenuhi kebutuhan supervisor.
- **Rekomendasi:** Uji A terlebih dahulu; bila jumlah request atau konsistensi waktu tidak memadai, setujui B sebagai endpoint additive. Jangan menampilkan kolom seolah data tersedia sebelum verifikasi; gunakan state `Konteks tugas belum tersedia`.
- **Persetujuan product owner:** **Tidak untuk pemilihan teknis; Ya bila penambahan endpoint masuk lingkup rilis.**

### Q-06: Persistensi alasan penolakan outbox

- **Dampak:** apakah pusat sinkronisasi dapat menampilkan alasan spesifik per item ditolak; kebutuhan migrasi lokal; kemampuan dukungan.
- **Alternatif:** (A) gunakan field outbox yang sudah ada bila menyimpan kode/alasan; (B) tambahkan kolom lokal pada migrasi berikutnya; (C) tampilkan kode generik tanpa alasan.
- **Konsekuensi:** A tanpa biaya bila tersedia; B memberi UX yang baik tetapi menambah migrasi lokal dan test; C membingungkan petugas.
- **Rekomendasi:** Outbox terverifikasi memiliki `last_error` dan `attempts`, tetapi belum ada `error_code` atau metadata arsip/retensi. Gunakan `last_error` untuk `Lihat alasan` sekarang; bila menyimpan alasan terstruktur, tambahkan di migrasi lokal setelah v7 bersama keputusan Q-13 tanpa menghapus baris lama. Tidak perlu perubahan server.
- **Persetujuan product owner:** **Tidak wajib (teknis).** Perlu persetujuan bila ingin menyimpan riwayat penolakan jangka panjang atau mengekspornya.

### Q-07: Kadensi refresh Beranda

- **Dampak:** ekspektasi kesegaran data, beban server, label waktu, test polling, dan potensi kesan real-time.
- **Alternatif:** (A) manual saja; (B) 30 detik seperti implementasi Beranda saat ini; (C) 15 detik seperti daftar insiden; (D) dapat dikonfigurasi.
- **Konsekuensi:** A paling hemat tetapi data mudah basi; B seimbang untuk ringkasan; C lebih segar tetapi menambah beban dan ekspektasi; D fleksibel tetapi menambah kompleksitas.
- **Rekomendasi:** Pertahankan 30 detik untuk Beranda/Personel/Patroli dengan tombol `Segarkan` dan timestamp, serta 15 detik untuk daftar insiden. Jangan memakai istilah live; tinjau ulang setelah data pengukuran tersedia.
- **Persetujuan product owner:** **Ya, wajib** karena menyangkut ekspektasi operasional supervisor.

### Q-08: Visibilitas penolakan sinkronisasi petugas bagi supervisor

- **Dampak:** apakah Beranda dapat menampilkan baris perhatian tentang perangkat petugas yang memiliki item ditolak; kebutuhan sinyal server; privasi data perangkat.
- **Alternatif:** (A) tidak ada visibilitas sampai ada sinyal server; (B) sinyal agregat non-sensitif dari perangkat; (C) ekspor dukungan manual oleh petugas.
- **Konsekuensi:** A jujur tetapi supervisor tidak tahu masalah sync; B berguna tetapi menambah kontrak dan privasi; C aman tetapi lambat.
- **Rekomendasi:** Gunakan A untuk rilis ini. B hanya jika server benar-benar menerima laporan rejected outbox yang tidak memuat data biometrik atau isi perangkat, dan ditampilkan sebagai `Petugas melaporkan kendala sinkronisasi` tanpa detail sensitif.
- **Persetujuan product owner:** **Ya bila memilih B;** tidak ada perubahan produk bila tetap A.

### Q-09: Definisi filter `Diproses` di mobile

- **Dampak:** insiden `verified` muncul atau hilang dari tab `Diproses`; ekspektasi petugas; test filter lintas platform.
- **Alternatif:** (A) `Diproses` mencakup `verified` + `in_progress`; (B) ganti nama chip menjadi status spesifik `Diterima` dan `Dalam proses`; (C) hanya `in_progress`.
- **Konsekuensi:** A paling sesuai alur kerja tetapi perlu penjelasan; B paling eksplisit tetapi menambah chip; C konsisten secara harfiah tetapi petugas bisa melewatkan insiden terverifikasi yang belum ditindaklanjuti.
- **Rekomendasi:** Pilih A dan dokumentasikan di label bantuan/filter bahwa `Diproses` berarti sudah diverifikasi atau sedang ditindaklanjuti. Jika tidak disetujui, pilih B daripada C untuk mencegah insiden terverifikasi tersembunyi.
- **Persetujuan product owner:** **Ya, wajib.**

### Q-10: Cakupan pesan error kunci rute di ScheduleAdmin

- **Dampak:** apakah pesan `Rute dan target terkunci karena tugas sudah dimulai` hanya muncul dari state klien atau juga dari error server `ASSIGNMENT_ROUTES_LOCKED`; kualitas test.
- **Alternatif:** (A) verifikasi pemetaan error saat ini dan tambahkan test; (B) andalkan `assignmentEditLocked` di klien saja; (C) tampilkan kode mentah.
- **Konsekuensi:** A aman bila state klien tertinggal; B rapuh terhadap data basi; C buruk untuk pengguna.
- **Rekomendasi:** Lakukan A: petakan `ASSIGNMENT_ROUTES_LOCKED`, `ASSIGNMENT_HAS_ACTIVE_WORK`, dan `PATROL_SESSION_IN_PROGRESS` ke copy Indonesia, tambahkan test E2E/unit, dan pertahankan chip kunci di UI.
- **Persetujuan product owner:** **Tidak wajib (verifikasi teknis);** perlu persetujuan hanya bila copy atau perilaku bisnis diubah.

### Q-11: Cakupan batch penugasan multi-petugas

- **Dampak:** menentukan apakah satu modal dapat membuat penugasan dengan rute/target berbeda per petugas atau atomik; bentuk kontrak API additive A-14; perilaku kegagalan sebagian; ekspektasi supervisor.
- **Alternatif:** (A) pertahankan perilaku sekarang: pilih beberapa petugas membuat penugasan individual terpisah dengan rute/target sama, permintaan per petugas, kegagalan sebagian dilaporkan per petugas; (B) tambah endpoint batch additive yang menerima daftar pasangan petugas/rute/target dengan hasil per item; (C) batasi modal ke satu petugas per kali untuk menyederhanakan UI.
- **Konsekuensi:** A jujur terhadap API saat ini dan cukup untuk shift dengan rute seragam; B mendukung rute berbeda sekaligus tetapi butuh kontrak, idempotensi, validasi overlap lintas item, dan test backend; C paling sederhana tetapi menambah friksi.
- **Rekomendasi:** Gunakan A untuk rilis ini. Setiap permintaan per petugas memiliki transaksi dan `assignment_id` sendiri; tidak ada rollback lintas petugas. Hasil per petugas harus dibedakan sebagai `dibuat`, `sudah ada`, atau `gagal`. Bila respons hilang, rekonsiliasi lewat daftar penugasan jadwal sebelum retry, dan retry hanya petugas yang gagal. Jangan mengasumsikan `POST /admin/assignments` mendukung idempotency key; bila dibutuhkan, masukkan sebagai usulan additive A-14. Jangan menjanjikan atomisitas, rollback penuh, penugasan tim, atau rute berbeda per petugas dalam satu batch. Evaluasi B hanya bila operasi terbukti rutin membutuhkan rute berbeda per petugas.
- **Persetujuan product owner:** **Ya, wajib** bila memilih B atau mengubah cakupan batch; A adalah default aman.

### Q-12: Copy sakelar presence `On Duty`/`Off Duty`

- **Dampak:** label sakelar di drawer dan helper `Aktifkan ... terlebih dahulu`; risiko `On Duty` disalahartikan sebagai `Sedang bertugas`; konsistensi dengan backend `POST /presence` yang tetap memakai `online`/`offline`.
- **Alternatif:** (A) ganti copy UI menjadi `Siaga`/`Tidak siaga` sambil mempertahankan payload dan semantik backend; (B) pertahankan `On Duty`/`Off Duty` dengan penjelasan tambahan; (C) hapus sakelar manual dan serahkan ke aturan server (tidak disarankan tanpa perubahan backend).
- **Konsekuensi:** A paling jelas membedakan presence dari sesi tugas, tetapi mengubah label yang familiar dan membutuhkan pembaruan copy/helper/test; B minim perubahan tetapi risiko salah arti tetap tinggi; C mengubah perilaku produk.
- **Rekomendasi:** Setujui A: `Siaga`/`Tidak siaga` untuk sakelar UI, helper `Aktifkan Siaga terlebih dahulu`, status presence tetap `Online`/`Offline`, dan backend tetap menerima `online`/`offline`. Jangan memakai `Siaga` sebagai nama penerima urgent; penerima ditentukan backend (urgent: sesi duty aktif; SOS: presence segar). Sampai disetujui, pertahankan label lama tanpa menyamakannya dengan `Sedang bertugas`.
- **Persetujuan product owner:** **Ya, wajib.**

### Q-13: Retensi dan hapus permanen bukti outbox

- **Dampak:** berapa lama item ditolak dan arsip bukti disimpan; kapan `Arsipkan bukti` dan `Hapus permanen` tersedia; integritas referensi media lokal; kebutuhan migrasi lokal A-07; keamanan bukti dan kepatuhan retensi.
- **Alternatif:** (A) arsip lokal persisten tanpa hapus permanen di UI, sehingga hanya dapat dibersihkan lewat dukungan/prosedur admin; (B) arsip lokal dengan `Hapus permanen` eksplisit setelah masa retensi tertentu; (C) hapus otomatis setelah N hari/penyimpanan penuh (tidak disarankan untuk bukti lapangan).
- **Konsekuensi:** A paling aman tetapi penyimpanan dapat membesar; B memberi kontrol pengguna dengan risiko jika konfirmasi lemah; C berisiko kehilangan bukti dan melanggar ekspektasi audit.
- **Rekomendasi:** Pilih B hanya setelah lama retensi dan pemilik keputusan ditetapkan; sampai itu, jangan sembunyikan atau hapus item otomatis. Sediakan `Arsipkan bukti` sebagai pemindahan non-destruktif yang mempertahankan baris outbox (`payload_json`), referensi media, berkas bukti lokal, alasan penolakan, waktu, `attempts`, dan status pengiriman asli. Status arsip tidak pernah berarti tersinkron. Batasi `Hapus permanen` ke arsip dengan konfirmasi eksplisit serta retensi yang disetujui. Bedakan penghapusan metadata outbox dari penghapusan file fisik: periksa seluruh referensi media lokal dan jangan menghapus file yang masih direferensikan item outbox lain, aktif maupun arsip.
- **Persetujuan product owner:** **Ya, wajib.**

### 18.1 Ringkasan status persetujuan

| Pertanyaan | Status | Default aman sampai dijawab |
| --- | --- | --- |
| Q-01 | Pending decision | Pertahankan validasi server; jangan tampilkan klaim transisi yang tidak sah |
| Q-02 | Pending decision | `Mulai tugas` memerlukan koneksi |
| Q-03 | Pending decision | Jangan bangun field catatan yang belum didukung |
| Q-04 | Verifikasi teknis + kesadaran produk | Ambil detail saat item dibuka bila daftar belum memuat ack |
| Q-05 | Verifikasi teknis, persetujuan bila endpoint baru | Tampilkan state `Konteks tugas belum tersedia` |
| Q-06 | Verifikasi teknis | Jangan sembunyikan item ditolak; tampilkan kode/alasan yang tersedia |
| Q-07 | Pending decision | Refresh 30 detik + timestamp, tanpa klaim live |
| Q-08 | Pending decision | Tidak ada sinyal rejected outbox di dashboard |
| Q-09 | Pending decision | Jangan gabungkan `verified` ke `Diproses` sebelum disetujui |
| Q-10 | Verifikasi teknis | Tangani error lock secara defensif dan tampilkan copy Indonesia |
| Q-11 | Pending decision (A default aman) | Batch multi-petugas = penugasan individual terpisah dengan rute/target sama; hasil per petugas `dibuat`/`sudah ada`/`gagal`; rekonsiliasi daftar sebelum retry dan retry hanya yang gagal; kegagalan sebagian dilaporkan per petugas |
| Q-12 | Pending decision | Pertahankan label lama sambil memisahkan presence dari status tugas; backend tetap `online`/`offline` |
| Q-13 | Pending decision | Jangan hapus bukti otomatis; tampilkan alasan yang ada, jangan klaim arsip/hapus permanen sebelum migrasi disetujui |

### 18.2 Asumsi tambahan yang perlu dikonfirmasi sebelum implementasi

- `[assumption]` Penanggung jawab produk menyetujui arah visual yang mempertahankan glass monochrome dan tidak mengganti font/palet.
- `[assumption]` Tidak ada kebutuhan bulk edit penugasan lintas jadwal dalam rilis ini; jika ada, evaluasi halaman khusus terpisah.
- `[assumption]` Peta tidak membutuhkan overlay operasional sampai desain telemetry dan privasi disetujui.
- `[assumption]` Kapasitas data admin cukup untuk menggabungkan endpoint presence/duty/patrol, atau endpoint additive akan disetujui.
- `[assumption]` Perubahan skema lokal SQLite untuk ack split, alasan penolakan, arsip, dan retensi dapat dijadwalkan bersama rilis mobile setelah Q-13 disetujui.
- `[assumption]` Label `Siaga`/`Tidak siaga` disetujui sebelum copy dan helper terkait diubah di seluruh dashboard/mobile/test.

### 18.3 Ringkasan revisi konsistensi

- **Q-11:** fan-out tetap individual per petugas; hasil per petugas dibedakan `dibuat`/`sudah ada`/`gagal`; respons hilang direkonsiliasi lewat daftar penugasan jadwal sebelum retry; retry hanya petugas gagal; idempotency key tidak diasumsikan dan hanya diusulkan lewat A-14.
- **Q-13:** arsip mempertahankan baris outbox, payload, referensi media, berkas lokal, alasan, waktu, percobaan, dan status pengiriman asli; hapus metadata dibedakan dari hapus file fisik; file media hanya dihapus bila tidak direferensikan item lain, aktif maupun arsip.
- **Q-12:** semua penggunaan `Siaga`/`Tidak siaga` adalah copy target atau kondisional; label lama tetap default sampai product owner menyetujui Q-12; diagram, wireframe, acceptance criteria, dan implementation mapping tidak menyatakannya sudah aktif.

Daftar keputusan yang masih menunggu product owner tetap **Q-01 sampai Q-13** pada tabel 18.1, dengan urutan prioritas di Bagian 22.3. Revisi ini tidak menetapkan keputusan baru.

---

## 19. Design Priority Matrix

### 19.1 Skala prioritas desain

- **P0:** wajib dibekukan dan diimplementasikan lebih dulu karena menyangkut kebenaran status, keselamatan aksi, atau risiko disagreement supervisor-petugas.
- **P1:** penting untuk operasi harian dan visibilitas; dapat menyusul setelah fondasi P0.
- **P2:** peningkatan kepercayaan, efisiensi, atau kebersihan; risiko sedang/rendah.
- **P3:** kosmetik atau bergantung pada kebutuhan masa depan yang belum disetujui.
- **Pending:** desain tidak boleh dikunci sebelum pertanyaan produk dijawab.

| ID | Pekerjaan desain | Temuan | Prioritas | Dampak | Upaya | Klasifikasi | Ketergantungan |
| --- | --- | --- | --- | --- | --- | --- | --- |
| DP-01 | Kontrak enam status insiden + pemisahan ack di UI, model, cache, dan fixture | F-01, F-06, F-15 | **P0** | Sangat tinggi: antrean benar, status tidak mundur | Sedang | Improve | Migrasi SQLite lokal; Q-04 untuk daftar |
| DP-02 | Inbox urgent sadar penerima + state penolakan defensif | F-02, F-18 (sebagian) | **P0** | Tinggi: menghilangkan aksi mustahil dan salah paham | Sedang | Improve | Q-04; field `canAcknowledge`; persistence alasan Q-06 |
| DP-03 | Spesifikasi workspace penugasan: inline + modal adaptif, batch individual multi-petugas, lock/cancel copy, label turunan, filter | F-03, F-04, F-17, Q-10 | **P0 (design freeze)** | Tinggi: alur inti supervisor | Rendah untuk desain, sedang untuk implementasi | Improve | Q-10, Q-11; data derived yang ada |
| DP-04 | Dua dimensi sinkron (`connection_state` + `sync_state`) + pusat sinkronisasi + item perlu tindak lanjut + perlindungan bukti outbox | F-18, F-14 | **P0/P1** | Tinggi: mencegah bukti hilang diam-diam dan state gabungan menyesatkan | Sedang-tinggi | New + Improve | Q-06, Q-13; Q-02 untuk duty start; migrasi A-07 |
| DP-05 | Triage terpisah status/prioritas, satu niat simpan, hapus duplikasi submit | F-05, F-17 | **P1** | Tinggi: respons insiden lebih cepat dan konsisten | Sedang | Redesign | Endpoint atomik opsional; Q-01 |
| DP-06 | Strip ringkasan eksekusi penugasan di Beranda + KPI online/bertugas terpisah | F-03, F-04 | **P1** | Tinggi: deteksi tugas terlewat | Sedang | New + Improve | A-01 additive; Q-07 |
| DP-07 | Redesign Personel & Tugas dengan konteks presence + duty + patroli | F-04 | **P1** | Tinggi: menghilangkan salah arti online | Sedang-tinggi | Redesign | Q-05 |
| DP-08 | Bagian `Tindak lanjut insiden` terpisah + fallback A-13 + catatan penyelesaian | F-12 | **P1/Pending** | Sedang-tinggi: mencegah `Selesai` ganda arti dan panggilan 404 | Rendah-sedang | Redesign | A-13; Q-03 |
| DP-09 | Tab Tugas: status turunan, `incomplete`/`missed`, alasan blokir, satu jalur | F-09, F-14 | **P1/Pending** | Tinggi: konsistensi pengalaman petugas | Sedang | Improve + Redesign | Q-02; payload status turunan A-11 |
| DP-10 | Bagian `Eksekusi penugasan` di Laporan + kolom CSV | F-08 | **P1/P2** | Sedang: akuntabilitas shift | Rendah-sedang | New | A-09 |
| DP-11 | Pembatasan transisi status di UI setelah matriks disetujui | F-16 | **P2/Pending** | Sedang: mencegah lompatan status | Rendah-sedang | Pending decision | Q-01; validasi service |
| DP-12 | GPS best-effort untuk semua laporan + copy feed + subjudul cache | F-10, F-11 | **P2** | Sedang: lokasi lebih lengkap dan tepercaya | Rendah | Improve | Tidak ada perubahan backend |
| DP-13 | Pensiun navigasi legacy `DutyHomeScreen`/`PatrolScreen` | F-09 | **P2** | Sedang: satu jalur, dukungan lebih mudah | Sedang | Redesign | Pastikan semua tautan diarahkan ke TasksTab |
| DP-14 | Label jujur `Peta lokasi & gedung` + caption referensi | F-07 | **P2** | Rendah-sedang: kepercayaan | Sangat rendah | Improve | Tidak ada |
| DP-15 | Pembaruan E2E dashboard + fixture kontrak lintas platform | F-13 + F-01/F-06 | **P1/P2** | Tinggi untuk pencegahan regresi | Sedang | Improve | Test path audit diverifikasi; label final |
| DP-16 | Komponen sistem desain: badge berikon, chip ack, sync indicator, tabel Personel | Lintas temuan | **P1** | Tinggi untuk konsistensi | Sedang | Improve + New | Token dan komponen yang ada |
| DP-17 | Bulk edit penugasan / halaman penugasan khusus | Tidak ada temuan | **P3** | Potensial untuk skala besar | Tinggi | Pending decision | Kebutuhan operasional belum terbukti |
| DP-18 | Overlay peta live / pelacakan petugas | Ditolak audit untuk rilis ini | **P3 / Pending** | Tidak diketahui; butuh telemetry | Sangat tinggi | Pending decision | Persetujuan produk, privasi, backend telemetry |
| DP-19 | Copy sakelar presence `Siaga`/`Tidak siaga` + helper terkait, sambil mempertahankan payload `online`/`offline` | F-04, D-04 | **P1 / Pending** | Sedang: mengurangi salah arti presence vs tugas | Rendah | Improve | Q-12 |
| DP-20 | Kontrak batch penugasan terdiferensiasi/atomik | Tidak ada temuan | **P3 / Pending** | Potensial untuk skala besar; bukan kebutuhan rilis ini | Tinggi | Pending decision | Q-11; A-14 |

### 19.2 Irisan rilis

| Irisan | Fokus desain dan implementasi | Item | Gerbang keluar |
| --- | --- | --- | --- |
| **Rilis 1: keselamatan insiden** | Kontrak status + ack, inbox sadar penerima, fixture kontrak | DP-01, DP-02 (bagian inbox), DP-15 (awal) | Q-09 dan Q-04 diputuskan/diverifikasi; test status/ack lulus |
| **Rilis 2: triage supervisor** | Triage terpisah/atomik, transisi, tindak lanjut dengan fallback A-13, E2E | DP-05, DP-08, DP-11, DP-15 | Q-01 dan Q-03 diputuskan; A-13 opsi A atau fallback B diterapkan; test transisi lulus |
| **Rilis 3: visibilitas eksekusi** | Beranda, Personel & Tugas, Laporan, Peta, E2E | DP-03, DP-06, DP-07, DP-10, DP-14, DP-15 | Q-05, Q-07, Q-11 diputuskan; payload additive diverifikasi |
| **Rilis 4: mobile lapangan** | Dua dimensi sinkron, pusat sinkron, perlindungan bukti outbox, tugas mobile, GPS, copy presence, legacy | DP-04, DP-09, DP-12, DP-13, DP-19 | Q-02, Q-06, Q-12, Q-13 diputuskan; migrasi lokal direncanakan dan test offline lulus |

### 19.3 Jalur kritis keputusan

```mermaid
flowchart LR
    Q01[Q-01 transisi] --> D11[DP-11 pembatasan status]
    Q01 --> D05[DP-05 triage]
    Q02[Q-02 mulai offline] --> D04[DP-04 mulai tugas & sync]
    Q02 --> D09[DP-09 tugas mobile]
    Q03[Q-03 catatan selesai] --> D08[DP-08 tindak lanjut]
    Q04[Q-04 field ack] --> D02[DP-02 inbox urgent]
    Q05[Q-05 konteks admin] --> D07[DP-07 Personel & Tugas]
    Q06[Q-06 alasan outbox] --> D04
    Q07[Q-07 refresh] --> D06[DP-06 Beranda]
    Q09[Q-09 filter Diproses] --> D01[DP-01 feed/filter]
    Q10[Q-10 lock copy] --> D03[DP-03 penugasan]
    Q11[Q-11 batch multi-petugas] --> D03
    Q11 --> D20[DP-20 batch terdiferensiasi]
    Q12[Q-12 copy Siaga] --> D19[DP-19 presence copy]
    Q13[Q-13 retensi bukti] --> D04
    A13[A-13 tindak lanjut] --> D08
```

---

## 20. Implementation Mapping

### 20.1 Batas pemetaan

Bagian ini memetakan desain ke modul yang ada dan area implementasi baru. Semua path yang ditandai `[source]` sudah diverifikasi keberadaannya di worktree saat dokumen ini dibuat; isi setiap file tidak diklaim telah dibaca seluruhnya kecuali disebut di audit atau blueprint. Path baru ditandai **usulan** dan belum boleh dianggap ada. Pemetaan ini tidak mengubah kode, dependensi, skema, atau konfigurasi.

### 20.2 Fondasi yang dapat digunakan kembali

| Area | Modul / file terverifikasi | Klasifikasi | Fungsi dalam desain |
| --- | --- | --- | --- |
| Shell dashboard | `apps/dashboard/src/layouts/AppShell.vue`, `apps/dashboard/src/lib/navigation.ts` | Existing + Improve | Sidebar, grup navigasi, label `Beranda`, `Personel & Tugas`, `Peta lokasi & gedung` |
| Topbar halaman | `apps/dashboard/src/components/layout/PageTopbar.vue` | Existing | Judul, subjudul, waktu pembaruan, aksi halaman |
| Modal dan form | `apps/dashboard/src/components/ui/ModalDialog.vue`, `apps/dashboard/src/components/ui/DateTimeField.vue` | Existing + Improve | Modal jadwal, penugasan, triage, prioritas, force-complete; perlu perilaku lembar penuh di layar sempit |
| Komponen state | `apps/dashboard/src/components/state/LoadingState.vue`, `EmptyState.vue`, `ErrorState.vue`, `ConfirmDialog.vue`, `ValidationSummary.vue`, `PermissionDenied.vue`, `ReadOnlyNotice.vue` | Existing | State wajib di semua layar |
| Media dan peta | `apps/dashboard/src/components/media/AuthorizedImage.vue`, `apps/dashboard/src/components/map/FloorPlan2D.vue`, `apps/dashboard/src/features/map/*` | Existing | Bukti insiden dan peta referensi statis |
| Tema dan token dashboard | `apps/dashboard/src/styles.css` | Existing + Improve | Token glass gelap/terang, `--sem-*`, spacing, radius, reduced motion |
| Status dashboard | `apps/dashboard/src/lib/status.ts`, `apps/dashboard/src/lib/assignmentStatus.ts` | Improve | Pemetaan label insiden dan status turunan penugasan; perlu ikon dan penyelarasan label |
| API dashboard | `apps/dashboard/src/api/admin.ts`, `apps/dashboard/src/api/overview.ts`, `apps/dashboard/src/api/incidents.ts`, `apps/dashboard/src/api/patrol.ts`, `apps/dashboard/src/api/reports.ts` | Improve | Kontrak data layar; perlu koreksi dan field additive (Bagian 16) |
| Tema dan komponen mobile | `apps/mobile/lib/core/theme/app_tokens.dart`, `app_theme.dart`, `apps/mobile/lib/core/widgets/glass_card.dart`, `status_chip.dart`, `app_state_views.dart`, `page_header.dart` | Existing | Warna glass, spacing, radius, chip status berikon, state kosong/error/loading |
| Shell mobile | `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`, `widgets/identity_header.dart`, `main_drawer.dart`, `sync_banner.dart`, `sync_status_action.dart`, `shell_top_tabs.dart` | Improve | Header presence, drawer, indikator sinkron, akses pusat sinkronisasi |
| Tugas mobile | `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart`, `widgets/slide_action_dock.dart`, `round_progress_panel.dart`; `domain/schedule_status.dart`, `route_round_progress.dart`, `task_history.dart` | Existing + Improve | Satu jalur tugas, kartu jadwal, aksi primer, progres putaran |
| Patroli mobile | `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart`, `data/datasources/*`, `domain/usecases/*`, `presentation/screens/patrol_screen.dart`, `presentation/widgets/checkpoint_camera_screen.dart`, `gps_photo_widget.dart` | Existing + Improve | Scanner, checklist, bukti, event lokal, outbox |
| Insiden mobile | `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart`, `incident_report_screen.dart`, `urgent_inbox_screen.dart`; `presentation/widgets/incident_detail_sheet.dart`, `incident_status_pill.dart`, `incident_photo_section.dart`; `data/repositories/incident_repository_impl.dart`, `data/datasources/*`, `domain/usecases/*`, `domain/entities/incident.dart`, `data/models/incident_detail.dart` | Improve + Redesign terbatas | Feed, laporan, detail, inbox urgent, status dan ack |
| Lokal mobile | `apps/mobile/lib/core/database/app_database.dart` (skema v7), `core/database/dao/incidents_dao.dart`, `outbox_dao.dart`, `outbox_uploads_dao.dart`, `sync_state_dao.dart`, `schedules_dao.dart`, `patrol_sessions_dao.dart`, `patrol_events_dao.dart` | Improve | Cache, outbox, status lokal, migrasi ack dan alasan penolakan |
| Sinkron mobile | `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart`, `sync_state.dart`, `sync_event.dart`; `features/sync/data/repositories/sync_repository_impl.dart`, `sync_pull_coordinator.dart`, `media_upload_coordinator.dart`; `core/sync/connectivity_sync_binder.dart`, `core/background/sync_worker.dart` | Existing + Improve | `connection_state` dan `sync_state` dipisah; push/pull, retry, media lebih dulu |
| Presence mobile | `apps/mobile/lib/features/presence/data/presence_repository.dart`, `features/shell/presentation/widgets/main_drawer.dart` | Existing + Improve | Sakelar presence (target `Siaga`/`Tidak siaga`, Q-12) dan freshness presence; payload tetap `online`/`offline` |
| Error ramah | `apps/mobile/lib/core/network/friendly_error.dart` | Existing + Improve | Pemetaan error jaringan dan server ke copy Indonesia |
| Lokasi mobile | `apps/mobile/lib/core/location/geotag_snapshot.dart`, `reverse_geocoder.dart`, `static_map_tile.dart`, `core/camera/geotag_stamp.dart` | Existing + Improve | GPS best-effort untuk laporan teks dan foto |
| Layanan server | `apps/server/app/Services/Mobile/IncidentService.php`, `DutySessionService.php`, `PatrolSessionService.php`, `EventIngestionService.php`, `SyncPushService.php`; `app/Services/Admin/AssignmentProgressService.php`, `OperationsReportService.php` | Existing | Sumber kebenaran status, lock, sesi, laporan |
| Controller server | `apps/server/app/Http/Controllers/Api/V1/Admin/*`, `Api/V1/Mobile/*`, `apps/server/routes/api.php` | Existing + Improve | Kontrak endpoint; lihat gap A-13 (tindak lanjut insiden) dan A-14 (batch penugasan) |
| Test yang ada | `apps/dashboard/tests/unit/*`, `apps/dashboard/tests/e2e/functional-redesign.mjs`, `apps/mobile/test/**/*`, `apps/server/tests/Feature/Admin/*`, `apps/server/tests/Feature/Mobile/*` | Improve | Titik awal regresi; perlu pembaruan dan tambahan kasus |

### 20.3 Modul yang perlu penyempurnaan

| Pekerjaan desain | File / modul yang terlibat | Penyempurnaan yang diminta | Klasifikasi | Verifikasi sebelum rilis |
| --- | --- | --- | --- | --- |
| Navigasi dan judul dashboard | `apps/dashboard/src/lib/navigation.ts`, `AppShell.vue`, `pages/OverviewPage.vue`, `pages/MapPage.vue` | Ganti label sesuai Bagian 5 dan 6; pertahankan path; tambahkan caption peta statis | Improve | Test unit `app-shell.spec.ts`, pencarian label lama, screenshot |
| Beranda | `apps/dashboard/src/pages/OverviewPage.vue`, `api/overview.ts`, `tests/unit/overview.spec.ts`; server `Admin/OverviewController.php`, `Admin/AssignmentProgressService.php` | Tambahkan ringkasan eksekusi penugasan dan pemisahan KPI presence/duty; state fallback bila payload belum ada | New + Improve | `OverviewTest.php`; test UI untuk data ada, sebagian, dan gagal |
| Jadwal dan penugasan | `pages/admin/ScheduleAdmin.vue`, `api/admin.ts`, `lib/assignmentStatus.ts`, `lib/scheduleRoutes.ts`, `components/ui/ModalDialog.vue`, `tests/unit/schedule-admin.spec.ts`, `assignment-status.spec.ts`; server `Admin/ScheduleController.php`, `Admin/AssignmentController.php`, `tests/Feature/Admin/AssignmentFlowTest.php`, `SchedulingTest.php` | Modal adaptif, filter status turunan, chip kunci, copy lock/cancel, pemetaan error, label `Terlewat`, `Sedang patroli`, `Tidak lengkap`; tegas bahwa multi-petugas membuat penugasan individual dengan rute sama, hasil per petugas, rekonsiliasi sebelum retry, dan retry hanya petugas gagal; pastikan tidak ada kontrol status manual | Improve | Test unit validasi, modal, filter; test server lock/overlap/cancel/`GUARD_ALREADY_ASSIGNED`; test batch sebagian gagal; test respons hilang lalu rekonsiliasi; E2E alur jadwal |
| Personel & Tugas | `pages/admin/DutyMonitorPage.vue`, `api/admin.ts`, `tests/unit/duty-and-modal.spec.ts`; server `Admin/PresenceController.php`, `Admin/DutySessionController.php`, `Admin/PatrolSessionController.php`, `tests/Feature/Admin/DutyPatrolIncidentListTest.php` | Presence dan konteks tugas terpisah; presence tidak segar; filter/pencarian; state konteks belum tersedia | Redesign | Test komponen untuk kasus online tanpa tugas, tugas tanpa presence segar, patroli aktif; test API Q-05 |
| Daftar dan detail insiden dashboard | `pages/IncidentListPage.vue`, `pages/IncidentDetailPage.vue`, `api/incidents.ts`, `lib/status.ts`, `tests/unit/incident-detail.spec.ts`; server `Admin/IncidentAdminController.php`, `Services/Mobile/IncidentService.php`, `tests/Feature/Admin/IncidentDetailTest.php` | Filter prioritas/ack bila tersedia; modal status dan prioritas terpisah; baca tindak lanjut dari relasi `assignments` pada detail; hapus duplikasi submit; terapkan fallback A-13 B sampai route update tersedia | Redesign + Improve | Test unit modal, error, busy reset; test server transisi, alasan prioritas, ack; test tidak ada panggilan route 404; E2E triage |
| Detail dan daftar patroli | `pages/admin/PatrolMonitorPage.vue`, `PatrolDetailPage.vue`, `api/patrol.ts`, `tests/unit/patrol-detail.spec.ts`; server `Admin/PatrolSessionController.php`, `tests/Feature/Admin/PatrolSessionDetailTest.php` | Konteks penugasan read-only, label status, modal force-complete beralasan | Improve | Test unit modal dan state sesi selesai; test server alasan wajib; test mobile menerima status dihentikan |
| Laporan | `pages/admin/ReportsPage.vue`, `api/reports.ts`, `tests/unit/reports.spec.ts`; server `Admin/OperationsReportController.php`, `Services/Admin/OperationsReportService.php`, `tests/Feature/Admin/ReportsTest.php` | Bagian `Eksekusi penugasan`, kolom CSV baru, sinkronisasi filter dan angka | New + Improve | Test server JSON/CSV; test UI tabel/kosong; bandingkan angka dengan Beranda/Jadwal pada fixture sama |
| Insiden mobile: status dan ack | `incident_feed_screen.dart`, `incident_detail_sheet.dart`, `incident_status_pill.dart`, `urgent_inbox_screen.dart`, `incident_repository_impl.dart`, `incident_local_datasource.dart`, `incident_remote_datasource.dart`, `domain/entities/incident.dart`, DAO `incidents_dao.dart` | Enam status kanonik, field ack terpisah, filter setelah Q-09, aksi hanya penerima, state terminal, migrasi lokal | Improve | Test skema/migrasi, repository, widget feed/detail/urgent; test filter `verified`; test non-penerima |
| Laporan insiden mobile | `incident_report_screen.dart`, `incident_photo_section.dart`, `domain/usecases/create_incident_usecase.dart`, `core/location/*` | GPS best-effort untuk teks saja, copy lokal, validasi prioritas, foto tetap di laporan utama | Improve | Widget test validasi, izin lokasi gagal, simpan tanpa foto, badge menunggu sinkron |
| Tugas dan patroli mobile | `tasks_tab.dart`, `slide_action_dock.dart`, `round_progress_panel.dart`, `schedule_status.dart`, `route_round_progress.dart`, `main_shell.dart`, `main_drawer.dart`; legacy `duty_home_screen.dart`, `schedule_list_screen.dart`, `patrol_screen.dart` | Label dan alasan blokir, status turunan, satu jalur, copy siaga setelah Q-12, lepas akses pengguna ke legacy; jangan hapus legacy sebelum semua referensi aman | Improve + Redesign | Widget test `tasks_tab_test.dart`, `schedule_status_test.dart`; penelusuran navigasi; E2E mobile/APK smoke |
| Sinkron mobile | `sync_banner.dart`, `sync_status_action.dart`, `core/sync/connectivity_sync_binder.dart`, `features/sync/**`, `outbox_dao.dart`, `sync_state_dao.dart` | Dua dimensi baku (`connection_state` + `sync_state`), pusat sinkronisasi, alasan item ditolak dari `last_error`, aksi aman berbeda (`Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, `Hapus permanen` setelah migrasi); jangan retry loop 4xx; jangan hapus bukti diam-diam | New + Improve | Test state mapping dua dimensi, outbox terminal, retry policy, widget banner, konfirmasi arsip/hapus |
| Test dan E2E | `apps/dashboard/tests/e2e/functional-redesign.mjs`, `apps/dashboard/tests/unit/*`, `apps/mobile/test/**/*`, `apps/server/tests/**/*` | Perbarui label usang; tambah fixture kontrak; asersi alur kritis | Improve | Semua suite lulus; laporan bukti disimpan |

### 20.4 Area implementasi baru yang diusulkan

Path berikut adalah **usulan**, bukan file yang sudah ada. Nama dan lokasi final ditentukan oleh pemilik kode masing-masing.

| Area baru | Usulan lokasi | Isi minimum | Ketergantungan keputusan | Test minimum |
| --- | --- | --- | --- | --- |
| Strip ringkasan eksekusi Beranda | `apps/dashboard/src/components/overview/` | Hitungan tujuh status turunan, tautan drill-down, state belum tersedia | A-01; Q-07 | Unit komponen + test tautan filter |
| Badge konfirmasi insiden | `apps/dashboard/src/components/incidents/` | Chip ikon + teks terpisah dari status; ringkasan penerima | Q-04 | Unit komponen dan skenario data tidak tersedia |
| Tabel Personel & Tugas | `apps/dashboard/src/components/duty/` | Baris presence + status turunan + rute + aksi; tampilan kartu di layar sempit | Q-05 | Unit komponen untuk kasus presence/tugas tidak sinkron |
| Pusat sinkronisasi mobile | `apps/mobile/lib/features/sync/presentation/screens/` atau area yang disepakati | Ringkasan koneksi/data terpisah, daftar menunggu/tindak lanjut/arsip, alasan dari `last_error`, aksi aman berbeda per item | Q-06, Q-13; Q-02 untuk aturan mulai tugas | Widget test dua dimensi, item terminal, alur arsip/hapus, tidak ada penghapusan diam-diam |
| Indikator dan tile sinkron mobile | `apps/mobile/lib/features/sync/presentation/widgets/` | `SyncStateIndicator`, `SyncItemTile`, pemetaan state ke ikon dan teks | Q-06 | Widget test label dan ikon |
| Konstanta status bersama mobile | `apps/mobile/lib/core/constants/` atau perluasan modul yang ada | Enum/konstanta status kanonik dan label Indonesia; satu sumber untuk feed, pill, filter, ack | F-15 | Unit test seluruh pemetaan nilai |
| Fixture kontrak status | `apps/dashboard/tests/fixtures/` dan `apps/mobile/test/fixtures/` | Daftar nilai backend, label Indonesia, ikon, aturan ack; salinan diverifikasi test | Kontrak backend final | Test paritas di kedua klien |
| Endpoint additive admin | `apps/server/app/Http/Controllers/Api/V1/Admin/` dan route terkait | Hanya bila disetujui: ringkasan overview, konteks petugas, filter/ack list, update tindak lanjut, kontrak batch penugasan | Q-04, Q-05, Q-11, A-13, A-14 | Feature test kontrak, otorisasi, kompatibilitas respons lama |
| Endpoint triage atomik | Controller dan service insiden | Satu transaksi opsional status/prioritas dengan validasi | Q-01; persetujuan backend | Feature test transaksi, validasi, audit |
| Migrasi SQLite lokal | `apps/mobile/lib/core/database/app_database.dart` dan test terkait | Pemisahan status insiden dan ack, alasan terstruktur outbox, status arsip + metadata retensi bila disetujui; mempertahankan seluruh baris bukti; migrasi dari v7 | Q-06, Q-13; rencana rollback | Test migrasi data lama, upgrade dan fresh install, tidak ada baris bukti hilang |
| Dokumen keputusan produk | Folder dokumentasi proyek yang disepakati | Rekaman jawaban Q-01 s.d. Q-13, pemilik, tanggal, dampak | Semua Q | Review dokumen dan tautan dari blueprint |

### 20.5 Kontrak backend yang harus ditutup lebih dulu

1. **A-13 tindak lanjut insiden:** dashboard memanggil daftar dan update status tindak lanjut, tetapi route server yang diperiksa tidak menyediakannya; `GET /incidents/{incident}` sudah memuat relasi `assignments` dan `POST /admin/incidents/{incident}/assignments` sudah ada. Sebelum UI tindak lanjut diubah, pilih opsi A (tambah route update tervalidasi, terotorisasi, tercatat audit) atau terapkan fallback B (baca daftar dari detail, tambah petugas via `POST`, sembunyikan `Tandai selesai`/`Batalkan`, tampilkan `Pembaruan status tindak lanjut belum tersedia`). Jangan menulis test UI yang menganggap endpoint update sudah ada atau membiarkan tombol memanggil 404.
2. **Status dan ack:** kontrak `GET /incidents`, `GET /incidents/urgent`, `GET /incidents/{incident}`, dan `POST /incidents/{incident}/acknowledge` sudah ada; payload harus tetap memisahkan status insiden dari state penerima. Jangan mengubah arti `status` untuk ack.
3. **Ringkasan penugasan:** `AssignmentProgressService` sudah memiliki perhitungan; bentuk payload overview/report perlu diverifikasi sebelum UI mengikat field. Tambahkan field secara additive dan pertahankan fallback UI.
4. **Overlap dan lock:** kode error server harus dipetakan ke copy Indonesia di `api/errors.ts` dashboard dan `friendly_error.dart` mobile. Jangan mengandalkan hanya validasi klien.
5. **Force-complete dan sync:** test server harus memastikan alasan tersimpan dan perubahan diteruskan ke mobile; test mobile harus memastikan sesi lokal ditutup setelah pull.
6. **A-14 batch penugasan multi-petugas:** dashboard memanggil `POST /admin/assignments` per petugas dengan payload `routes` yang sama; server menerima satu `guard_user_id` per permintaan. Rilis saat ini mempertahankan semantik individual fan-out, hasil per petugas (`dibuat`/`sudah ada`/`gagal`), rekonsiliasi daftar sebelum retry, dan retry hanya petugas gagal; kontrak batch terdiferensiasi/atomik atau idempotency key hanya dibuat bila Q-11 disetujui.
7. **Perlindungan bukti outbox:** tabel outbox saat ini belum memiliki `error_code`, status arsip, atau metadata retensi. Sebelum migrasi A-07 disetujui, jangan menampilkan aksi arsip/hapus permanen sebagai fitur aktif; jangan menghapus baris bukti saat logout, clear cache, atau migrasi.

### 20.6 Urutan implementasi yang disarankan

| Gelombang | Keputusan desain yang dibekukan | Area kode utama | Gerbang keluar |
| --- | --- | --- | --- |
| 0. Kontrak dan keputusan | Q-09, Q-04, Q-01, Q-03, Q-02, Q-06, Q-11, Q-12, Q-13, A-13, A-01 | Dokumen keputusan, fixture kontrak, test server | Tidak ada UI yang mengikat field, route, label, atau skema yang belum disepakati; fallback A-13 B boleh dipakai |
| 1. Keselamatan insiden mobile | Enam status kanonik, ack terpisah, penerima-only, feed/filter | Repositori, database, DAO, widget insiden | Test migrasi v7 dan seluruh skenario ack lulus |
| 2. Triage supervisor | Modal terpisah, validasi transisi, tindak lanjut, force-complete | Dashboard insiden, patroli, API error, test | Test unit dan E2E triage; kontrak backend disetujui |
| 3. Visibilitas operasional | Beranda, Personel & Tugas, Laporan, Peta, modal penugasan dengan semantik batch individual | Dashboard overview, duty, reports, schedules | Angka lintas layar sama; Q-05, Q-07, Q-11 terjawab |
| 4. Lapangan dan offline | Tugas mobile, dua dimensi sinkron, pusat sinkron, perlindungan bukti outbox, GPS, copy Siaga, legacy | Tasks, shell, sync, patrol, form laporan | Uji offline/reconnect, APK smoke, legacy tidak dapat diakses; Q-12 dan Q-13 diputuskan |

---

## 21. Acceptance Criteria

### 21.1 Cara memakai kriteria

Kriteria di bawah adalah syarat penerimaan untuk implementasi mendatang, bukan klaim bahwa pengujian sudah dijalankan. Setiap kriteria harus dibuktikan dengan test otomatis, pemeriksaan manual, atau keduanya. Kriteria yang bergantung pada Q-01 s.d. Q-13 hanya boleh dianggap lulus setelah keputusan produk tercatat atau default aman benar-benar diterapkan.

| Jenis bukti | Bukti minimum |
| --- | --- |
| Test otomatis | Output test unit, widget, feature, atau migrasi yang lulus dan tercatat |
| Test end-to-end | Skenario yang dijalankan pada build terkini dengan langkah dan hasil yang dapat direproduksi |
| Pemeriksaan visual | Screenshot tema gelap dan terang pada viewport yang ditentukan |
| Pemeriksaan aksesibilitas | Uji keyboard, fokus, label, kontras, dan reduced motion dengan catatan temuan |
| Pemeriksaan kontrak | Contoh payload nyata atau fixture yang cocok dengan tipe dan label UI |

### 21.2 Status, peran, dan aturan bisnis

| ID | Kriteria penerimaan | Verifikasi | Rujukan |
| --- | --- | --- | --- |
| AC-01 | Status insiden yang ditampilkan hanya salah satu dari `submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected`; `acknowledged` tidak pernah muncul sebagai status insiden di UI, model, cache, atau fixture. | Test unit/feature dashboard dan mobile; pencarian seluruh string status; test fixture kontrak | F-01, F-06, F-15; Bagian 10, 12 |
| AC-02 | Acknowledgement hanya mengubah state konfirmasi penerima, tidak pernah mengubah `status` insiden, baik di respons server, state lokal, maupun tampilan setelah pull. | Test server ack; test repository lokal; test widget detail/urgent; skenario ack lalu pull | F-06; Bagian 10.7 |
| AC-03 | Hanya penerima yang belum mengonfirmasi yang melihat dan dapat menekan `Konfirmasi`; non-penerima melihat `Bukan penerima · hanya dapat melihat` tanpa aksi; semua petugas tetap dapat membaca insiden yang diizinkan. | Test widget per peran; test server `NOT_A_RECIPIENT`; test terminal state tidak retry loop | F-02; Bagian 10 |
| AC-04 | Presence, duty, dan patroli ditampilkan sebagai tiga informasi terpisah di dashboard dan mobile. Tidak ada badge atau kalimat yang menyamakan `Online` dengan `Sedang bertugas` atau `Sedang patroli`. Sakelar presence memakai copy `Siaga`/`Tidak siaga` hanya setelah Q-12 disetujui, sementara payload dan semantik backend tetap `online`/`offline`. | Test label/semantik; inspeksi screenshot kasus online tanpa tugas, tugas tanpa presence segar, patroli aktif | F-04; Q-12; Bagian 6.4, 7.2, 12 |
| AC-05 | Status eksekusi penugasan hanya berasal dari nilai turunan server; tidak ada kontrol UI untuk mengubahnya manual. Label target konsisten: `Belum mulai`, `Sedang bertugas`, `Sedang patroli`, `Selesai`, `Terlewat`, `Tidak lengkap`, `Dibatalkan`. | Pencarian kontrol/form status; test `assignment-status.spec.ts`; test server `AssignmentProgressService`; test label mobile | F-03, F-15; Bagian 8, 12 |
| AC-06 | Patroli tetap individual; UI tidak menawarkan penugasan tim gabungan, pemindahan sesi, atau pemilihan beberapa petugas untuk satu sesi patroli. Memilih beberapa petugas dalam modal penugasan hanya membuat penugasan individual terpisah. Hanya ada satu duty aktif per petugas dan satu patroli berjalan per duty. | Test server aturan sesi; test UI tidak ada kontrol tim; test tombol `Mulai patroli` rute lain nonaktif saat patroli aktif | Aturan bisnis; Bagian 1.2, 8.2, 9 |
| AC-07 | `Check-out` tidak tampil atau nonaktif saat patroli berjalan, dengan alasan yang terlihat; setelah target tidak terpenuhi, UI menjelaskan konsekuensi `Tidak lengkap` sebelum check-out. | Widget test `tasks_tab`; test alur patroli aktif; test dialog konsekuensi | Bagian 9.5 |
| AC-08 | Semua aksi yang secara aturan membutuhkan koneksi (minimal `Mulai tugas` sebelum Q-02 diputuskan) tidak menciptakan sesi aktif palsu saat offline dan menampilkan alasan yang spesifik. | Widget test offline; inspeksi state lokal setelah percobaan; test tidak ada outbox duty-start yang menandai aktif lokal | F-14; Q-02; Bagian 11.4 |

### 21.3 Penugasan dan dashboard

| ID | Kriteria penerimaan | Verifikasi | Rujukan |
| --- | --- | --- | --- |
| AC-09 | Workspace `Jadwal` menampilkan penugasan inline di kartu jadwal; tambah/edit memakai modal adaptif yang menjadi lembar penuh pada lebar <= 768 px; modal memiliki focus trap, `Esc`, dan mengembalikan fokus. | Test komponen modal pada viewport desktop dan sempit; uji keyboard manual; screenshot | D-02; Bagian 8.2 |
| AC-10 | Modal penugasan mendukung banyak rute dan target 1 s.d. 50; memilih beberapa petugas membuat penugasan individual terpisah dengan rute/target sama, memanggil `POST /admin/assignments` per petugas, dan melaporkan hasil per petugas (`dibuat`, `sudah ada`, atau `gagal`) tanpa mengklaim rollback penuh; bila respons hilang, daftar penugasan jadwal direkonsiliasi sebelum retry dan hanya petugas gagal yang diulang; validasi field, overlap (`GUARD_SCHEDULE_OVERLAP`), duplikat (`GUARD_ALREADY_ASSIGNED`), rute kosong, dan petugas tidak aktif tampil dalam Bahasa Indonesia; submit hanya sekali dan tombol kembali normal setelah selesai. | Test unit validasi; test server overlap/duplikat; test busy state; test batch sebagian gagal; test respons hilang lalu rekonsiliasi; test retry hanya petugas gagal; test tidak ada janji rute berbeda per petugas dalam satu batch | F-17; Q-11; Bagian 8.2, 8.4 |
| AC-11 | Setelah sesi tugas dimulai, rute dan target tampil terkunci dengan ikon dan teks; error `ASSIGNMENT_ROUTES_LOCKED` dari server juga dipetakan ke pesan yang sama. | Test state klien terkunci; test server menolak update; test UI menerima error 409/422 | Q-10; Bagian 8.4 |
| AC-12 | `Terbitkan` nonaktif bila syarat belum terpenuhi dan menampilkan syaratnya; `Batalkan` meminta konfirmasi dan memetakan `ASSIGNMENT_HAS_ACTIVE_WORK` serta `PATROL_SESSION_IN_PROGRESS` ke copy yang jelas. | Test unit tombol dan dialog; test server publish/cancel/purge; test error mapping | Bagian 8.5 |
| AC-13 | Beranda menampilkan ringkasan tujuh status turunan dengan KPI online dan bertugas terpisah; setiap angka membuka `Jadwal` dengan filter tanggal/status yang sesuai; bila data ringkasan belum tersedia, tampil state jujur, bukan nol palsu. | Test komponen dan tautan filter; test payload ada, sebagian, dan gagal; bandingkan angka dengan Jadwal dan Laporan | F-03, F-04; Bagian 6.2 |
| AC-14 | `Personel & Tugas` menampilkan presence beserta waktu, status tugas turunan, rute/putaran, dan tautan aksi; petugas online tanpa tugas tetap berbeda dari petugas bertugas dengan presence tidak segar; bila Q-05 belum tersedia, tampil `Konteks tugas belum tersedia`. | Test komponen untuk tiga kasus pembeda; test API; screenshot desktop dan kartu sempit | F-04; Bagian 6.4 |
| AC-15 | Daftar insiden memakai enam status kanonik; filter prioritas dan konfirmasi hanya tampil bila data pendukung tersedia; polling 15 detik tidak mereset filter, pencarian, atau posisi gulir. | Test komponen filter/polling; test API; uji manual dengan pembaruan data | F-01; Q-04; Bagian 6.5 |
| AC-16 | Triage status dan prioritas terpisah; mengubah status saja tidak meminta alasan prioritas; mengubah prioritas selalu meminta alasan; kegagalan salah satu panggilan tidak menampilkan sukses palsu; setelah Q-01, hanya transisi valid yang ditawarkan. | Test modal dan pemetaan error; test server alasan prioritas; test transisi; test tidak ada dua submit | F-05, F-16, F-17; Q-01; Bagian 10.3 |
| AC-17 | Bagian tindak lanjut insiden berjudul `Tindak lanjut insiden`, memakai state yang berbeda dari eksekusi jadwal, membaca daftar dari relasi `assignments` pada `GET /incidents/{incident}`, dan tidak pernah memanggil route yang belum ada. Bila A-13 opsi A belum tersedia, fallback B menampilkan daftar read-only, mempertahankan `Tindak lanjut` untuk menambah petugas, menyembunyikan `Tandai selesai`/`Batalkan`, dan menampilkan `Pembaruan status tindak lanjut belum tersedia`; aturan catatan penyelesaian hanya diterapkan setelah Q-03 dan route update disetujui. | Test label dan state; test tidak ada panggilan ke route 404; test fallback B; test catatan bila Q-03 disetujui | F-12; Q-03; A-13 |
| AC-18 | Force-complete patroli hanya tersedia untuk supervisor pada sesi berjalan, wajib alasan, memakai dialog destruktif, dan setelah sukses menampilkan alasan serta waktu; sesi selesai tidak menampilkan aksi. | Test server dan UI; test alasan kosong ditolak; test state sesi selesai; test mobile menerima status dihentikan | Bagian 6.6 |
| AC-19 | Laporan menampilkan bagian `Eksekusi penugasan` dengan target vs putaran selesai, status turunan, dan catatan override; CSV memuat kolom baru tanpa menghapus kolom lama; filter kosong menampilkan pesan. | Test server JSON/CSV; test UI tabel dan state kosong; bandingkan angka dengan Beranda/Jadwal | F-08; Bagian 6.7 |
| AC-20 | `Peta lokasi & gedung` menampilkan keterangan referensi statis; tidak ada pin petugas, jejak rute langsung, atau overlay insiden langsung; label `Peta` polos tidak lagi muncul di navigasi atau akses cepat. | Pencarian label; inspeksi halaman; test unit navigasi | F-07; Bagian 6.8 |

### 21.4 Mobile, insiden, dan sinkronisasi

| ID | Kriteria penerimaan | Verifikasi | Rujukan |
| --- | --- | --- | --- |
| AC-21 | Hanya ada satu jalur pengguna untuk tugas dan patroli melalui tab `Tugas`; drawer `Jadwal & Tugas` membuka tab tersebut; tidak ada tautan pengguna ke `DutyHomeScreen` atau `PatrolScreen` legacy. | Penelusuran navigasi dan test widget; uji perangkat; pencarian route push | F-09; Bagian 5.4, 7.4 |
| AC-22 | Kartu tugas menampilkan status turunan dan alasan blokir yang spesifik; tombol yang tidak dapat berhasil dinonaktifkan atau disembunyikan; rute yang telah memenuhi target menampilkan `Selesai` tanpa `Ulangi`; rute terkunci menampilkan ikon dan teks kunci. | Widget test `tasks_tab` dan `schedule_status`; uji manual tiap state | F-14; Bagian 7.3, 9 |
| AC-23 | `Mulai patroli` menampilkan konfirmasi dan hanya dapat dilakukan untuk rute yang belum memenuhi target; selama patroli berjalan, rute lain tidak dapat dimulai; `Selesaikan Putaran` mengikuti jumlah checkpoint wajib dan memperbarui progres putaran. | Widget test; test service; uji alur patroli lengkap pada perangkat/emulator | Bagian 9.3 |
| AC-24 | Checkpoint wajib memblokir `Lanjutkan` sampai selesai; QR tidak valid, geofence, izin kamera, dan bukti tidak tersedia memiliki pesan spesifik; event disimpan lokal dengan state menunggu sinkron, bukan `Tersinkron`; media diunggah sebelum event dependen. | Widget/service test; test outbox dan upload; skenario offline lalu reconnect | Bagian 9.4, 11.5 |
| AC-25 | Form laporan mempertahankan foto hanya di laporan utama, mencoba GPS best-effort untuk laporan teks saja, tidak memblokir simpan saat GPS atau izin gagal, dan setelah simpan menampilkan pesan lokal serta badge `Menunggu sinkronisasi`. | Widget test dengan izin GPS gagal, tanpa foto, dan prioritas belum tersinkron; test repository | F-10; Bagian 10.5 |
| AC-26 | Feed insiden memakai subjudul `Laporan insiden yang dapat Anda lihat`, menampilkan penanda cache saat offline, tidak pernah memakai `acknowledged` sebagai status, dan filter `Diproses` mengikuti keputusan Q-09 atau memakai chip terpisah sebelum disetujui. | Widget test feed; test filter dengan `verified` dan `in_progress`; pencarian string | F-01, F-11; Q-09 |
| AC-27 | Inbox Darurat menampilkan tiga keadaan pengguna yang berbeda (penerima pending, sudah konfirmasi, bukan penerima) dan hanya penerima pending yang melihat aksi; `SOS` tidak menjanjikan pengiriman offline dan memakai aturan penerima backend: urgent dari sesi duty aktif, SOS dari presence online segar dengan pelapor dikecualikan. | Widget test tiga keadaan; test ack; test penerima urgent tanpa presence; test penerima SOS tanpa duty; test SOS offline; uji perangkat bila memungkinkan | F-02; Bagian 10.1, 10.7, 10.8 |
| AC-28 | `connection_state` (`Tersambung`, `Tidak ada koneksi`) dan `sync_state` (`Tersinkron`, `Menunggu sinkronisasi`, `Sedang sinkron`, `Mencoba kembali`, `Perlu tindak lanjut`) tampil sebagai dua dimensi terpisah dengan label, ikon, dan prioritas sesuai matriks Bagian 11.2.3; ketujuh label baku tidak diperlakukan sebagai tujuh state saling eksklusif; `Tersinkron` tidak pernah tampil saat masih ada item pending atau ditolak; status data tidak tertutup banner koneksi, dan `Perlu tindak lanjut` selalu terlihat. | Unit test pemetaan dua dimensi dan matriks kombinasi; widget test header/banner; uji skenario koneksi putus saat sinkron, offline dengan item terminal, dan reconnect | Bagian 11.2 |
| AC-29 | Pusat sinkronisasi menampilkan item menunggu, item perlu tindak lanjut, dan arsip bukti beserta alasan dari `last_error` bila tersedia; item terminal tidak menawarkan retry loop; aksi dibedakan menjadi `Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, dan `Hapus permanen`; tidak ada tombol `Buang dari antrean`; `Arsipkan bukti` tidak menghapus item; `Hapus permanen` hanya dari arsip dengan konfirmasi eksplisit; sebelum migrasi A-07/Q-13, aksi arsip/hapus tidak ditampilkan sebagai fitur aktif dan tidak ada penghapusan baris diam-diam. | Widget test pusat sinkron; test outbox terminal; uji tiap aksi dan konfirmasi; test alasan Q-06; test migrasi/feature flag aksi arsip | F-18; Q-06, Q-13; A-07; Bagian 11.3 |
| AC-30 | Saat supervisor melakukan force-complete atau penugasan dikunci/dibatalkan, tarikan server berikutnya memperbarui tampilan mobile, menampilkan alasan, dan mencegah event baru pada sesi yang sudah ditutup; bukti lokal tidak hilang diam-diam. | Test pull dan repository; test layar tugas setelah pull; test konflik | Bagian 11.6 |
| AC-31 | Dashboard tidak menampilkan sinyal penolakan outbox perangkat sampai backend benar-benar menyediakan sinyal yang disetujui (Q-08); tidak ada data biometrik atau isi perangkat mentah yang ditampilkan. | Pencarian UI; review kontrak API; test absensi field | Q-08; Bagian 11.7 |

### 21.5 Sistem desain, aksesibilitas, dan responsif

| ID | Kriteria penerimaan | Verifikasi | Rujukan |
| --- | --- | --- | --- |
| AC-32 | Implementasi memakai token dan komponen yang ada; tidak ada font baru, pustaka ikon baru, atau dependensi UI baru tanpa persetujuan; tidak ada nilai warna hex baru di komponen untuk status. | Review diff; pemeriksaan `package.json` dan `pubspec.yaml`; pencarian hex | Bagian 13 |
| AC-33 | Setiap status memiliki ikon dan teks; tampilan tetap dapat dibedakan dalam skala abu-abu; kontras teks dan ikon memenuhi target WCAG AA pada tema gelap dan terang di atas permukaan glass. | Pemeriksaan kontras terukur; screenshot skala abu-abu; checklist Bagian 17.2 | Bagian 13.2, 17.2 |
| AC-34 | Semua modal dan dialog dashboard dapat dioperasikan keyboard, memerangkap fokus, menutup dengan `Esc` bila aman, dan mengembalikan fokus; error form muncul di dekat field dan ringkasan; ikon tombol memiliki nama aksesibel; reduced motion dihormati. | Uji keyboard manual; test komponen; audit lintas komponen | Bagian 15.5, 17.4 |
| AC-35 | Konten dashboard dapat digunakan pada lebar 320, 360, 768, 960, dan 1280 px tanpa overflow horizontal atau kehilangan aksi penting; modal menjadi lembar penuh di layar sempit; target sentuh mobile minimal 44 dp dan tidak ada tombol penting yang terpotong di 360 dp. | Screenshot dan pengukuran viewport; uji perangkat/emulator; inspeksi | Bagian 17.5, 17.6 |
| AC-36 | Seluruh copy UI berbahasa Indonesia, memakai `·` atau `s.d.` sebagai pemisah, tidak memakai em dash atau en dash, tidak memakai istilah `Live`/`Real-time` untuk polling, dan tidak menyamakan simpan lokal dengan tersinkron. | Pemeriksaan string UI; pencarian pola tanda pisah panjang dan istilah terlarang; review copy | Bagian 13.7 |
| AC-37 | Perubahan state tidak menggeser layout secara mendadak; tombol sibuk menampilkan teks progres dan tidak dapat ditekan ulang; polling tidak menutup modal atau mereset filter; animasi tidak berkedip. | Uji manual dengan jaringan lambat; test komponen; pemeriksaan reduced motion | Bagian 15 |

### 21.6 Kontrak, test, dan rilis

| ID | Kriteria penerimaan | Verifikasi | Rujukan |
| --- | --- | --- | --- |
| AC-38 | Semua field baru UI berasal dari endpoint yang tersedia atau kontrak additive yang disetujui; tidak ada field karangan; bila data belum tersedia, state fallback tampil dan tidak menampilkan angka nol palsu. | Review tipe/API; test payload sebagian; pencocokan dengan `routes/api.php` dan feature test | Bagian 16 |
| AC-39 | Gap A-13 selesai: route daftar/update tindak lanjut tersedia, tervalidasi, terotorisasi, dan tercatat audit (opsi A), atau fallback B diterapkan dengan membaca daftar dari `GET /incidents/{incident}`, mempertahankan `POST` penugasan, menyembunyikan aksi manual, dan menampilkan `Pembaruan status tindak lanjut belum tersedia`; tidak ada panggilan UI ke route yang mengembalikan 404. | Test feature route bila opsi A; test UI fallback B; pemeriksaan jaringan E2E | A-13; Q-03 |
| AC-40 | Test yang relevan lulus di ketiga klien: `apps/server` feature test, `apps/dashboard` unit test dan build, `apps/mobile` analyze dan test; test E2E dashboard diperbarui ke label dan IA terkini. | Jalankan suite sesuai perintah proyek; simpan output; E2E pada build terkini | F-13; Bagian 19 |
| AC-41 | Ada test regresi khusus untuk F-01, F-02, F-05, F-06, F-10, F-14, F-17, dan F-18 atau setara, sehingga bug lama tidak muncul kembali. | Pemetaan test ke temuan; review test; kegagalan yang disengaja dibuktikan | Bagian 2.3, 19 |
| AC-42 | Uji offline/reconnect mobile mencakup: simpan laporan lokal, antre media dan event, penolakan terminal, retryable, lihat alasan, arsipkan bukti, hapus permanen hanya dari arsip dengan konfirmasi, dan pull setelah force-complete; hasilnya menunjukkan status akhir koneksi dan data sesuai dua dimensi Bagian 11 tanpa kehilangan bukti. | Skenario manual dan otomatis; log outbox; screenshot state; test tidak ada penghapusan otomatis | F-18; Q-13; Bagian 11 |
| AC-43 | Tidak ada perubahan yang melanggar aturan bisnis: tidak ada status eksekusi manual, tidak ada pelacakan GPS langsung, tidak ada jalur foto terpisah, tidak ada aksi konfirmasi untuk non-penerima, tidak ada eskalasi ke supervisor kedua. | Review kode dan UI; checklist aturan bisnis Bagian 1.2; test peran | Bagian 1.2 |
| AC-44 | Keputusan Q-01 s.d. Q-13 tercatat dengan status, pemilik, tanggal, dan dampak; default aman diterapkan sampai keputusan tersedia; tidak ada fitur yang dikunci berdasarkan asumsi. | Review dokumen keputusan; pemetaan ke backlog dan test | Bagian 18 |
| AC-45 | Batch penugasan multi-petugas tidak menjanjikan atomisitas, rollback penuh, penugasan tim, atau rute/target berbeda per petugas; UI tidak mengasumsikan idempotency key pada `POST /admin/assignments`; bila Q-11 disetujui untuk kontrak baru (A-14), endpoint additive diuji untuk hasil per item, idempotensi bila disetujui, dan kegagalan sebagian tanpa mengubah arti `POST /admin/assignments`. | Test UI copy/state; test tidak ada header idempotency pada endpoint lama; test server bila kontrak baru disetujui; test regresi endpoint lama | Q-11; A-14; Bagian 8.2, 8.4 |
| AC-46 | Copy `Siaga`/`Tidak siaga` dan helper `Aktifkan Siaga terlebih dahulu` hanya muncul setelah Q-12 disetujui; sebelum itu label lama dipertahankan tanpa menyamakan sakelar presence dengan `Sedang bertugas`; payload backend tetap `online`/`offline` dan test memastikan tidak ada perubahan kontrak. | Pencarian string copy; widget test sakelar/helper; test payload presence | D-04; Q-12; Bagian 7.2, 13.7 |
| AC-47 | Bukti outbox tidak dihapus saat logout, clear cache, migrasi, atau kegagalan kirim; item ditolak tetap dapat dibaca alasannya; arsip mempertahankan baris, `payload_json`, referensi media, berkas bukti lokal, waktu, `attempts`, dan status pengiriman asli; status arsip tidak pernah berarti tersinkron; media yang direferensikan item arsip tidak dihapus; arsip dan hapus permanen hanya tersedia setelah migrasi A-07 disetujui dan mengikuti retensi Q-13. | Test migrasi data lama; test alur logout/cache; test outbox; test arsip tidak mengubah status pengiriman; test media arsip tetap ada; review kode penghapusan | D-11; Q-13; A-07; Bagian 11.3 |
| AC-48 | `Hapus permanen` dari arsip membedakan penghapusan metadata outbox dari penghapusan file fisik: metadata hanya dihapus sesuai retensi Q-13 setelah konfirmasi, sedangkan file media dihapus hanya bila tidak direferensikan item outbox lain, aktif maupun arsip. Dialog menampilkan status pengiriman asli dan waktu arsip; bila referensi media tersisa, file dipertahankan dan UI menjelaskan alasannya. | Test dua item berbagi satu media; hapus salah satu; verifikasi file tetap ada sampai referensi terakhir; test metadata terhapus; test konfirmasi dan tampilan status asli/waktu arsip | D-11; Q-13; A-07; Bagian 11.3 |

### 21.7 Perintah verifikasi yang dirujuk

Perintah berikut adalah titik awal verifikasi proyek, bukan pernyataan bahwa sudah dijalankan atau lulus untuk perubahan mendatang.

- Server: `cd apps/server && php artisan test` atau `composer test`.
- Dashboard: `cd apps/dashboard && npm test` dan `npm run build`.
- Mobile: `cd apps/mobile && flutter analyze` dan `flutter test`.
- E2E dashboard: jalankan skrip di `apps/dashboard/tests/e2e/` setelah diperbarui; jangan menganggap skrip lama sebagai bukti alur baru.

---

## 22. Final Design Recommendations

### 22.1 Rekomendasi penutup

1. **Setujui arah Opsi B, bukan perombakan besar.** Blueprint ini memperbaiki kebenaran status, alur penugasan, triage, dan kejelasan offline dengan memanfaatkan arsitektur, komponen, dan layanan yang sudah ada. Tidak ada alasan operasional untuk mengganti stack atau sistem visual.
2. **Bekukan empat fondasi sebelum coding fitur:** enam status insiden kanonik, pemisahan ack dari status, status eksekusi penugasan yang diturunkan server, dan pemisahan presence dari duty. Semua keputusan lain mengikuti fondasi ini.
3. **Utamakan penugasan sebagai alur supervisor nomor satu.** Pertahankan `Jadwal` sebagai workspace, gunakan penugasan inline di kartu jadwal, dan modal adaptif untuk tambah/edit. Memilih beberapa petugas membuat penugasan individual terpisah dengan rute/target yang sama; hasil per petugas dibedakan, respons hilang direkonsiliasi sebelum retry, retry hanya petugas gagal, dan tidak ada klaim atomisitas atau rute berbeda dalam satu batch sampai Q-11 disetujui. Modal harus melindungi dari kesalahan, sementara tampilan inline menjaga konteks jadwal tetap terlihat. Jangan menambah kontrol status eksekusi manual atau halaman khusus penugasan tanpa kebutuhan bulk edit yang terbukti.
4. **Jadikan `Perlu tindak lanjut` sebagai state data yang tidak boleh hilang dan lindungi bukti outbox.** Simpan lokal bukan sukses server. Pisahkan `connection_state` (2 label) dari `sync_state` (5 label) secara konsisten di header, banner, item, dan pusat sinkronisasi; jangan menggabungkannya menjadi tujuh state saling eksklusif. Item ditolak terminal harus dapat dilihat beserta alasannya dan tidak boleh di-retry tanpa akhir. Bedakan `Lihat alasan`, `Perbaiki data`, `Coba lagi`, `Arsipkan bukti`, dan `Hapus permanen`; jangan menghapus bukti diam-diam.
5. **Selesaikan kontrak backend sebelum UI bergantung padanya.** A-13 adalah penghalang langsung: route daftar dan pembaruan tindak lanjut yang dipanggil dashboard belum ada di peta route server. Pilih route update tervalidasi atau terapkan fallback aman yang membaca relasi `assignments` dan menyembunyikan aksi manual; jangan biarkan tombol memanggil 404. Verifikasi payload ringkasan penugasan, tambahkan field ack secara additive, dan jangan mengklaim fitur dari mock.
6. **Pisahkan status, konfirmasi, presence, dan eksekusi dalam semua bahasa produk.** Gunakan `Online` hanya untuk presence, `Sedang bertugas` untuk duty, `Sedang patroli`/`Berjalan` untuk patroli, `Tidak lengkap`/`Terlewat` untuk hasil turunan, dan `Dikonfirmasi` hanya untuk ack. Penerima urgent berasal dari sesi duty aktif, penerima SOS dari presence segar; jangan menampilkan `Siaga` sebagai syarat siaran urgent. Perbedaan ini harus muncul di label, ikon, test, dan nama field.
7. **Pertahankan sistem visual glass yang sudah ada.** Adopsi kepadatan informasi dan hierarki dari arahan dashboard operasional, tetapi tolak penggantian palet, font, dan pustaka. Status harus selalu memiliki ikon dan teks, bukan warna saja.
8. **Rilis bertahap dengan gerbang yang jelas.** Mulai dari keselamatan insiden mobile, lanjut ke triage supervisor, visibilitas operasional, lalu lapangan dan offline. Setiap gelombang harus memiliki test, bukti screenshot, dan keputusan produk yang tercatat sebelum bergerak ke gelombang berikutnya.

### 22.2 Hal yang tidak disarankan

- **Jangan** mengganti seluruh dashboard menjadi command center baru atau menambah dependensi UI besar untuk mengejar tren visual.
- **Jangan** menampilkan peta live, pin petugas, atau overlay insiden real-time tanpa backend telemetry, persetujuan privasi, dan desain keamanan tersendiri.
- **Jangan** menambah kolom status eksekusi manual pada penugasan, atau membuat supervisor dapat mengubah status turunan dari UI.
- **Jangan** menjanjikan mulai tugas atau SOS dapat dikirim offline sebelum Q-02 dan kebijakan backend disetujui.
- **Jangan** menjanjikan multi-petugas sebagai penugasan tim, transaksi atomik, rollback penuh, atau rute berbeda per petugas tanpa kontrak A-14/Q-11.
- **Jangan** memakai satu tombol `Buang dari antrean` atau menghapus bukti outbox otomatis; jangan menampilkan aksi arsip/hapus permanen sebelum migrasi A-07 dan Q-13 disetujui.
- **Jangan** memakai kata `Selesai` untuk tiga makna berbeda: status insiden, status turunan penugasan, dan penyelesaian tindak lanjut. Setiap permukaan harus menjelaskan konteksnya.
- **Jangan** mengubah copy aplikasi agar cocok dengan E2E lama; perbarui E2E ke perilaku dan IA yang benar.
- **Jangan** menghapus file legacy mobile sebelum semua tautan pengguna dan referensi internal dialihkan atau disepakati rencana pensiunnya.

### 22.3 Keputusan produk yang paling mendesak

| Urutan | Pertanyaan | Mengapa mendesak | Default sementara |
| --- | --- | --- | --- |
| 1 | Q-09 definisi `Diproses` | Menentukan filter insiden utama di mobile dan keselarasan dengan dashboard | Jangan gabungkan `verified` sampai disetujui; tampilkan status eksplisit |
| 2 | Q-04 field penerima/ack di daftar | Menentukan apakah tombol konfirmasi dan filter ack dapat ditampilkan tanpa membuka detail | Ambil detail saat item dibuka; jangan tampilkan aksi sebelum status penerima diketahui |
| 3 | Q-01 matriks transisi status | Menentukan modal triage, validasi server, dan test transisi | Validasi server tetap otoritatif; jangan menawarkan transisi yang jelas terlarang |
| 4 | Q-03 catatan penyelesaian tindak lanjut | Menentukan field dan migrasi backend untuk tindak lanjut | Jangan bangun field catatan sebelum disetujui |
| 5 | Q-02 mulai tugas offline | Menentukan apakah pekerjaan lapangan dapat dimulai tanpa sinyal | Tombol nonaktif dengan alasan memerlukan koneksi |
| 6 | Q-06 persistensi alasan outbox | Menentukan kualitas pusat sinkronisasi dan migrasi SQLite | Tampilkan alasan yang tersedia; jangan sembunyikan item terminal |
| 7 | Q-05 sumber konteks tugas admin | Menentukan bentuk endpoint dan beban Personel & Tugas | Coba komposisi endpoint yang ada; bila tidak memadai, sembunyikan konteks dengan state belum tersedia |
| 8 | Q-07 kadensi refresh Beranda | Menentukan ekspektasi kesegaran dan beban server | 30 detik dengan timestamp, tanpa klaim live |
| 9 | Q-08 visibilitas outbox ditolak ke supervisor | Menentukan apakah supervisor perlu sinyal dari perangkat | Tidak ada sinyal sampai backend menyediakannya |
| 10 | Q-10 cakupan pesan lock rute | Menentukan copy dan test error lock di ScheduleAdmin | Petakan error server dan state klien defensif |
| 11 | Q-11 cakupan batch penugasan multi-petugas | Menentukan apakah rute berbeda per petugas atau atomisitas perlu kontrak baru | Pertahankan batch individual dengan rute sama, hasil per petugas, rekonsiliasi sebelum retry, dan retry hanya petugas gagal |
| 12 | Q-12 copy sakelar presence `Siaga`/`Tidak siaga` | Menentukan copy sakelar dan helper; mengurangi salah arti dengan `Sedang bertugas` | Pertahankan label lama sambil memisahkan presence dari status tugas; backend tetap `online`/`offline` |
| 13 | Q-13 retensi dan hapus permanen bukti outbox | Menentukan masa simpan arsip dan kapan hapus permanen tersedia | Jangan hapus otomatis; sediakan `Lihat alasan`; arsip/hapus permanen menunggu migrasi A-07; file media hanya dihapus bila tidak direferensikan item lain |

### 22.4 Risiko utama dan mitigasinya

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Perubahan status mobile tanpa migrasi lokal | Data lama muncul sebagai status atau ack yang salah | Rencanakan migrasi v7, test upgrade dan fresh install, cadangkan data sebelum rilis |
| Backend dan UI mengikat versi payload berbeda | Fitur baru menampilkan nol palsu atau error | Kontrak additive, fixture bersama, test payload sebagian, fallback UI |
| Pekerjaan UI mendahului keputusan Q | Desain terkunci pada asumsi dan menimbulkan rework | Gate keputusan di Bagian 18; tandai fitur sebagai pending, jangan rilis setengah jadi |
| Aksi manual tindak lanjut tetap memanggil route yang tidak ada | Error 404 dan kehilangan kepercayaan | Terapkan fallback A-13 B atau selesaikan opsi A sebelum mengubah UI tindak lanjut |
| Item outbox ditolak tidak terlihat | Bukti lapangan dianggap terkirim padahal tidak | State `Perlu tindak lanjut` pada dimensi data, alasan tersedia, test skenario terminal, perlindungan bukti lintas logout/migrasi |
| Multi-petugas dianggap tim gabungan atau atomik | Supervisor mengira semua petugas masuk atau semua gagal bersamaan | Copy eksplisit penugasan individual dengan rute sama, laporan kegagalan per petugas, test kegagalan sebagian |
| Copy `Siaga`/`On Duty` disamakan dengan sesi tugas | Salah arti presence dan status tugas | Pisahkan label presence dari `Sedang bertugas`; Q-12 sebelum mengganti copy; test label dan payload |
| Peta atau label disalahartikan sebagai pelacakan | Harapan operasional tidak terpenuhi dan risiko privasi | Label statis, tanpa overlay sampai desain telemetry terpisah disetujui |
| E2E usang memberi rasa aman palsu | Regresi lolos ke produksi | Perbarui E2E ke label dan rute terkini; tambah asersi kritis di setiap gelombang |
| Perubahan warna/status merusak aksesibilitas | Informasi hilang bagi pengguna dengan buta warna atau kontras rendah | Ikon + teks, uji kontras gelap/terang, uji skala abu-abu, review aksesibilitas |

### 22.5 Definisi siap implementasi per gelombang

Sebuah gelombang dianggap siap masuk implementasi bila:

- [ ] Kriteria penerimaan terkait sudah disetujui dan tidak ada pertanyaan produk yang menggantung untuk lingkup gelombang itu.
- [ ] Kontrak API dan tipe data sudah terverifikasi di kode, termasuk field additive dan fallback.
- [ ] Desain state kosong, loading, error, offline, sebagian, dan sukses sudah diperiksa.
- [ ] Rencana test dan bukti yang diperlukan sudah ditulis.
- [ ] Dampak ke data lama, migrasi, atau kompatibilitas sudah dinilai.
- [ ] Tidak ada perubahan di luar lingkup yang diperlukan untuk memenuhi kriteria.

### 22.6 Penutup

Blueprint ini adalah kontrak desain dan keputusan, bukan izin untuk langsung mengubah kode. Langkah berikutnya adalah meminta pemilik produk menjawab pertanyaan pada Bagian 18, memverifikasi kontrak backend yang masih terbuka, lalu memulai Gelombang 1 dengan test regresi untuk status dan acknowledgement. Setelah setiap gelombang selesai, perbarui dokumen ini bila keputusan produk berubah, dan jangan menganggap kriteria lulus tanpa bukti yang dapat diperiksa.

