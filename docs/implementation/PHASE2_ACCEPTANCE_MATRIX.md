# Phase 2 — Acceptance Matrix (Flutter Patrol App, Offline-First Core)

Tanggal pemeriksaan: 2026-12-09  
Metode: `flutter test` dan `flutter analyze` di `apps/mobile`, ditambah inspeksi source. Tidak ada perangkat Android fisik, kamera, GPS, atau model LiteRT dalam pemeriksaan ini. Tidak ada data/credential production yang dipakai.

## Ringkasan keputusan

- **Phase 2 software core: SELESAI dan terbukti otomatis.** `flutter test` lulus **182 test** (unit, widget, dan integration) dan `flutter analyze` melaporkan **No issues found**.
- **Belum dapat dibuktikan di lingkungan ini:** pengujian hardware Phase 0/5 (QR pencahayaan rendah, GPS indoor, WorkManager pada perangkat nyata), push FCM (Phase 3), dan model face embedding tervalidasi (Phase 4). Ini bukan gap kode Phase 2.
- **Doc drift:** `apps/mobile/README.md` sebelumnya menyebut aplikasi masih "Phase-0 PoC"; kenyataannya alur offline-first Phase 2 sudah ada dan teruji. README diperbarui.

## Status bukti

| Area | Ran / sumber | Hasil | Status |
|---|---|---|---|
| Mobile tests | `flutter test` di `apps/mobile` | **182 lulus** | Ran |
| Static analysis | `flutter analyze` | No issues found | Ran |
| Android build/device | - | Tidak dijalankan | Tidak diuji |
| Hardware QR/GPS/kamera/WorkManager | - | Butuh perangkat nyata | Tidak diuji (Phase 0/5) |

## Aktivitas Phase 2 (PROJECT_PLAN §7.1)

| Aktivitas | Status | Bukti |
|---|---|---|
| Arsitektur feature-first, Drift + SQLCipher | **PASS** | `lib/features/*` + `lib/core/*`; `core/database/app_database.dart` (Drift) dan `core/security/sqlcipher_helper.dart`; test "opens a database and keeps data across reopen". Catatan struktur: `lib/features/evidence` dan `lib/core/camera` masih placeholder; UI kamera ada di `lib/screens/camera_compress_screen.dart`. |
| Alur login dan tiket offline | **PASS** | `get_offline_ticket_usecase`; test "login caches the offline ticket for 24 hours", "extends ... 30 days with remember me", "logout clears the auth token, offline ticket and cached user". |
| Check-in/check-out duty session | **PASS** | `check_in_usecase` + integration Phase 2 (duty, patrol, checkout). |
| Daftar jadwal lokal | **PASS** | `features/schedule` + `features/master_sync`; integration "master sync". |
| Scan QR + validasi signature offline + aturan fixed/flexible | **PASS** | `core/crypto/qr_signature_verifier.dart` + test; `scan_checkpoint_usecase_test` termasuk "fixed route: rejects out-of-sequence scan" dan kasus flexible. |
| Foto ber-metadata GPS + SHA-256 | **PASS** | `take_checkpoint_photo_usecase.dart` menyisipkan GPS EXIF dan menghitung SHA-256 file final; integration menangkap foto, memeriksa file ada dan `sha256` terkirim ke media/outbox. |
| Outbox queue, idempotent sync, WorkManager | **PASS** | `features/sync` + `core/background/sync_worker.dart` (register periodic task dari `main.dart`); test "patrol event idempotency key unique constraint", "re-syncAll setelah synced: tak POST ulang (tanpa duplikat)", integration online/offline tanpa duplikasi. |

## NFR-01..07 (PROJECT_PLAN §7.2)

| ID | Status | Bukti |
|---|---|---|
| NFR-01 Internet mati saat patroli berjalan | **PASS** | Integration "alur offline: outbox tertahan saat offline lalu tersinkron tanpa ..."; event tetap tercatat lokal. |
| NFR-02 Event dan foto aman di SQLCipher + direktori internal | **PASS** | Koneksi SQLCipher terenkripsi; foto disimpan di app documents melalui `TakeCheckpointPhotoUseCase`. |
| NFR-03 Force close saat patroli | **PASS (storage)** | Test "opens a database and keeps data across reopen" membuktikan data bertahan setelah database ditutup dan dibuka lagi. Cold start pada perangkat nyata belum diinstrumentasi. |
| NFR-04 Sync idempoten setelah retry berulang | **PASS** | Unique constraint idempotency key; test re-sync tidak POST ulang; integration alur online/offline memeriksa tidak ada duplikasi. |
| NFR-05 Fixed route: tolak lompat urutan / titik luar rute | **PASS** | "fixed route: rejects out-of-sequence scan" pada usecase dan repository QR. |
| NFR-06 Flexible route tetap sah selama checkpoint wajib dikunjungi | **PASS** | Kasus flexible di `scan_checkpoint_usecase_test` dan `patrol_repository_qr_test`. |
| NFR-07 URGENT saat satpam offline | **PARTIAL** | Pull fallback, inbox urgent, acknowledge, dan sync insiden urgent diuji (integration "insiden urgent"). Push FCM belum ada; itu scope Phase 3 dan sudah dicatat di design. |

## Gap yang tersisa (bukan pekerjaan Phase 2 software)

1. **Hardware validation** (Phase 0/5): QR pencahayaan rendah, GPS indoor, kamera/kompresi pada perangkat nyata, WorkManager di Android nyata, SQLCipher cold start.
2. **FCM high-priority push** (Phase 3): pull fallback sudah bekerja.
3. **LiteRT face model** (Phase 4): enrollment dan matching sengaja dinonaktifkan sampai model tervalidasi tersedia; aplikasi tidak memberi hasil biometrik palsu.
4. **Struktur feature-first**: pindahkan UI kamera/evidence dari `lib/screens/` ke `lib/features/evidence` bila akan dirapikan; saat ini hanya placeholder.

## Batas evidence

- **Ran/otomatis:** `flutter test` (182), `flutter analyze` (bersih).
- **Tidak dijalankan:** build APK, install pada perangkat, akses kamera/GPS/QR nyata, WorkManager pada OS Android, LiteRT.
- **Keterbatasan:** test integration berjalan di host dengan dependency palsu/harness, bukan perangkat fisik. Status PASS hanya berlaku untuk lapisan software yang disebut di bukti.
