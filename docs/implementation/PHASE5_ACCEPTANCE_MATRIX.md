# Phase 5 — Acceptance Matrix (Pilot, Security Hardening & Go-Live)

Tanggal pemeriksaan: 2026-12-09  
Metode: inspeksi repo, test otomatis yang ada, dan konfigurasi infra. Tidak ada akses production, perangkat Android, atau layanan cloud dalam pemeriksaan ini.

## Ringkasan keputusan

- **Baseline hardening backend: sebagian selesai dan terbukti otomatis.** Security headers, rate limit API/auth, TrustProxies gated, `security:doctor`, dan template `.env.production.example` sudah ada dengan test.
- **Kesiapan operasional: SEBAGIAN.** Image produksi, compose, dan konfigurasi nginx sudah ada dan terbukti jalan; backup/restore dan monitoring masih placeholder.
- **Validasi lapangan: TIDAK DAPAT DIKERJAKAN di lingkungan ini.** Simulasi 3 perangkat, soak offline berkepanjangan, dan audit MASVS pada perangkat nyata butuh hardware dan akses luar.
- **Pelatihan supervisor/satpam: BELUM ADA materi.**

## Status bukti

| Area | Ran / sumber | Hasil | Status |
|---|---|---|---|
| Backend hardening | `SecurityHardeningTest` + suite server | 145 test / 728 assertions lulus | **PASS (slice)** |
| Security headers | `app/Http/Middleware/SecurityHeaders.php` | X-Content-Type-Options, X-Frame-Options, Referrer-Policy; HSTS hanya saat HTTPS | Ran |
| Rate limiting | `routes/api.php` | `throttle:api` global, `throttle:auth` pada login | Ran |
| Health endpoint | `bootstrap/app.php` | `/up` tersedia di luar grup API | Ran |
| Production gate | `SecurityDoctorCommand`, `.env.production.example` | `security:doctor` menolak debug/wildcard proxy/key placeholder | Ran (test) |
| Deployment | `infra/deployment/*`, `infra/docker/compose.production.yaml` | Dockerfile server + dashboard, compose produksi, README deploy | **PARTIAL** (belum ada deploy/CI/CD nyata) |
| Reverse proxy | `infra/reverse-proxy/nginx/default.conf` | FastCGI ke `api:9000`, security headers, `nginx -t` lulus di image | **PARTIAL** (belum live) |
| Build image | `docker build` tiga target | api **215 MB**, web **73.6 MB**, dashboard **75.1 MB**; ketiganya berhasil dijalankan (Laravel boot, nginx valid, dashboard HTTP 200) | **PASS (lokal)** |
| Monitoring | `infra/monitoring`, `GET /api/v1/health` | Probe liveness/readiness/dashboard, healthcheck container, log rotation, service Uptime Kuma; belum ada alert live | **PARTIAL** |
| Backup & restore | `infra/backup` | Script PG + MinIO, README, dan drill PG ke DB scratch dengan jumlah baris identik | **PARTIAL** (MinIO belum didrill; jadwal belum dipasang) |
| Offline soak & recovery | Integration test offline-first mobile | 185 test mobile lulus | **PARTIAL** (bukan soak multi-jam) |
| Simulasi 3 perangkat Android | - | Tidak dijalankan | **BLOCKED (hardware)** |
| Audit OWASP MASVS | `docs/implementation/MASVS_SELF_AUDIT.md` | Self-audit statis; P1: dead code dihapus, pinning hook + test, 13 dependency di-upgrade; P2: script rilis ter-obfuscate + root detector; sisa: anti-tamper/anti-debug, upgrade mayor, audit independen | **PARTIAL** |
| Pelatihan supervisor/satpam | - | Tidak ada materi | **OPEN** |
| Dependency audit | `npm audit --omit=dev` | 0 vulnerability produksi setelah jsPDF 4.x; `composer audit` belum dijalankan | **PARTIAL** |

## Kriteria Phase 5 (PROJECT_PLAN §7.1)

| Aktivitas | Status | Yang dibutuhkan untuk menutup |
|---|---|---|
| Simulasi lapangan minimal 3 perangkat berbeda kelas | **BLOCKED** | Perangkat entry/mid/flagship + build APK; catat model, Android version, build ID |
| Skenario offline berkepanjangan & pemulihan koneksi | **PARTIAL** | Soak test multi-jam di perangkat, putus/sambung jaringan, force close, verifikasi outbox dan idempotensi |
| Uji backup & restore PostgreSQL + S3/MinIO | **OPEN** | Script backup/restore + drill terjadwal + verifikasi checksum; uji di DB terisolasi, bukan `security_patrol` |
| Audit OWASP MASVS | **OPEN** | Checklist MASVS per kategori, bukti temuan, severity, dan rencana remediasi |
| Pelatihan supervisor dan satpam | **OPEN** | Materi pelatihan, runbook operasional, dan daftar hadir |
| Output: siap operasional penuh | **OPEN** | Bergantung pada seluruh item di atas |

## Prioritas gap yang bisa dikerjakan sekarang

1. **Backup & restore PostgreSQL + MinIO** dengan script, dokumentasi, dan drill pada database terisolasi.
2. **Konfigurasi deployment**: nginx reverse proxy, unit server/worker, health probe `/up`, dan template environment.
3. **Monitoring**: probe `/up`, alert dasar, dan log rotation.
4. **Checklist MASVS** sebagai dokumen self-audit dengan status per kontrol.
5. **Materi pelatihan** singkat untuk supervisor dan satpam.
6. **Composer audit** pada dependency PHP.

Item hardware (simulasi 3 perangkat, soak test nyata, MASVS dinamis) tetap di luar jangkauan lingkungan ini dan harus dicatat sebagai blocker, bukan PASS.

## Batas evidence

- **Ran/otomatis:** suite server 145/728, suite mobile 185, suite dashboard 52, build dashboard.
- **Tidak dijalankan:** deployment ke server, backup/restore nyata, monitoring, audit MASVS dinamis, uji perangkat.
- **Privasi:** hanya repo lokal dan database uji terisolasi; tidak memakai credential production.
