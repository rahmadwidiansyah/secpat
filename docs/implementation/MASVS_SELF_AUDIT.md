# OWASP MASVS Self-Audit

Tanggal: 2026-12-09  
Lingkup: aplikasi Flutter Android `apps/mobile`. Backend Laravel dicatat terpisah sebagai baseline hardening, bukan bagian MASVS.  
Metode: inspeksi kode, konfigurasi Android, dan test otomatis yang ada. `flutter analyze` bersih; `flutter test` lulus. Tidak ada pengujian dinamis pada perangkat nyata dalam audit ini.

## Ringkasan

| Status | Jumlah | Keterangan |
|---|---|---|
| PASS | 8 | Penyimpanan terenkripsi, secure storage, auth offline, permission minimal, host activity tunggal, analisis statis bersih |
| PARTIAL | 5 | Pinning TLS, dependency freshness, dead code PoC, key management, obfuscation |
| OPEN | 3 | Root/jailbreak detection, anti-tamper, anti-debugging |
| FIXED saat audit | 1 | `android:allowBackup` default `true` |
| BLOCKED | 1 | Biometrik (model LiteRT belum tersedia) |

## MASVS-STORAGE

| Kontrol | Status | Bukti |
|---|---|---|
| Data sensitif di penyimpanan kredensial sistem | **PASS** | SQLCipher untuk database; kunci DB dan token di `FlutterSecureStorage` dengan `AndroidOptions(encryptedSharedPreferences: true)` (`core/security/secure_storage.dart:36-45`) |
| Tidak ada backup data sensitif | **FIXED** | Manifest sebelumnya tidak menyetel `allowBackup` (default `true`). Kini `android:allowBackup="false"` dan dipin oleh `test/core/security/android_manifest_test.dart` |
| Data sensitif tidak tersimpan tanpa sengaja | **PARTIAL** | Layar PoC lama (`lib/screens/incident_report_screen.dart`, `poc_home.dart`) menyimpan outbox insiden ke `SharedPreferences` plaintext. Layar ini tidak lagi terhubung dari `app.dart`, tetapi masih ada di build. Rekomendasi: hapus atau pindahkan ke Drift terenkripsi |

## MASVS-CRYPTO

| Kontrol | Status | Bukti |
|---|---|---|
| Kriptografi sesuai praktik | **PASS** | `cryptography`/`crypto`; verifikasi signature QR Ed25519 (`core/crypto/qr_signature_verifier.dart`) dengan test; tidak ada secret hardcoded yang ditemukan |
| Manajemen kunci | **PARTIAL** | Kunci template wajah di `LocalFaceTemplateVault` dan kunci SQLCipher di secure storage. Rotasi/batas masa berlaku kunci lokal belum didokumentasikan |

## MASVS-AUTH

| Kontrol | Status | Bukti |
|---|---|---|
| Protokol autentikasi | **PASS** | Sanctum token/session; tiket offline punya masa berlaku 24 jam (30 hari dengan remember me) dan dibersihkan saat logout (`test/features/auth/...`) |
| Manajemen sesi | **PASS** | Token dan tiket offline dihapus saat logout; device binding di server |
| Biometrik | **BLOCKED** | Enrollment/matching wajah dinonaktifkan sampai model LiteRT tervalidasi; aplikasi tidak memberi hasil biometrik palsu |

## MASVS-NETWORK

| Kontrol | Status | Bukti |
|---|---|---|
| TLS untuk semua trafik | **PASS** | Base URL default `https://api.secpat.example.com` (`core/network/api_client.dart:14-18`); `usesCleartextTraffic` tidak diaktifkan |
| Certificate pinning / defense-in-depth | **OPEN** | Tidak ada `SecurityContext`, pin, atau `badCertificateCallback` di Dio (`grep` kosong). Rekomendasi: pin sertifikat API produksi atau minimal tolak sertifikat tidak valid secara eksplisit |

## MASVS-PLATFORM

| Kontrol | Status | Bukti |
|---|---|---|
| Permission minimal dan runtime | **PASS** | Manifest hanya `CAMERA`, `ACCESS_FINE_LOCATION`, `INTERNET`; permission diminta saat dipakai |
| IPC / komponen terekspos | **PASS** | Hanya `MainActivity` dengan `exported="true"` sebagai launcher; tidak ada service/receiver terekspos |
| Deep link / URL masuk | **N/A** | Tidak ada intent-filter deep link |

## MASVS-CODE

| Kontrol | Status | Bukti |
|---|---|---|
| Dependency mutakhir dan aman | **PARTIAL** | `pubspec.lock` ada; `flutter pub outdated` belum dijalankan. Server/npm sudah diaudit terpisah (`npm audit --omit=dev` bersih) |
| Validasi input | **PASS** | Validasi payload QR, JSON event, dan checklist; test menolak QR tampered/kedaluwarsa |
| Tidak ada artefak debug / secret | **PARTIAL** | `flutter analyze` bersih dan tidak ada secret hardcoded. Layar PoC `sqlcipher_screen.dart` dan `camera_compress_screen.dart` masih ada (tidak terhubung); idealnya dihapus dari build rilis |

## MASVS-RESILIENCE

| Kontrol | Status | Bukti |
|---|---|---|
| Deteksi root/jailbreak | **OPEN** | Belum ada |
| Anti-tamper | **OPEN** | Belum ada (signature check / integritas APK) |
| Obfuscation | **OPEN** | Build rilis belum dikonfigurasi `--obfuscate --split-debug-info` |
| Anti-debugging | **OPEN** | Belum ada |

Kontrol resilience biasanya bukan syarat rilis awal, tetapi harus diputuskan sebelum go-live. Catat sebagai keputusan produk.

## Backend (di luar MASVS, baseline Phase 5)

- Security headers, rate limit API/auth, TrustProxies gated, `security:doctor`, audit log.
- Tidak menyimpan embedding/template wajah; `similarity_score` tidak dikirim ke client.
- Detail: `docs/implementation/PHASE5_ACCEPTANCE_MATRIX.md` dan `docs/superpowers/specs/2026-12-08-phase5-backend-hardening-baseline-design.md`.

## Status remediasi (2026-12-09)

- **P1 certificate pinning:** hook pinning SHA-256 ditambahkan di `core/network/certificate_pinning.dart` dan dipasang ke Dio lewat `API_CERT_SHA256`. Teruji unit (normalisasi + pencocokan digest). Batas: fingerprint perlu disuplai saat build, dan ini menutup rantai TLS yang tidak dipercaya, bukan SPKI pinning penuh.
- **P1 dead code:** `lib/poc_home.dart`, seluruh `lib/screens/`, dan widget test-nya dihapus; `flutter analyze` bersih.
- **P1 dependency:** `flutter pub outdated` dijalankan. `flutter pub upgrade` memperbarui 13 dependency dalam constraint (semua test lulus). Upgrade mayor dan `sqlcipher_flutter_libs` (EOL) masih perlu ditindak lanjuti dengan uji perangkat.
- **P2 obfuscation:** `tool/build_release.sh` membangun APK rilis dengan `--obfuscate --split-debug-info`, API base URL, dan pin opsional.
- **P2 root detection:** `core/security/root_detection.dart` (path `su`, framework hooking di `/proc/self/maps`) dengan unit test. Integrasi sebagai peringatan UI masih follow-up.
- **P2 anti-tamper / anti-debugging:** ditunda; butuh Play Integrity atau channel native dan kunci signing produksi, tidak dapat divalidasi di lingkungan ini.
- **P3 biometric:** tetap BLOCKED sampai model LiteRT tervalidasi.

## Prioritas remediasi

1. **P1** - Certificate pinning API produksi; hapus layar PoC yang tidak terpakai; jalankan `flutter pub outdated` dan tinjau advisory.
2. **P2** - Obfuscation build rilis, root detection, dan anti-tamper sebelum go-live; dokumentasikan keputusan.
3. **P3** - Aktifkan biometric setelah model LiteRT tervalidasi (Phase 4).

## Batas evidence

- Audit statis berbasis repositori, bukan uji dinamis atau audit MASVS independen.
- Perangkat Android nyata, MobSF, dan pengujian runtime belum dijalankan.
