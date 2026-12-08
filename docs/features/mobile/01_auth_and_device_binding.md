# Mobile 01 — Authentication, Device Binding & Offline Session Guard

**Platform:** Android App (`apps/mobile/` — Flutter + Riverpod + GoRouter)  
**Modul Terkait:** `features/authentication/`, `features/device_registration/`, `core/security/`  
**Dokumen Acuan:** [03 — Sync Protocol](../../api/03_SYNC_PROTOCOL_SPECIFICATION.md) | [ERD](../..//database/ERD.md)

---

## 1. Ringkasan & Tujuan
Menangani autentikasi akun satpam, pendaftaran dan pengikatan (*binding*) satu perangkat Android pribadi, pengambilan data awal (*bootstrap*), serta penegakan aturan bahwa **mode offline hanya digunakan untuk melanjutkan sesi (`duty_session` / `patrol_session`) yang sudah dimulai saat online**.

---

## 2. Alur Utama Pengguna
1. **Login Online (`POST /api/v1/auth/login`)**
   - Satpam memasukkan `username` dan `password` (serta `email` opsional jika dikonfigurasi).
   - Server mengembalikan Sanctum Personal Access Token dan profil user (`role: guard`).
   - Token disimpan ke `flutter_secure_storage` (tidak pernah di SQLite atau `SharedPreferences`).
2. **Device Registration (`POST /api/v1/devices/register`)**
   - Aplikasi menghasilkan `installation_id` (UUID lokal saat instalasi) dan `device_uuid` jika belum ada, lalu mengirim metadata perangkat (`device_name`, `platform: android`, `manufacturer`, `model`, `app_version`, `fcm_token`).
   - Server mengikat 1 perangkat aktif per user.
3. **Bootstrap Awal (`GET /api/v1/bootstrap`)**
   - Aplikasi mengunduh *offline lease* bertanda tangan server, profil satpam, jadwal/assignment aktif, master lokasi, rute, *public QR keys*, kategori/prioritas insiden, dan `initial_change_cursor`.
   - Data disimpan atomik ke tabel `cached_*` di Drift (SQLCipher).
4. **Pembukaan Aplikasi Saat Offline**
   - Jika terdapat `duty_session` atau `patrol_session` lokal yang **sudah dimulai saat online** dan masih aktif, aplikasi mengizinkan masuk ke mode lanjutan sesi offline setelah verifikasi PIN/autentikasi perangkat lokal serta pengecekan masa berlaku *offline lease*.
   - Jika belum ada sesi aktif dan perangkat sedang *offline*, aplikasi **memblokir memulai shift/patroli baru** dan menampilkan pesan instruksi agar terhubung ke internet terlebih dahulu.

---

## 3. Aturan Bisnis & Keamanan
- **1 Perangkat Aktif:** Jika satpam login dari HP baru, server mencabut perangkat lama atau menolak registrasi sesuai kebijakan aktivasi supervisor.
- **Deteksi Pencabutan (`DEVICE_REVOKED`):** Saat perangkat kembali online dan menerima HTTP `401/403` dengan kode `DEVICE_REVOKED`, aplikasi langsung menghentikan *push* baru, mempertahankan data outbox lokal untuk ekspor/audit darurat, menghapus kredensial aktif, dan menampilkan layar status perangkat dicabut.
- **Penyimpanan Kunci:** Kunci SQLCipher dan materi kriptografi perangkat dilindungi oleh **Android Keystore** melalui `core/security/`.
- **Offline Lease Expiry (`OFFLINE_LEASE_EXPIRED`):** Jika masa berlaku *offline lease* habis di tengah kondisi *offline*, aktivitas yang sudah tercatat tetap diamankan di Drift, tetapi tindakan baru yang memerlukan otorisasi server dibatasi hingga perangkat kembali online.

---

## 4. Komponen Kode, Tabel & Endpoint
- **Flutter Layer:**
  - `features/authentication/{data,domain,presentation}`
  - `features/device_registration/{data,domain,presentation}`
  - `core/security/{secure_storage_service.dart,offline_permit_service.dart,device_identity_service.dart}`
- **Tabel Lokal (Drift):** `local_profile`, `local_device`, `cached_qr_keys`, `sync_metadata`.
- **Endpoint API:** `POST /api/v1/auth/login`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me`, `POST /api/v1/devices/register`, `POST /api/v1/devices/fcm-token`, `GET /api/v1/bootstrap`.

---

## 5. Penanganan Edge Case
- **Password Salah / Akun Nonaktif:** Tampilkan pesan error spesifik tanpa menghapus *outbox* lokal yang belum tersinkron milik perangkat tersebut.
- **Aplikasi Ditutup Paksa (*Force Close*):** Token tetap aman di `flutter_secure_storage`, dan sesi berjalan dipulihkan dari `local_duty_sessions` / `local_patrol_sessions`.
- **Token FCM Berubah:** Listener `onTokenRefresh` dari `firebase_messaging` memperbarui token ke server saat online atau menandainya untuk dikirim pada siklus sync berikutnya.

---

## 6. Acceptance Criteria
- [ ] Token bearer tersimpan di `flutter_secure_storage`, bukan SQLite/SharedPreferences.
- [ ] Login berhasil selalu diikuti registrasi perangkat & unduh `/bootstrap` sebelum masuk dashboard satpam.
- [ ] Perangkat offline tidak dapat memulai *duty session* atau *patrol session* baru dari kondisi belum aktif.
- [ ] Sesi yang sudah dimulai saat online dapat dibuka kembali setelah *force close* meskipun internet mati.
- [ ] Respons `DEVICE_REVOKED` langsung menghentikan sinkronisasi aktif dan mengunci akses operasional baru.
