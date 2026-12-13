# SDD ledger - plan: docs/superpowers/plans/2026-12-08-phase5-backend-hardening-baseline.md

Konvensi (repo BUKAN git): "commit" tiap task = update ledger ini + jalankan suite terpengaruh tetap hijau + `php artisan config:clear`. Script git (task-start/task-done/review-package) TAK dipakai.
Baseline: `php artisan test` = 97 tests / 466 assertions HIRAU (Postgres security_patrol_test @ 127.0.0.1:5433).
DB: `docker compose -f infra/docker/compose.yaml up -d postgres` (5433).

## Pre-flight conflict scan
- Row 1 (T1->T3): Task 1 edit `bootstrap/app.php` (append SecurityHeaders); Task 3 edit file sama (blok trustProxies gated). Temuan: appenditive, tak ada konflik. Ruling: Task 3 dijalankan SETELAH Task 1, blok trustProxies di-insert di bawah baris append Task 1.
- Row 2 (T1->T4): Task 1 buat `config/security.php` (key `security.hsts`); Task 4 doctor konsumsi `config('security.hsts')`. Temuan: nama key konsisten. Ruling: tak perlu ubah; keduanya pakai `security.hsts`.
- Row 3 (T1->T2,T3,T4): `tests/Feature/Security/SecurityHardeningTest.php` dibuat Task 1, di-append Task 2/3/4. Temuan: 1 file shared. Ruling: urutan T1->T2->T3->T4, tiap task tambah metode di file yang sama.
- Row 4 (T2 internal): `routes/api.php` grup v1 dapat `throttle:api` (120/mnt) + login dalam grup dapat `throttle:auth` (10/dtk) -> double-throttle. Temuan: auth lebih ketat, trigger duluan. Ruling: diterima; test 429 mem-pin perilaku auth, api limit jauh di atas.

Task 1: complete - `app/Http/Middleware/SecurityHeaders.php` (nosniff, X-Frame-Options DENY, Referrer-Policy, Cache-Control no-store, Pragma, HSTS gated `config('security.hsts')`) + `config/security.php` (hsts = `env('APP_HSTS', APP_ENV==='production')`) + register `$middleware->append(SecurityHeaders::class)` di `bootstrap/app.php`. `SecurityHardeningTest` 2 metode (headers + HSTS-on). Ruling: Cache-Control di-merge symfony header bag dgn layer session (statefulApi) jadi nilai final `must-revalidate, no-cache, no-store, private`; test pin property `str_contains(no-store)` bukan exact string. Suite penuh `php artisan test` 99 PASS (97 baseline + 2), tak ada regresi.

Task 2: complete - `config/rate-limiting.php` (limits.api=120/mnt, auth=10/dtk, angka mentah env-tunable) + `routes/api.php` grup `v1` -> `->middleware('throttle:api')` + login -> `throttle:auth`. Ruling: versi framework ini TIDAK auto-wire `config/rate-limiting` ke `RateLimiter::limiter()` (baca dari `$limiter->limiters`); named limiter wajib didaftarkan `RateLimiter::for('api'|'auth', fn() => Limit::perMinute/perSecond(int config(...)))` di `AppServiceProvider::boot()` (closure deferred baca config saat request -> test bisa override angka). `SecurityHardeningTest` +3 (global-api throttle 429 via override api=5, login 429 + code, under-limit tak 429). 429 masuk via exception renderer existing (HttpExceptionInterface + api/*), tak ubah `withExceptions`. Suite penuh `php artisan test` 102 PASS (97 baseline + 5 Security), tak ada regresi global throttle.

Task 3: complete - `bootstrap/app.php` tambah blok `TrustProxies` gated: `TRUSTED_PROXIES` env (CSV CIDR) -> `$middleware->trustProxies(at: array)`; default kosong = tak ada proxy di-trust (aman). `SecurityHardeningTest` +1 `test_trust_proxies_disabled_by_default` (guard: `X-Forwarded-For` tak mengubah `request()->ip()` saat default; fail bila `trustProxies('*')` dipasang tanpa gate). Suite penuh `php artisan test` 103 PASS (97 baseline + 6 Security), tak ada regresi.

Task 4: complete - `.env.production.example` (APP_ENV=production, APP_DEBUG=false, SESSION_SECURE_COOKIE=true, APP_HSTS=true, TRUSTED_PROXIES warning no `*`, CORS/rate-limit/DB placeholders) + `SecurityDoctorCommand` artisan `security:doctor` (exit non-zero bila APP_ENV bukan production; di prod exit 1 jika APP_KEY placeholder/invalid, TRUSTED_PROXIES wildcard, APP_DEBUG=true, secure session false, HSTS off; exit 0 jika aman) + tests template/doctor fail/pass.

Task 5: full suite was 106 PASS before review fixes; post-review final verification pending below.

## Review findings / fixes (fresh review 2026-12-08)
- Important fixed: reject `TRUSTED_PROXIES=*` in doctor. Test `test_security_doctor_fails_when_trusting_all_proxies_in_production` RED (received exit 0) -> GREEN (exit 1).
- Important fixed: `Cache-Control: no-store` only on `/api/*` JSON; web response retains normal cache policy. Test `test_web_response_does_not_receive_api_no_store_policy` RED -> GREEN; API JSON test remains green.
- Important fixed: `security:doctor` fails outside production and validates non-placeholder 32-byte APP_KEY. Tests `test_security_doctor_fails_outside_production`, `...app_key_is_placeholder`, `...app_key_has_invalid_length` RED -> GREEN.
- Minor fixed: `TRUSTED_PROXIES` parser trims whitespace and drops empty CSV entries; verified `TRUSTED_PROXIES=' 10.0.0.1, 10.0.0.2 ,, '` via `php artisan config:show security.trusted_proxies` => `['10.0.0.1','10.0.0.2']`.
- Minor fixed: `SecurityHeaders` removes stale `Strict-Transport-Security` when HSTS flag is false. Test `test_hsts_header_is_removed_when_flag_off` RED -> GREEN.
- Important fixed: `.env.production.example` was ignored by `.env*`; added root `.gitignore` exception `!apps/server/.env.production.example`. Test template asserts ignore rule; `git check-ignore` verifies file is visible to Git.
- Review found ledger path mismatch; canonical ledger is this `phase5-backend-hardening-baseline/progress.md`, corrected plan path.
- Ruling: Doctor non-production now exits FAILURE (instead of informational SUCCESS) because exit 0 looked like go-live approval; cost if wrong: local invocation is non-zero, but output explains production is required.
- Ruling: Cache-Control no-store is scoped to API JSON, not all responses; cost if wrong: non-JSON API payload with sensitive data isn't covered by this cache header.
- Ruling: Proxy parser reads env directly during `withMiddleware` bootstrap because `config()` is not bound yet; cost if wrong: parsing only tracks process env and expects env to be present at application boot.

Verification after review fixes: `php artisan config:clear && php artisan test` => 112 PASS, 502 assertions (97 baseline + 15 Security), duration 9.3s. Proxy CSV boot check `TRUSTED_PROXIES=' 10.0.0.1, 10.0.0.2 ,, ' php artisan route:list --path=up` exit 0; config parser check yields normalized CIDRs. `git check-ignore` exit 1 confirms production template is trackable. Follow-up reviewer session `ses_dab6b4cc4ffem464ez3Uon1dEw` pending.
