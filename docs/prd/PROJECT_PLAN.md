# Rencana Proyek & Arsitektur Sistem: Security Patrol Management System

**Versi Dokumen:** 1.0  
**Target Platform:** Android-First (Mobile Petugas) & Web Dashboard (Supervisor Pusat)  
**Paradigma Utama:** Offline-First, Modular Monolith (Monorepo), Local-Only Biometric Verification  
**Dokumen Terkait:** [Indeks Fitur per Platform](../features/README.md) | [01 — Fondasi Database](../database/01_DATABASE_FOUNDATION_PLAN.md) | [02 — Event Model](../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md) | [03 — Sync Protocol](../api/03_SYNC_PROTOCOL_SPECIFICATION.md) | [ERD.md](../database/ERD.md) | [DATABASE_AND_PROJECT_STRUCTURE.md](../database/DATABASE_AND_PROJECT_STRUCTURE.md)

---

## 1. Ringkasan Eksekutif & Ruang Lingkup

**Security Patrol Management System** adalah platform manajemen patroli keamanan yang dirancang untuk mencatat, memverifikasi, memonitor, dan mendokumentasikan seluruh aktivitas satpam dalam satu kompleks kantor secara andal—baik saat terhubung ke internet maupun dalam kondisi *offline*.

### 1.1 Tujuan Bisnis
1. **Patrol Integrity:** Memastikan setiap sesi patroli memiliki catatan aktivitas terverifikasi (QR bertanda tangan digital, koordinat GPS, foto lokasi, dan verifikasi wajah).
2. **Anti-Bypass Checkpoint:** Mengurangi risiko *checkpoint* dilewati atau diklaim tanpa kehadiran fisik di lokasi.
3. **Monitoring Terpusat:** Memudahkan supervisor memantau kepatuhan jadwal, histori patroli, dan temuan lapangan tanpa koordinasi manual satu per satu.
4. **Respons Kejadian Cepat:** Mempercepat distribusi laporan *urgent* kepada seluruh satpam yang sedang aktif bertugas (*on-duty*) lengkap dengan mekanisme *acknowledgement*.
5. **Dokumentasi & Arsip Formal:** Menghasilkan laporan insiden berbentuk dokumen PDF berversi untuk keperluan audit dan arsip operasional.

### 1.2 Keputusan Operasional & Batasan MVP

| Aspek | Spesifikasi Final |
| :--- | :--- |
| **Cakupan Lokasi** | 1 kompleks kantor (2–3 gedung) |
| **Pengguna Lapangan** | Satpam (patroli individu) |
| **Pengelola Pusat** | 1 Supervisor pusat (merangkap admin operasional) |
| **Jenis Rute** | *Fixed Route* (berurutan) & *Flexible Route* (bebas urutan, wajib lengkap) |
| **Identifikasi Titik** | QR Code statis dengan *digital signature* |
| **Verifikasi Identitas** | *Face verification* lokal di perangkat (*on-device*, tanpa kirim embedding ke server) |
| **Bukti Patroli** | Foto kamera langsung (non-galeri) + *random selfie* |
| **Perangkat Lapangan** | Android pribadi (*BYOD*), mendukung mode online dan offline |
| **Distribusi Urgent** | Broadcast ke seluruh satpam dengan status *duty session* aktif |
| **Dokumen Laporan** | PDF berversi dibuat oleh supervisor setelah tindakan/penyelesaian |
| **Batasan MVP** | Belum mencakup multi-cabang/multi-perusahaan, *payroll*, inventaris, atau integrasi sistem eksternal |

### 1.3 Matriks Hak Akses (Role-Based Access Control)

| Kapabilitas / Fitur | Satpam (Mobile) | Supervisor (Web Dashboard) |
| :--- | :---: | :---: |
| Login & kelola sesi pribadi | ✓ | ✓ |
| Melihat jadwal tugas sendiri | ✓ | ✓ |
| Memulai/mengakhiri *Duty Session* & *Patrol Session* | ✓ | — |
| Scan QR *checkpoint* & unggah bukti foto | ✓ | — |
| Menerima & mengonfirmasi (*acknowledge*) laporan *urgent* | ✓ | ✓ |
| Membuat laporan insiden | ✓ | ✓ |
| Melihat seluruh laporan insiden | Terbatas (milik sendiri / *urgent* aktif) | ✓ |
| Mengelola master gedung, zona, *checkpoint*, rute, & jadwal | — | ✓ |
| Mengelola akun satpam & pencabutan akses perangkat | — | ✓ |
| Mengubah prioritas, menugaskan tindak lanjut, & menutup laporan | — | ✓ |
| Menghasilkan & mengunduh dokumen PDF laporan | — | ✓ |
| Melihat *audit log* sistem | — | ✓ |

> **Catatan Keamanan Role:** Hak akses teknis sensitif (konfigurasi keamanan sistem, manajemen *signing key*, dan penghapusan data sensitif) dipisahkan dari operasional harian agar tidak terjadi perubahan tanpa jejak audit.

---

## 2. Fitur Utama & Kebutuhan Fungsional

Sistem dibagi menjadi **7 modul fungsional utama (M01–M07)** yang mencakup aplikasi Android dan Web Dashboard:

### 2.1 Daftar Modul Fungsional

1. **M01 — Authentication & Device Management**
   - Login berbasis akun unik satpam (email/username & password).
   - Pendaftaran dan *binding* perangkat Android pribadi (1 perangkat aktif per satpam).
   - Pencabutan akses perangkat jarak jauh oleh supervisor (*device revocation*).
   - Tiket otorisasi *offline* bertanda tangan server (masa berlaku awal 24 jam, dapat dikonfigurasi) untuk membuka sesi saat internet terputus.
   - Registrasi wajah (*enrollment*) lokal dengan pendampingan supervisor.

2. **M02 — Patrol Management & Scheduling**
   - Manajemen *shift* dan jadwal (tanggal, jam mulai, batas selesai, interval putaran, toleransi keterlambatan).
   - Penugasan rute per individu (*Fixed* atau *Flexible*).
   - Pemisahan tegas antara **Duty Session** (kehadiran dalam satu shift) dan **Patrol Session** (satu kali eksekusi rute patroli).
   - Pemindaian QR *checkpoint*, pengisian *checklist* kondisi area, pencatatan titik terlewat beserta alasan, dan ringkasan akhir patroli.

3. **M03 — Evidence & Verification**
   - Pengambilan foto bukti langsung melalui kamera dalam aplikasi (menolak input dari galeri untuk patroli rutin).
   - Penyematan metadata GPS (*latitude*, *longitude*, *accuracy*), *device timestamp*, dan hash SHA-256 pada setiap foto.
   - Permintaan *selfie* acak (*random selfie*) berdasarkan frekuensi yang dikonfigurasi supervisor.
   - Verifikasi wajah dan *liveness detection* secara lokal menggunakan LiteRT.

4. **M04 — Incident Management & Urgent Broadcast**
   - Pembuatan laporan kejadian kapan saja (tidak harus sedang dalam sesi patroli) dengan lampiran multi-foto, kategori, lokasi, dan prioritas (`INFO`, `NORMAL`, `IMPORTANT`, `URGENT`).
   - Antrean *broadcast* khusus laporan `URGENT` yang secara otomatis menghitung penerima dari daftar satpam berstatus *duty session* aktif di server.
   - Pengiriman push notification prioritas tinggi via FCM serta sinkronisasi daftar *urgent* yang belum dibaca ketika satpam kembali online.
   - Mekanisme *acknowledgement* ("sudah dibaca") terpisah dari siklus hidup penyelesaian laporan (`Submitted` → `Verified` → `In Progress` → `Resolved` → `Closed`).
   - Supervisor dapat melakukan koreksi prioritas (wajib alasan) maupun menyelesaikan laporan langsung.

5. **M05 — Supervisor Dashboard**
   - Ringkasan aktivitas patroli harian dan status *duty* seluruh petugas (*polling* berkala pada MVP).
   - Monitoring jadwal, progres *checkpoint*, titik yang belum dikunjungi, serta foto bukti beserta metadatanya.
   - Pengelolaan master data gedung, zona, *checkpoint*, rute, jadwal, akun satpam, dan perangkat terdaftar.
   - Manajemen antrean laporan insiden, status *acknowledgement* tiap satpam, dan penugasan tindak lanjut.

6. **M06 — Reporting & Document Generation**
   - Rekapitulasi histori patroli per satpam, per rute, dan per periode.
   - Pembuatan dokumen laporan insiden PDF terstruktur dengan nomor urut otomatis dari server (contoh: `INS/2026/12/001`).
   - Penomoran versi dokumen dan *file hash* agar revisi pasca-penerbitan tidak menimpa dokumen arsip lama.

7. **M07 — Offline & Synchronization Engine**
   - Penyimpanan lokal terenkripsi untuk jadwal, rute, *checkpoint*, sesi patroli, event, dan antrean foto.
   - *Sync Outbox* dua arah (*push* aktivitas lokal & *pull* pembaruan jadwal/insiden *urgent*).
   - *Idempotency* berbasis UUID event agar pengulangan (*retry*) tidak menciptakan duplikasi data di server.

### 2.2 Ringkasan Kebutuhan Fungsional (FR)

| Kode | Domain | Kebutuhan Utama |
| :--- | :--- | :--- |
| **FR-01** | Auth & Device | Login unik, *device registration*, *revocation*, akses *offline* hanya untuk akun dengan sesi & jadwal lokal valid. |
| **FR-02** | Scheduling | Konfigurasi *shift*, penugasan individu, rute *fixed/flexible*, interval, toleransi keterlambatan, aktivasi jadwal. |
| **FR-03** | Patrol Execution | Lihat jadwal pribadi, mulai patroli sesuai periode, muat *checkpoint*, scan QR, rekam koordinat/waktu, catat titik terlewat, ringkasan sesi. |
| **FR-04** | Evidence | Foto *in-app camera*, metadata GPS + waktu + SHA-256, *random selfie*, *face matching* lokal, retensi lokal sebelum terkonfirmasi server, anti-manipulasi bukti. |
| **FR-05** | Incidents | Lapor tanpa harus berpatroli, multi-lampiran, broadcast *urgent* ke petugas *on-duty*, *acknowledge*, koreksi prioritas beralasan, tindak lanjut, histori status. |
| **FR-06** | Dashboard | Ringkasan harian, status penugasan, histori patroli, *checkpoint* terlewat, inspeksi foto & metadata, manajemen master data, rekap laporan. |
| **FR-07** | Offline Sync | Operasional penuh tanpa internet, *outbox queue*, *auto-retry*, deduplikasi server, hapus file antrean lokal hanya setelah *ACK* penyimpanan server. |

### 2.3 Alur Operasional Kritis

#### A. Pemisahan *Duty Session* vs *Patrol Session* & Batas Mode Offline
- **Duty Session:** Dimulai saat satpam *check-in* shift (wajib online) dan berakhir saat *check-out*. Menandai satpam sebagai penerima sah broadcast `URGENT` serta membuka akses jadwal aktif hari itu. Satpam yang sedang beristirahat dalam shift aktif **tetap menerima broadcast `URGENT`**.
- **Patrol Session:** Berada di dalam *Duty Session*. Satu shift dapat berisi beberapa sesi patroli (misal putaran jam 07.00, 09.00, 11.00). Sesi patroli dimulai saat online (untuk mengunci *snapshot* rute server), lalu **mode offline digunakan untuk melanjutkan sesi yang sudah berjalan** hingga selesai dan disinkronkan saat koneksi kembali.

#### B. Aturan Rute *Fixed* vs *Flexible*
- **Fixed Route:** `CP-01 → CP-02 → CP-03 → CP-04`. Urutan bersifat wajib. Jika melompati titik, sistem mewajibkan pemilihan alasan pengecualian dan menandai pelanggaran urutan untuk ditinjau supervisor.
- **Flexible Route:** Urutan kunjungan bebas, tetapi seluruh *checkpoint* wajib harus terpenuhi sebelum sesi patroli dapat diselesaikan.
- **Debounce Scan:** Setiap *checkpoint* memiliki toleransi jeda pengulangan scan untuk mencegah pembacaan QR ganda akibat kamera menangkap kode dua kali berturut-turut.

#### C. Alur Broadcast *Urgent* & Fallback Darurat
1. Laporan `URGENT` disimpan di server; backend mengkueri seluruh satpam dengan `duty_sessions` berstatus `active` **pada saat server menerima laporan** (termasuk satpam yang sedang beristirahat dalam shift aktif).
2. Backend mencatat *snapshot* daftar penerima ke `incident_recipients` (status pengiriman & *acknowledged_at* terpisah) dan mengirim *FCM high-priority push*.
3. Satpam online menerima notifikasi dan menekan tombol konfirmasi baca (*acknowledge*).
4. Satpam yang sedang *offline* tidak menerima push seketika, tetapi saat kembali online aplikasi melakukan *pull* ke `/incidents/urgent` untuk menarik seluruh laporan *urgent* aktif yang belum dikonfirmasi. Jika laporan `URGENT` dibuat saat *offline*, broadcast baru dijalankan ketika laporan berhasil disinkronkan ke server.
5. **Fallback Darurat Offline:** Jika satpam membuat laporan `URGENT` saat perangkat benar-benar *offline*, aplikasi menyimpan laporan ke *outbox* sekaligus menampilkan tombol panggilan telepon langsung ke nomor kontak operasional darurat kantor.

---

## 3. Arsitektur Sistem & Desain Teknis

Sistem mengadopsi arsitektur **Modular Monolith** karena melayani satu kompleks kantor dengan satu pusat pengelolaan, sehingga meminimalkan kompleksitas *deployment*, observabilitas, dan *backup* dibanding arsitektur *microservices*.

### 3.1 Diagram Arsitektur Sistem

```mermaid
flowchart TB
    subgraph Mobile["Android App (Flutter — Offline-First)"]
        UI["Presentation (Feature Modules + GoRouter)"]
        State["State & Domain (Riverpod + UseCases)"]
        Repo["Repository Pattern (Offline/Online Abstraction)"]
        LocalDB["Drift + SQLCipher (Local DB & Sync Outbox)"]
        SecureStore["Android Keystore + Secure Storage (Tokens & Face Template)"]
        EdgeAI["LiteRT (Face Embedding & Liveness)"]
        Sensors["Camera, Mobile Scanner (QR), Geolocator (GPS)"]
        Worker["Android WorkManager (Background Sync)"]
    end

    subgraph Backend["Backend Modular Monolith (apps/server — Laravel 13)"]
        API["REST API (/api/v1) + Sanctum Auth"]
        subgraph Modules["Domain Modules"]
            MAuth["Auth & Device"]
            MPatrol["Duty & Patrol"]
            MIncident["Incident & Broadcast"]
            MEvidence["Evidence & Signed URL"]
            MReport["PDF Report Generator"]
        end
        Queue["Laravel Database Queue (PDF & FCM Jobs)"]
    end

    subgraph Dashboard["Web Supervisor SPA (apps/dashboard — Vue 3 + TypeScript)"]
        WebUI["Vue Router + Pinia + TanStack Query (Sanctum SPA Cookie/CSRF)"]
    end

    subgraph Infra["Infrastructure & Services"]
        PG[("PostgreSQL (Operational & Append-Only Audit)")]
        S3[("S3-Compatible Object Storage (Private Photos & PDFs)")]
        FCM["Firebase Cloud Messaging (High-Priority Urgent Push)"]
    end

    UI --> State --> Repo
    Repo --> LocalDB
    Repo --> SecureStore
    UI --> Sensors
    UI --> EdgeAI
    Worker --> Repo
    Repo -- "HTTPS REST + Idempotent Sync" --> API
    WebUI -- "HTTPS + Sanctum SPA Session/CSRF" --> API
    API --> Modules
    Modules --> PG
    Modules --> S3
    Modules --> Queue
    Queue --> FCM
    Queue --> S3
    FCM -- "Push Notification" --> Mobile
```

### 3.2 Baseline Teknologi (Tech Stack)

| Lapisan | Komponen | Pilihan Teknologi | Alasan Teknis |
| :--- | :--- | :--- | :--- |
| **Repository** | Struktur Kode | Monorepo (`apps/server`, `apps/mobile`, `apps/dashboard`, `packages/api-contracts`) | Kontrak API OpenAPI tunggal, namun 3 aplikasi dapat dibangun & dirilis independen |
| **Mobile App** | Framework | Flutter (Android-First) | Performa native, ekosistem kamera/GPS/ML matang, struktur modular |
| | State & Routing | Riverpod + GoRouter | Pemisahan state reaktif yang teruji dan navigasi deklaratif |
| | HTTP & Storage | Dio + `flutter_secure_storage` | Interceptor token & penyimpanan kredensial aman |
| | Local Database | Drift + SQLite (SQLCipher) | Query type-safe, migrasi terstruktur, enkripsi *at-rest* |
| | AI / Face Inference | LiteRT (on-device) | Inferensi biometrik offline tanpa mengirim data wajah ke server |
| | Sensor & Hardware | `mobile_scanner`, `camera`, `geolocator` | Pembacaan QR cepat, kontrol kamera internal, koordinat akurat |
| | Background & Push | WorkManager, FCM, `flutter_local_notifications` | Sinkronisasi persisten dengan *exponential backoff* |
| **Backend** | Framework | Laravel 13 (Modular Monolith) | Ekosistem matang, Sanctum, Queue, dan migrasi database solid |
| | Autentikasi | Sanctum Personal Access Token (Mobile) & Sanctum SPA Cookie/CSRF (Web) | Token terikat perangkat (*device-bound*) untuk mobile & session aman untuk dashboard |
| | Antrean Proses | Laravel Database Queue | Cukup untuk skala 1 kompleks tanpa overhead Redis di MVP |
| **Dashboard** | Web Supervisor | Vue 3 SPA + TypeScript + Vite (Pinia + TanStack Query + Axios) | Proyek frontend terpisah tanpa token di `localStorage` |
| **Data & Infra** | Database Utama | PostgreSQL | Konsistensi transaksional, JSONB metadata, partial unique index & constraint kuat |
| | Object Storage | S3-Compatible Storage (Private Bucket) | Penyimpanan foto bukti & arsip PDF dengan akses *presigned URL* |

### 3.3 Struktur Proyek Flutter (Feature-First + Clean Layers)

```text
lib/
├── app/
│   ├── app.dart
│   ├── router.dart
│   └── bootstrap.dart
├── core/
│   ├── database/        # Konfigurasi Drift + SQLCipher
│   ├── network/         # Dio client, interceptors, connectivity monitor
│   ├── sync/            # Sync engine, outbox processor, conflict handler
│   ├── security/        # Keystore, signature verifier, integrity checks
│   ├── location/        # Geolocator wrapper
│   ├── camera/          # In-app camera controller & EXIF/SHA-256 helper
│   ├── notifications/   # FCM & local notifications handler
│   ├── storage/         # Internal private app directory manager
│   └── utils/
├── features/
│   ├── authentication/
│   ├── device/
│   ├── dashboard/
│   ├── duty/
│   ├── patrol/
│   ├── checkpoint/
│   ├── evidence/
│   ├── face_verification/
│   ├── incident/
│   ├── schedule/
│   └── profile/
└── shared/
    ├── widgets/
    ├── models/
    └── constants/
```

Setiap modul di `features/` dipisahkan ke dalam tiga lapisan (`data/`, `domain/`, `presentation/`) sehingga perubahan mekanisme *sync* atau sumber data tidak memengaruhi UI.

### 3.4 Sistem Verifikasi & Bukti Digital

1. **Signed Static QR Code**
   - QR berisi payload JSON minimal (`v`, `site_id`, `checkpoint_id`, `key_id`, `signature`).
   - *Private key* tersimpan eksklusif di backend; aplikasi Flutter menyimpan *public key* untuk verifikasi tanda tangan QR secara *offline*.
   - Karena QR statis tetap rentan difoto/disalin, validitas kunjungan ditopang secara berlapis oleh GPS, foto lokasi langsung, urutan rute, dan rentang waktu antar titik.

2. **Local-Only Face Verification + Uploaded Selfie Evidence (LiteRT)**
   - **Enrollment:** Dilakukan pada perangkat terdaftar dengan pendampingan supervisor; menghasilkan vektor *template* wajah terenkripsi (bukan foto mentah) yang disimpan secara privat di perangkat dengan kunci dari **Android Keystore**.
   - **Verification:** Saat *random selfie*, kamera mengambil gambar → *face detection* → *liveness check* → ekstraksi *embedding* LiteRT → pencocokan dengan *template* lokal.
   - **Bukti Foto Selfie:** Selain mencatat hasil verifikasi ke `face_verifications`, **foto *random selfie* ikut diunggah ke private S3 object storage (`media_role = 'random_selfie'`)** sebagai bukti audit visual bagi supervisor, sedangkan *template/embedding* tetap tidak pernah dikirim ke server.
   - **Batasan Kepercayaan (*Trust Boundary*):** Server menerima klaim hasil verifikasi (`passed/failed/inconclusive`, versi model, *threshold*, timestamp) beserta foto bukti selfie. Untuk memitigasi risiko modifikasi aplikasi pada HP pribadi (*BYOD*), sistem menerapkan *device binding*, pengecekan integritas perangkat sebagai sinyal risiko, versi aplikasi minimum, serta mekanisme verifikasi ulang/review supervisor jika gagal deteksi.

3. **Struktur Metadata Bukti (`evidences`)**
   ```json
   {
     "id": "uuid",
     "patrol_session_id": "uuid",
     "checkpoint_id": "CP-001",
     "type": "checkpoint_photo | random_selfie | incident_photo | resolution_photo",
     "latitude": -6.000000,
     "longitude": 110.000000,
     "accuracy_meters": 8.5,
     "captured_at_device": "2026-12-06T08:30:00+07:00",
     "server_received_at": null,
     "sha256": "file_hash",
     "sync_status": "pending"
   }
   ```
   - Jika sinyal GPS tidak tersedia di dalam gedung, koordinat dicatat `null` beserta status akurasi—sistem dilarang mengarang koordinat.
   - File foto disimpan di direktori internal privat aplikasi (bukan `DCIM` atau `Downloads`) dan baru dihapus dari antrean lokal setelah mendapat konfirmasi penyimpanan S3 & database dari server.

---

## 4. Desain Database & Kontrak API

> Spesifikasi lengkap 33 tabel, relasi diagram per domain, *data dictionary*, daftar enum/`CHECK` constraint, dan aturan sinkronisasi tersedia di dokumen terpisah: **[ERD.md](../database/ERD.md)**.

### 4.1 Ringkasan ERD Konseptual

```mermaid
erDiagram
    USERS ||--o| GUARDS : "has profile"
    USERS ||--o{ DEVICES : "registers"
    USERS ||--o{ SCHEDULE_ASSIGNMENTS : "assigned to"
    USERS ||--o{ DUTY_SESSIONS : "starts shift"
    BUILDINGS ||--o{ ZONES : "contains"
    ZONES ||--o{ CHECKPOINTS : "contains"
    CHECKPOINTS ||--o{ CHECKPOINT_QR_CODES : "has codes"
    PATROL_ROUTES ||--o{ PATROL_ROUTE_CHECKPOINTS : "includes"
    CHECKPOINTS ||--o{ PATROL_ROUTE_CHECKPOINTS : "mapped to"
    SHIFTS ||--o{ PATROL_SCHEDULES : "defines time"
    PATROL_SCHEDULES ||--o{ SCHEDULE_ASSIGNMENTS : "assigns"
    PATROL_ROUTES ||--o{ SCHEDULE_ASSIGNMENTS : "assigned route"
    DUTY_SESSIONS ||--o{ PATROL_SESSIONS : "contains"
    PATROL_SESSIONS ||--|{ PATROL_SESSION_CHECKPOINTS : "snapshots"
    PATROL_SESSIONS ||--o{ PATROL_EVENTS : "logs"
    MEDIA_ASSETS ||--o{ PATROL_EVENT_MEDIA : "attaches"
    PATROL_SESSIONS ||--o{ FACE_VERIFICATIONS : "verifies"
    USERS ||--o{ INCIDENTS : "reports"
    INCIDENTS ||--o{ INCIDENT_ATTACHMENTS : "has"
    INCIDENTS ||--o{ INCIDENT_RECIPIENTS : "broadcast to"
    INCIDENTS ||--o{ INCIDENT_ASSIGNMENTS : "assigns"
    INCIDENTS ||--o{ INCIDENT_ACTIONS : "tracked by"
    INCIDENTS ||--o{ INCIDENT_DOCUMENTS : "generates PDF"
```

### 4.2 Daftar Tabel Server (PostgreSQL — 35 Tabel) & Aturan Integritas

| Kelompok | Tabel (lihat detail di [ERD.md](../database/ERD.md) & [DATABASE_AND_PROJECT_STRUCTURE.md](../database/DATABASE_AND_PROJECT_STRUCTURE.md)) | Fungsi Utama |
| :--- | :--- | :--- |
| **Identitas & Perangkat** | `users`, `guards`, `devices` | Akun (`username` utama, `email` opsional, `role` supervisor/guard), profil satpam, HP terdaftar, status pencabutan, dan token FCM |
| **Master Lokasi & QR** | `buildings`, `zones`, `checkpoints`, `checkpoint_qr_codes` | Hirarki lokasi kompleks kantor, titik aktif, dan versi QR code bertanda tangan |
| **Konfigurasi Patroli** | `patrol_routes`, `patrol_route_checkpoints`, `shifts`, `patrol_schedules`, `schedule_assignments` | Definisi rute *fixed/flexible* berversi, shift, jadwal operasional, toleransi waktu, dan penugasan individu |
| **Operasional Patroli** | `duty_sessions`, `patrol_sessions`, `patrol_session_checkpoints`, `patrol_events`, `checkpoint_checklist_items`, `patrol_checklist_results` | Kehadiran shift, sesi patroli, *snapshot* rute & label checklist saat mulai, serta event log *append-only* |
| **Media & Verifikasi** | `media_assets`, `patrol_event_media`, `face_verifications` | Metadata file *object storage* (SHA-256, GPS, capture time), relasi bukti, dan hasil verifikasi wajah (tanpa *embedding*) |
| **Manajemen Insiden** | `incident_categories`, `incident_priorities`, `incidents`, `incident_attachments`, `incident_recipients`, `incident_assignments`, `incident_actions`, `incident_action_media`, `incident_documents`, `document_sequences` | Kategori/prioritas server-driven, laporan kejadian, *snapshot* penerima urgent, penugasan, tindak lanjut, arsip versi PDF, dan penomoran transaksi |
| **Sinkronisasi & Audit** | `sync_receipts`, `sync_changes`, `device_sync_cursors`, `audit_logs` | Deduplikasi `client_event_uuid` + `payload_sha256`, *change feed* cursor monotonik `BIGINT`, posisi pull perangkat, serta audit *append-only* |

**Constraint & Invarian Kritis Database (PostgreSQL):**
- Semua Primary Key menggunakan **UUID** agar record dapat dibuat secara *offline* di perangkat.
- Maksimal **1 `devices` berstatus `active`** per `user_id` (*partial unique index* `WHERE status = 'active'`).
- Maksimal **1 `duty_sessions` berstatus `active`** per `guard_user_id` (*partial unique index* `WHERE status = 'active'`).
- Maksimal **1 `patrol_sessions` berstatus `in_progress`** per `duty_session_id` (*partial unique index* `WHERE status = 'in_progress'`).
- **Snapshot Rute & Checklist:** Saat patroli dimulai, titik disalin ke `patrol_session_checkpoints` dan label ke `patrol_checklist_results` agar perubahan master oleh admin tidak merusak sesi yang sedang berjalan.
- **Idempotency & Anti-Tampering Sync:** `sync_receipts` memasang `UNIQUE(device_id, client_event_uuid)` dan `UNIQUE(device_id, local_sequence)`; UUID sama dengan `payload_sha256` sama mengembalikan hasil sebelumnya, sedangkan hash berbeda ditolak dan dicatat sebagai event audit/keamanan.
- **Immutability Histori:** `patrol_events` dan `audit_logs` bersifat *append-only*, relasi operasional menggunakan `ON DELETE RESTRICT`, dan `incident_documents` bersifat *immutable* per versi (`supersedes_document_id` untuk revisi).

### 4.3 Daftar Tabel Lokal Android (Drift + SQLCipher)

| Kelompok | Tabel Lokal (lihat detail di [DATABASE_AND_PROJECT_STRUCTURE.md](../database/DATABASE_AND_PROJECT_STRUCTURE.md)) | Fungsi |
| :--- | :--- | :--- |
| **Master Cache (12 tabel)** | `cached_buildings`, `cached_zones`, `cached_checkpoints`, `cached_checkpoint_qr_keys`, `cached_checkpoint_checklist_items`, `cached_patrol_routes`, `cached_route_checkpoints`, `cached_shifts`, `cached_patrol_schedules`, `cached_schedule_assignments`, `cached_incident_categories`, `cached_incident_priorities` | Snapshot jadwal, rute, checkpoint, checklist, kategori/prioritas, dan *public key* QR untuk operasi *offline* |
| **Operasional Lokal (8 tabel)** | `local_duty_sessions`, `local_patrol_sessions`, `local_patrol_session_checkpoints`, `local_patrol_events`, `local_checklist_results`, `local_incidents`, `local_incident_acknowledgements`, `local_media_assets` | Pencatatan shift, sesi patroli, aktivitas scan/checklist/insiden, dan referensi path file foto internal |
| **Sinkronisasi (4 tabel)** | `outbox_operations`, `sync_metadata`, `sync_conflicts`, `cached_urgent_incidents` | Antrean *outbox* (`pending -> syncing -> synced / retry_wait / rejected -> needs_review`), cursor pull, dan konflik |
| **Penyimpanan Terenkripsi Terpisah** | Template wajah (Android Keystore) & Bearer Token (`flutter_secure_storage`) | Tidak disimpan sebagai kolom SQLite/Drift biasa |

### 4.4 Spesifikasi Kontrak API (`/api/v1`)

| Domain | Method & Endpoint | Fungsi |
| :--- | :--- | :--- |
| **Auth & Device** | `POST /auth/login`, `POST /auth/logout`, `GET /auth/me` | Autentikasi Sanctum (token mobile / SPA cookie web) dan profil |
| | `POST /devices/register`, `POST /devices/refresh-token`, `DELETE /devices/{id}`, `POST /devices/fcm-token` | Registrasi HP, pembaruan token, pencabutan perangkat, update FCM |
| **Master & Jadwal** | `GET /bootstrap`, `GET /schedules`, `GET /routes/{id}`, `GET /checkpoints`, `GET /checkpoints/qr-keys` | Unduh paket data awal, jadwal pribadi, detail rute, *public key* QR |
| **Duty & Patrol** | `POST /duty-sessions/start`, `POST /duty-sessions/{id}/end` | Check-in dan check-out shift |
| | `POST /patrol-sessions`, `GET /patrol-sessions/{id}`, `POST /patrol-sessions/{id}/events`, `POST /patrol-sessions/{id}/complete` | Siklus eksekusi sesi patroli |
| **Evidence Media** | `POST /media/upload-sessions`, `POST /media/{upload_id}/complete`, `GET /evidences/{id}`, `GET /evidences/{id}/download` | Alur *presigned upload* ke Object Storage & konfirmasi integritas SHA-256 |
| **Incidents** | `POST /incidents`, `GET /incidents`, `GET /incidents/urgent`, `GET /incidents/{id}` | Pembuatan dan pengambilan daftar laporan termasuk antrean *urgent* |
| | `POST /incidents/{id}/acknowledge`, `PATCH /incidents/{id}/priority`, `PATCH /incidents/{id}/status`, `POST /incidents/{id}/actions`, `POST /incidents/{id}/documents` | Konfirmasi baca, ubah prioritas/status, tindak lanjut, dan trigger pembuatan PDF |
| **Sync Engine** | `POST /sync/push`, `GET /sync/pull?cursor={cursor}`, `GET /sync/status` | Pengiriman batch *outbox*, penarikan delta perubahan server via `sync_changes`, cek status sync |

---

## 5. Arsitektur Offline-First & Mekanisme Sinkronisasi

> Spesifikasi detail format *event envelope*, *canonical JSON hash*, `local_sequence`, *offline lease*, dan protokol *push/pull* tersedia di **[02 — Event Model](../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)** dan **[03 — Sync Protocol](../api/03_SYNC_PROTOCOL_SPECIFICATION.md)**.

### 5.1 Alur Outbox Pattern (Write Local First)

```mermaid
sequenceDiagram
    participant G as Satpam App
    participant DB as Drift + SQLCipher
    participant OB as Outbox Queue / WorkManager
    participant API as Laravel Backend + S3

    G->>DB: Scan QR / Foto / Lapor Insiden
    DB-->>DB: Validasi lokal (QR signature, rute, offline lease)
    DB->>OB: Transaksi atomik: local_events + outbox_events + naikkan local_sequence
    DB-->>G: UI langsung terbarui (Berhasil Lokal)

    loop Ketika Koneksi Tersedia (Single-Flight Coordinator)
        OB->>API: POST /sync/push (sync_batch_id + event_id + local_sequence + payload_hash)
        API-->>API: Cek sync_receipts (Idempotency)
        API-->>OB: 200 OK (accepted / duplicate / rejected per event_id)
        OB->>DB: Tandai event = synced
        OB->>API: POST /media/upload-sessions -> Upload S3 -> POST /media/{upload_id}/complete
        API-->>OB: Verifikasi ukuran & SHA-256 selesai
        OB->>DB: Tandai media uploaded & terapkan retensi lokal
    end
```

### 5.2 Prioritas Antrean Sinkronisasi
1. **Prioritas 1:** Validasi token/perangkat dan *status check* pencabutan akses.
2. **Prioritas 2:** *Duty session* dan *patrol session* (pembukaan/penutupan).
3. **Prioritas 3:** Event *checkpoint*, *checklist*, dan hasil verifikasi wajah.
4. **Prioritas 4:** Metadata laporan insiden (khusus `URGENT` langsung dikirim tanpa menunggu unggahan foto selesai).
5. **Prioritas 5:** File foto bukti (`media_assets` untuk `patrol_event_media`, `incident_attachments`, dan `incident_action_media`).
6. **Prioritas 6:** *Pull* laporan *urgent* aktif, perubahan jadwal, dan pembaruan status insiden via `device_sync_cursors`.

### 5.3 Pemicu Sinkronisasi (Sync Triggers)
- **Android WorkManager:** *Unique periodic/one-time work* dengan syarat jaringan tersedia dan *exponential backoff* saat gagal.
- **Foreground Triggers:** Saat aplikasi dibuka, tepat setelah aktivitas baru masuk *outbox*, serta ketika *listener* jaringan mendeteksi koneksi pulih.

### 5.4 Matriks Resolusi Konflik

| Skenario Konflik | Kebijakan Penyelesaian |
| :--- | :--- |
| Event terkirim ulang akibat *timeout* / *retry* | Server mengecek `event_id` di `sync_receipts`; duplikat diabaikan dengan respons sukses (*idempotent*). |
| Foto gagal upload di tengah jalan | File tetap aman di penyimpanan internal; *retry* hanya mengulang unggah foto tanpa menggandakan sesi/laporan. |
| Rute diubah supervisor saat satpam berpatroli *offline* | Sesi yang sedang berjalan mempertahankan *snapshot* rute saat sesi dimulai; rute baru berlaku di sesi berikutnya. |
| Jadwal dibatalkan di server saat perangkat *offline* | Aktivitas yang sudah terekam tetap disimpan dan ditandai sebagai konflik untuk tinjauan supervisor (tidak dihapus otomatis). |
| Perubahan status laporan di server vs lokal | Server bertindak sebagai *single source of truth* untuk status laporan dan nomor urut arsip. |
| Jam perangkat dimanipulasi / tidak sinkron | Simpan `created_at_device` dan `server_received_at` secara terpisah untuk mendeteksi anomali selisih waktu. |

---

## 6. Keamanan, Privasi & Kepatuhan

Mengingat aplikasi beroperasi pada perangkat pribadi (*BYOD*) dan memproses lokasi, dokumentasi foto, serta data biometrik (data pribadi spesifik menurut **UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi**), kontrol berikut ditetapkan sebagai standar wajib:

| Domain | Kontrol Keamanan Wajib |
| :--- | :--- |
| **Transport & API** | Enkripsi HTTPS/TLS penuh, validasi input ketat, *rate limiting* API, serta *token rotation* dan masa berlaku token Sanctum. |
| **Perangkat Pribadi (BYOD)** | Token di `flutter_secure_storage`, kunci enkripsi database SQLCipher dilindungi **Android Keystore**, tanpa penyimpanan password *plaintext*, dan kunci akses/PIN perangkat untuk fitur sensitif. |
| **Biometrik (UU PDP)** | *Template* wajah terenkripsi lokal (tidak disimpan di tabel operasional maupun server secara default), dasar pemrosesan & persetujuan pengguna saat *enrollment*, serta prosedur hapus dan *re-enrollment*. |
| **Media & Storage** | Foto disimpan di internal *app sandbox* (non-publik) dan diunggah ke bucket S3 privat yang hanya dapat diakses melalui *signed URL* berbatas waktu. |
| **Integritas & Audit** | Validasi signature QR asimetris, *device binding* + mekanisme *revocation*, pengecekan integritas perangkat sebagai indikator risiko, dan *append-only audit log*. |
| **Standar Pengujian** | Audit keamanan aplikasi mobile mengacu pada kontrol **OWASP MASVS** sebelum rilis operasional penuh. |

---

## 7. Roadmap Pengembangan & Kriteria Penerimaan

### 7.1 Roadmap Implementasi Bertahap (Phase 0 – Phase 5)

```mermaid
gantt
    title Roadmap Pengembangan Security Patrol Management System
    dateFormat  YYYY-MM-DD
    axisFormat  %b %Y
    section Phase 0: Tech Validation
    PoC QR, GPS Indoor, Kamera & LiteRT Face :p0, 2027-01-01, 14d
    section Phase 1: Backend Foundation
    Auth, Master Data, Rute & Jadwal + Web Admin :p1, after p0, 21d
    section Phase 2: Flutter Patrol App
    Local DB, Duty/Patrol, QR, Foto GPS & Sync Outbox :p2, after p1, 28d
    section Phase 3: Incident & Reporting
    Incident Form, FCM Broadcast, Tindak Lanjut & PDF :p3, after p2, 21d
    section Phase 4: Biometric Verification
    Enrollment, LiteRT Matching, Liveness & Random Selfie :p4, after p3, 21d
    section Phase 5: Pilot & Hardening
    Uji Lapangan 3 HP, Security Audit & Training :p5, after p4, 14d
```

#### Phase 0 — Technical Validation (PoC Wajib pada Perangkat Nyata)
- **Fokus:** Menguji risiko teknis terbesar sebelum penulisan kode produksi.
- **Aktivitas:** Uji kecepatan `mobile_scanner` di pencahayaan minim; uji akurasi & *timeout* `geolocator` di dalam gedung; optimasi kompresi foto kamera; *Proof of Concept* model LiteRT (*face embedding* + *liveness*) pada Android *entry-level*; simulasi SQLCipher + WorkManager.
- **Output:** Parameter teknis final (resolusi foto, *threshold* wajah awal, batas waktu GPS, pemilihan model LiteRT).

#### Phase 1 — Backend Foundation & Master Operational Web
- **Fokus:** Fondasi server Laravel 13, skema PostgreSQL, dan dashboard master supervisor.
- **Aktivitas:** Implementasi autentikasi Sanctum & session web; manajemen akun satpam & *device binding/revocation*; CRUD gedung, zona, *checkpoint* + generator QR bertanda tangan digital; konfigurasi rute *fixed/flexible*, shift, dan penjadwalan; *audit log* dasar.
- **Output:** REST API master data + Web Dashboard konfigurasi operasional siap pakai.

#### Phase 2 — Flutter Patrol Application (Offline-First Core)
- **Fokus:** Stabilitas alur patroli inti dan keandalan *sync engine*.
- **Aktivitas:** Setup arsitektur feature-first, Drift + SQLCipher; alur login & tiket *offline*; *check-in/check-out* *duty session*; daftar jadwal lokal; pemindaian QR + validasi signature offline + aturan *fixed/flexible*; pengambilan foto ber-metadata GPS + SHA-256; *outbox queue*, *idempotent sync*, dan WorkManager.
- **Output:** Aplikasi satpam mampu menjalankan seluruh siklus patroli tanpa koneksi internet dan tersinkron sempurna saat online.

#### Phase 3 — Incident Management & PDF Reporting
- **Fokus:** Pelaporan kejadian, respons cepat *urgent*, dan arsip dokumen.
- **Aktivitas:** Form laporan insiden (online & offline); antrean broadcast server untuk satpam *on-duty*; integrasi FCM *high-priority* + *pull fallback* laporan *urgent*; tombol *acknowledgement* dan panggilan darurat *offline*; manajemen status, koreksi prioritas beralasan, dan tindak lanjut di Web Dashboard; *queue job* generator PDF berversi.
- **Output:** Alur pelaporan insiden ujung-ke-ujung hingga arsip dokumen PDF resmi.

#### Phase 4 — Biometric Verification Integration
- **Fokus:** Verifikasi identitas petugas selama patroli.
- **Aktivitas:** Alur *enrollment* wajah terenkripsi didampingi supervisor; integrasi *random selfie* terkonfigurasi selama sesi patroli; *on-device matching* + *liveness check* menggunakan LiteRT; pencatatan hasil verifikasi ke event patroli; UI mekanisme ulang (*fallback*) jika wajah gagal terdeteksi akibat kondisi cahaya.
- **Output:** Lapisan verifikasi biometrik lokal terintegrasi tanpa mengirim data wajah ke server.

#### Phase 5 — Pilot, Security Hardening & Go-Live
- **Fokus:** Uji beban operasional nyata, keamanan, dan kesiapan pengguna.
- **Aktivitas:** Simulasi lapangan dengan minimal 3 perangkat Android berbeda kelas (*entry-level*, menengah, *flagship*); pengujian skenario *offline* berkepanjangan & pemulihan koneksi; uji *backup & restore* PostgreSQL + S3; audit kontrol OWASP MASVS; pelatihan supervisor dan satpam.
- **Output:** Sistem siap operasional penuh di kompleks kantor.

---

### 7.2 Kriteria Penerimaan Wajib (Non-Functional Acceptance Criteria)

| ID | Skenario Pengujian | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| **NFR-01** | Internet dimatikan saat sesi patroli sudah berjalan | Satpam tetap dapat melanjutkan scan QR, foto bukti, dan menyelesaikan sesi secara lokal. |
| **NFR-02** | Scan QR dan simpan foto saat *offline* | Event dan file foto tersimpan aman di SQLCipher & direktori internal aplikasi. |
| **NFR-03** | Aplikasi ditutup paksa (*force close*) saat patroli | Seluruh progres dan antrean *outbox* tetap utuh saat aplikasi dibuka kembali. |
| **NFR-04** | Koneksi kembali pulih dan *retry* terjadi berulang | Sinkronisasi berjalan otomatis dan server tidak pernah mencatat data ganda (*idempotent*). |
| **NFR-05** | Scan QR di luar rute atau melompati urutan (*Fixed*) | Sistem menolak titik tidak sah atau mewajibkan alasan pengecualian serta mencatat pelanggaran urutan. |
| **NFR-06** | Perubahan urutan kunjungan pada *Flexible Route* | Sesi tetap sah dan dapat diselesaikan selama semua *checkpoint* wajib telah dikunjungi. |
| **NFR-07** | Laporan `URGENT` dikirim saat ada satpam *offline* | Satpam online langsung mendapat push; satpam *offline* menerima laporan saat kembali online melalui *sync pull*. |
| **NFR-08** | Akses perangkat dicabut (*device revoked*) oleh supervisor | Permintaan API berikutnya ditolak seketika oleh server. |
| **NFR-09** | Wajah gagal dikenali saat *random selfie* | Sistem meminta verifikasi ulang atau mencatat status pemeriksaan alternatif untuk ditinjau supervisor (tidak langsung menuduh pelanggaran). |
| **NFR-10** | Supervisor menyelesaikan insiden dan menerbitkan PDF | Status berubah final, nomor laporan urut server terbit, dan dokumen PDF berversi dapat diunduh. |

### 7.3 Skenario Uji Lapangan Multi-Perangkat
Simulasi wajib sebelum peluncuran menggunakan **3 HP Android** (kelas *entry-level*, menengah, dan atas):
1. Tiga satpam melakukan *duty check-in* bersamaan; satu satpam dimatikan internetnya (*offline*).
2. Satpam yang online membuat laporan `URGENT`.
3. Dua satpam online harus menerima notifikasi FCM dan melakukan *acknowledgement*; supervisor melihat daftar yang sudah membaca secara jelas.
4. Satpam yang *offline* tetap menjalankan patroli (scan QR + foto + *random selfie*), lalu mengaktifkan kembali internet—sistem wajib mengunggah seluruh aktivitas patroli tanpa duplikasi sekaligus menarik laporan `URGENT` yang belum dikonfirmasi.

---

## 8. Artefak Teknis Tahap Selanjutnya
Dengan tersedianya seluruh dokumen acuan utama di `docs/` ([PROJECT_PLAN.md](./PROJECT_PLAN.md), [01_DATABASE_FOUNDATION_PLAN.md](../database/01_DATABASE_FOUNDATION_PLAN.md), [02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md](../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md), [03_SYNC_PROTOCOL_SPECIFICATION.md](../api/03_SYNC_PROTOCOL_SPECIFICATION.md), [ERD.md](../database/ERD.md), dan [DATABASE_AND_PROJECT_STRUCTURE.md](../database/DATABASE_AND_PROJECT_STRUCTURE.md)), langkah implementasi langsung berikutnya sebelum *sprint* Phase 1 & Phase 2 dimulai adalah:
1. **Finalisasi Keputusan Terbuka:** Kunci parameter pada Section 11 `01_DATABASE_FOUNDATION_PLAN.md` dan Section 17 `03_SYNC_PROTOCOL_SPECIFICATION.md` (kebijakan 1 HP vs cadangan, durasi *offline lease* 24 jam, aturan *urgent broadcast* offline, kompresi foto, dan masa retensi data UU PDP).
2. **Laravel Migration Plan & Feature Tests (`apps/server/`):** Implementasi migration bertahap 1–14 sesuai `01_DATABASE_FOUNDATION_PLAN.md` lengkap dengan *feature tests* untuk *partial unique index*, *idempotency sync*, dan *hash mismatch rejection*.
3. **Kontrak OpenAPI & JSON Schema Event (`packages/api-contracts/`):** Finalisasi `openapi.yaml`, JSON Schema per `event_type` (`patrol.*`, `duty.*`, `evidence.*`, `face.*`, `incident.*`), dan *test vector* canonical JSON untuk Dart & PHP.
4. **Prosedur Operasional (SOP) Keamanan & UU PDP:** Alur *enrollment* wajah, pencabutan perangkat hilang, dan protokol darurat saat internet padam total.
