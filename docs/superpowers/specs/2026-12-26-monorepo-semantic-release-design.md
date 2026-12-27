# Desain Monorepo Semantic Release Terpadu (`v*`) dengan `semantic-release-bot`

**Tanggal:** 2026-12-26
**Status:** Sudah diimplementasikan dan diverifikasi lokal (menunggu push baseline tag + commit ke `origin/main`)

## Tujuan & Latar Belakang

Saat ini proses rilis terpecah menjadi dua mekanisme yang tidak sinkron:
1. [release.config.cjs](file:///home/widi/Belajar/Magang/SecPat/release.config.cjs) dan [android-release.yml](file:///home/widi/Belajar/Magang/SecPat/.github/workflows/android-release.yml) menjalankan `semantic-release` hanya untuk `scope: 'mobile'` (tag `mobile-v*`, terakhir `mobile-v0.3.1`), dan belum memakai `@semantic-release/changelog` maupun `@semantic-release/git`. Akibatnya tidak ada `CHANGELOG.md`, tidak ada commit bump versi otomatis, dan akun `semantic-release-bot` belum muncul di daftar **Contributors** GitHub.
2. [release.yml](file:///home/widi/Belajar/Magang/SecPat/.github/workflows/release.yml) untuk image Docker mono GHCR dan artefak rilis `v*` masih bergantung pada push tag `v*` manual (terakhir `v0.2.2`) serta commit bump versi manual (`chore(release): set version references to v0.2.2`).

**Tujuan:**
- Menyatukan rilis seluruh monorepo (`server`, `dashboard`, `mobile`, `infra`, dan paket terkait) ke satu pipeline `semantic-release` dengan format tag `v${version}` (`vMAJOR.MINOR.PATCH`).
- Mengaktifkan `@semantic-release/changelog` dan `@semantic-release/git` agar setiap rilis otomatis memperbarui `CHANGELOG.md` serta seluruh referensi versi di monorepo dan men-commit ke `main` atas nama `semantic-release-bot` sehingga tercatat di Contributors GitHub.
- Membangun & memverifikasi Android APK + `update-manifest.json` + `SHA256SUMS.txt`, membangun & mendorong Mono Docker Image ke GHCR, serta mempublikasikan satu GitHub Release `v*` secara otomatis saat ada rilis baru.
- Menjaga kompatibilitas penuh dengan In-App OTA Updater Android ([AndroidUpdateService.php](file:///home/widi/Belajar/Magang/SecPat/apps/server/app/Services/Mobile/AndroidUpdateService.php)) dan menjaga `versionCode` tetap naik secara monoton di atas `mobile-v0.3.1` (`3001`).

**Non-goal:**
- Tidak merotasi keystore produksi Android atau mengubah package ID `com.tvri.security`.
- Tidak mempublikasikan paket ke npm registry, pub.dev, atau Google Play Store.
- Tidak mengubah aturan `commitlint` untuk PR/push selain memastikan commit bot (`chore(release): vX.Y.Z [skip ci]`) valid dan tidak memicu loop CI.

**Anti-goal:**
- Jangan mempublikasikan GitHub Release jika build/verifikasi APK atau build/push Docker image gagal.
- Jangan sampai `semantic-release` menghasilkan versi dengan `versionCode <= 3001` (`mobile-v0.3.1`), yang akan ditolak Android sebagai downgrade.
- Jangan memicu infinite CI loop dari commit yang dibuat `semantic-release-bot`.

## Pendekatan yang Dipertimbangkan

1. **Satu pipeline Semantic Release monorepo (`v*`) terpadu (Dipilih):**
   - Semua commit Conventional Commits (`feat`, `fix`, `perf`, `BREAKING CHANGE`, scope apa pun maupun tanpa scope) pada branch `main` dianalisis oleh satu konfigurasi `semantic-release` (`tagFormat: 'v${version}'`).
   - Satu workflow (`.github/workflows/release.yml`, menggantikan `.github/workflows/android-release.yml`) mengelola changelog, bump versi monorepo oleh `semantic-release-bot`, build/verifikasi APK, build/push Mono Docker Image ke GHCR, dan publikasi GitHub Release.
   - `AndroidUpdateService.php` diperbarui agar menerima tag `v*` maupun tag lama `mobile-v*` (memilih `version_code` tertinggi dengan manifest valid).
   - *Tradeoff:* Satu versi terpadu untuk seluruh komponen monorepo; konsekuensinya setiap rilis `server`/`dashboard` juga ikut membangun & merilis APK dan Docker image.
2. **Dua jalur Semantic Release terpisah (`v*` untuk monorepo/Docker + `mobile-v*` khusus `mobile`):**
   - Jalur terpisah untuk server/dashboard/Docker dan mobile.
   - *Tradeoff:* Menghindari build APK saat hanya backend berubah, namun menimbulkan dua seri versi terpisah dan dua jenis commit rilis bot.

## Kendala & Kompatibilitas

1. **Transisi baseline versi (`v0.2.2` + `mobile-v0.3.1` → `v0.4.0+`):**
   - Di repository saat ini sudah ada tag `mobile-v0.3.1` pada commit `bcc4b7e` (`versionCode = 3001`), sedangkan tag `v*` terakhir adalah `v0.2.2` pada `60bc8fe`.
   - Agar `semantic-release` (`tagFormat: 'v${version}'`) tidak menghitung rilis berikutnya sebagai `v0.2.3` (`versionCode = 2003 <= 3001`), baseline tag `v0.3.1` harus ditancapkan pada commit `bcc4b7e` (leluhur langsung `main`), atau workflow/guard menolak rilis jika `v0.3.1` belum ada di `bcc4b7e` dan `versionCode <= 3001`.
   - Dengan `v0.3.1` di `bcc4b7e`, commit `feat(...)` yang sudah ada setelah `bcc4b7e` (mis. `0b16c5f`, `59eaf6f`) membuat rilis otomatis pertama langsung menjadi `v0.4.0` (`versionCode = 4000 > 3001`).
   - Tag `v0.3.1` dibuat sekali secara manual sebagai annotated tag pada commit `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40` dan di-push sebelum workflow rilis pertama berjalan.
2. **Author & izin push `semantic-release-bot`:**
   - Semantic-release core mengisi default `GIT_AUTHOR_*`/`GIT_COMMITTER_*` dengan `semantic-release-bot <32174276+semantic-release-bot@users.noreply.github.com>`; email noreply GitHub ini terhubung ke akun bot resmi sehingga commit terhitung di Contributors.
   - Workflow menetapkan variabel tersebut secara eksplisit dan memakai token `secrets.RELEASE_TOKEN || secrets.GITHUB_TOKEN` (dengan `permissions: contents: write, packages: write`) serta `actions/checkout` `fetch-depth: 0` + `persist-credentials: true`. GHCR login memakai `GITHUB_TOKEN` agar izin `packages: write` selalu tersedia.
3. **Pencegahan infinite CI loop & aturan `commitlint`:**
   - Commit dari `@semantic-release/git` memakai pesan `chore(release): v${nextRelease.version} [skip ci]` tanpa body release notes (release notes ada di `CHANGELOG.md` dan GitHub Release). Header tersebut memenuhi `commitlint.config.cjs` (`header-max-length <= 120`, tipe `chore`, scope `release`), tidak memicu rilis baru di `commit-analyzer` (`chore` -> `release: false`), dan `[skip ci]` menghentikan re-trigger GitHub Actions.
4. **Toolchain & dependensi:**
   - Node.js 26 (`semantic-release` v26), tambahan devDependencies `@semantic-release/changelog` dan `@semantic-release/git` di root `package.json` + `package-lock.json`.
   - Java 17 (Temurin), Flutter `3.47.4` stable, Docker Buildx + login `ghcr.io`.
5. **Urutan lifecycle semantic-release & kegagalan Docker:**
   - `prepare` plugin berjalan berurutan sesuai konfigurasi: `@semantic-release/changelog` menulis `CHANGELOG.md`, lalu `@semantic-release/exec` `prepareCmd` menjalankan baseline check, bump versi, build/verifikasi APK, generate manifest, dan build/push Docker image.
   - Setelah semua `prepare` selesai, `@semantic-release/git` membuat commit rilis dan push branch, lalu core membuat/push tag `v*`, lalu `@semantic-release/github` membuat GitHub Release dan mengunggah aset.
   - Karena build APK dan build/push Docker berjalan di `prepareCmd` (sebelum commit/tag/release), kegagalan salah satunya membatalkan rilis sebelum tag atau GitHub Release dibuat. Tidak ada `publishCmd` terpisah.
   - Mode `--dry-run` melewati seluruh step `prepare` dan `publish`, sehingga aman untuk verifikasi aturan/rilis tanpa build atau perubahan file.

## Arsitektur & Komponen yang Diubah

### 1. Aturan & Plugin `release.config.cjs`

- `branches: ['main']`, `tagFormat: 'v${version}'`.
- Urutan plugin:
  1. `@semantic-release/commit-analyzer` (`preset: 'conventionalcommits'`):
     - `breaking: true` -> `major`
     - `revert: true` / `type: 'revert'` -> `patch`
     - `type: 'feat'` -> `minor`
     - `type: 'fix'` -> `patch`
     - `type: 'perf'` -> `patch`
     - Tipe housekeeping/non-rilis (`docs`, `test`, `chore`, `ci`, `build`, `style`, `refactor`) -> `release: false` (eksplisit agar commit `chore(release): ...` atau housekeeping tidak pernah merilis).
  2. `@semantic-release/release-notes-generator` (`preset: 'conventionalcommits'`, section berbahasa Indonesia: Fitur baru, Perbaikan bug, Optimasi, Revert; tipe lain disembunyikan).
  3. `@semantic-release/changelog` (`changelogFile: 'CHANGELOG.md'`).
  4. `@semantic-release/exec`:
     - `prepareCmd`: `bash scripts/release/prepare-monorepo-release.sh "${nextRelease.version}" "${nextRelease.gitTag}"`
       1. Validasi baseline & monotonisitas `versionCode` via `check-release-baseline.sh`.
       2. Sinkronkan file versi monorepo via `bump-monorepo-versions.mjs`.
       3. Build & verifikasi Android APK universal + `update-manifest.json` + `SHA256SUMS.txt` ke `release-dist/`.
       4. Build & push Mono Docker Image ke GHCR via `publish-docker-mono.sh` (`ghcr.io/${repo}:v${version}`, `:${version}`, `:${major}.${minor}`, `:latest`).
  5. `@semantic-release/git`:
     - `message`: `chore(release): v${nextRelease.version} [skip ci]`
     - `assets`:
       - `CHANGELOG.md`
       - `package.json`
       - `apps/dashboard/package.json`
       - `apps/dashboard/src/lib/apkRelease.ts`
       - `apps/mobile/pubspec.yaml`
       - `apps/mobile/lib/core/theme/app_tokens.dart`
       - `infra/docker/compose.mono.yaml`
       - `infra/docker/.env.mono.example`
  6. `@semantic-release/github`:
     - Mengunggah 3 aset dari `release-dist/`: `tvri-security-android-universal.apk`, `update-manifest.json`, `SHA256SUMS.txt`, dengan `successComment: false`, `failComment: false`, `releasedLabels: false`.

### 2. Script Rilis (`scripts/release/`)

- **Baru — `scripts/release/bump-monorepo-versions.mjs` (dipanggil oleh `prepare-monorepo-release.sh`):**
  - Menerima `<version> <versionCode> <tag> [rootDir]` (validasi `tag === v${version}`; `rootDir` default root repo, dipakai untuk test).
  - Memperbarui secara deterministik:
    - `package.json`: `"version": "<version>"`
    - `apps/dashboard/package.json`: `"version": "<version>"`
    - `apps/dashboard/src/lib/apkRelease.ts`: `FALLBACK_APK_RELEASE.tag = "<tag>"` dan `.url = "https://github.com/<repo>/releases/download/<tag>/tvri-security-android-universal.apk"`
    - `apps/mobile/pubspec.yaml`: `version: <version>+<versionCode>`
    - `apps/mobile/lib/core/theme/app_tokens.dart`: `const String appVersion = '<version>';`
    - `infra/docker/compose.mono.yaml`: `${SECPAT_VERSION:-<tag>}`
    - `infra/docker/.env.mono.example`: `SECPAT_VERSION=<tag>` dan contoh perintah `docker run --rm ghcr.io/...:<tag>`
  - Idempoten, memvalidasi setiap file target benar-benar cocok setelah ditulis, dan tidak mengubah `package-lock.json` agar diff commit bot tetap ringkas.
- **Baru — `scripts/release/prepare-monorepo-release.sh`:**
  - Orkestrasi `prepareCmd`: bersihkan `release-dist/`, jalankan `check-release-baseline.sh "${VERSION}"`, jalankan `bump-monorepo-versions.mjs`, jalankan `build-android-release.sh`, jalankan `generate-update-manifest.sh`, lalu jalankan `publish-docker-mono.sh`.
- **Baru — `scripts/release/publish-docker-mono.sh`:**
  - Menjalankan `docker buildx build` untuk `infra/deployment/mono/Dockerfile` (`context: .`, `platform: linux/amd64`, `build-arg VITE_API_BASE_URL=/api/v1`, cache GHA) dengan tag `ghcr.io/${repo}:v${version}`, `:${version}`, `:${major}.${minor}`, `:latest`.
  - Default push (`SECPAT_PUSH_DOCKER=true`); `SECPAT_PUSH_DOCKER=false` memakai `--load` untuk uji build lokal.
- **Baru — `scripts/release/test-bump-monorepo-versions.mjs`:** uji bump script pada salinan fixture sementara (update semua file, idempoten, tolak tag/versi tidak valid).
- **Dihapus — `scripts/release/prepare-android-release.sh`:** digantikan `prepare-monorepo-release.sh`.
- **Diperbarui — `scripts/release/check-release-baseline.sh`:**
  - Memvalidasi tag baseline `v0.3.1` menunjuk commit `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40` (`release/android-update-policy.json`).
  - Memindai semua tag untuk `tag_prefix` (`v`) dan `legacy_tag_prefixes` (`mobile-v`) dari policy; tiap keluarga harus SemVer valid & monoton, dan `NEXT_CODE` harus lebih besar dari seluruh tag serta `> minimum_next_version_code_exclusive` (`3001`).
- **Diperbarui — `release/android-update-policy.json`:**
  - `tag_prefix`: `"v"`, `legacy_tag_prefixes`: `["mobile-v"]`.
  - `baseline`: `{ "tag": "v0.3.1", "version": "0.3.1", "commit": "bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40", "minimum_next_version_code_exclusive": 3001 }`.
- **Diperbarui — `scripts/release/generate-update-manifest.sh`:**
  - Membaca `tag_prefix` (`v`) dari `release/android-update-policy.json` sehingga validasi `TAG == "v${VERSION}"` cocok; tidak perlu perubahan logika lain.
- **Diperbarui — `scripts/release/test-release-rules.mjs`:**
  - Memverifikasi `tagFormat === 'v${version}'`, plugin changelog/exec/git/github beserta asset & pesan commit bot, serta aturan SemVer untuk semua scope/tanpa scope dan semua tipe housekeeping.

### 3. Workflow GitHub Actions (`.github/workflows/`)

- Konsolidasi ke **satu workflow**: [release.yml](file:///home/widi/Belajar/Magang/SecPat/.github/workflows/release.yml) (hapus [android-release.yml](file:///home/widi/Belajar/Magang/SecPat/.github/workflows/android-release.yml) agar tidak ada dua workflow release bertabrakan pada `push` ke `main`).
- Trigger: `push` ke `main` dan `workflow_dispatch` (input `api_base_url`; tanpa `push_image` — setiap rilis selalu membangun & mendorong Docker image).
- Concurrency: `group: monorepo-release-${{ github.ref }}`, `cancel-in-progress: false`.
- Permissions: workflow default `contents: read`; job release `contents: write`, `packages: write`.
- Env identitas bot eksplisit: `GIT_AUTHOR_NAME=GIT_COMMITTER_NAME=semantic-release-bot`, `GIT_AUTHOR_EMAIL=GIT_COMMITTER_EMAIL=32174276+semantic-release-bot@users.noreply.github.com`.
- Urutan step: Checkout (`fetch-depth: 0`, `persist-credentials: true`, token `${{ secrets.RELEASE_TOKEN || secrets.GITHUB_TOKEN }}`) -> Setup Node 26 -> Setup Java 17 -> Setup Flutter `3.47.4` -> Setup Docker Buildx -> Login GHCR (`GITHUB_TOKEN`) -> `npm ci` -> Verify baseline tag `v0.3.1` & signing cert SHA-256 -> `flutter pub get` -> `npx semantic-release --config release.config.cjs` (dengan `GITHUB_TOKEN: ${{ secrets.RELEASE_TOKEN || secrets.GITHUB_TOKEN }}` dan seluruh env build/signing/FCM).
- **Manual dispatch:** menjalankan pipeline penuh; jika tidak ada commit yang memenuhi aturan rilis sejak tag terakhir, `semantic-release` keluar sukses tanpa membuat rilis. Untuk verifikasi lokal tanpa rilis, gunakan `npm run release:dry-run`.

### 4. Kompatibilitas Android OTA API & Policy

- `release/android-update-policy.json`:
  - `tag_prefix`: `"v"`, `legacy_tag_prefixes`: `["mobile-v"]`.
  - `baseline`: `{ "tag": "v0.3.1", "version": "0.3.1", "commit": "bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40", "minimum_next_version_code_exclusive": 3001 }`.
- `apps/server/config/mobile_update.php`:
  - `tag_prefix => env('MOBILE_UPDATE_TAG_PREFIX', 'v')`, `legacy_tag_prefixes => ['mobile-v']`.
- `apps/server/app/Services/Mobile/AndroidUpdateService.php`:
  - `parseTag()` mencocokkan `tag_prefix` utama dan `legacy_tag_prefixes` (`vX.Y.Z` maupun `mobile-vX.Y.Z`) sehingga rilis `v0.4.0+` otomatis dipilih di atas `mobile-v0.3.1`, sementara rilis lama `mobile-v0.3.1` tetap valid bila `v0.4.0` belum terbit atau bermasalah.
- `apps/server/tests/Feature/MobileUpdateApiTest.php`:
  - Memastikan `v*` dengan `update-manifest.json` valid diterima dan mengalahkan `mobile-v*` bernomor versi lebih kecil; `v*` dengan manifest rusak/tidak ada dilewati dan fallback ke `mobile-v*` valid; tag non-SemVer/draft/prerelease tetap diabaikan; test 404 tidak lagi memakai `v0.2.2` sebagai tag yang diabaikan.
- `apps/dashboard/tests/unit/apk-release.spec.ts`:
  - Tetap hijau karena memakai konstanta `FALLBACK_APK_RELEASE` yang diimpor; setelah rilis, `bump-monorepo-versions.mjs` memperbarui fallback ke tag & aset `tvri-security-android-universal.apk` terbaru.

### 5. Dokumentasi & Commit Lint

- Perbarui [docs/release/android-release-process.md](file:///home/widi/Belajar/Magang/SecPat/docs/release/android-release-process.md) agar mencerminkan pipeline monorepo `v*`, peran `semantic-release-bot`, Docker image, langkah satu kali pembuatan tag baseline `v0.3.1` di commit `bcc4b7e`, dan dukungan updater untuk `v*` + legacy `mobile-v*`.
- Perbarui komentar usang di `commitlint.config.cjs` (semua scope kini memicu rilis; `release` tetap tipe `chore` non-rilis).
- `README.md` tidak menyebut proses rilis; tidak perlu diubah.

## Yang Diserahkan ke Builder

- Penentuan detail implementasi regex/JSON updater di `bump-monorepo-versions.mjs` (pastikan idempoten & validasi setiap file benar-benar ter-update atau cocok).
- Penentuan cara uji lokal `bump-monorepo-versions.mjs`, `test-release-rules.mjs`, `publish-docker-mono.sh` dengan stub Docker, `check-release-baseline.sh`, `MobileUpdateApiTest`, `apk-release.spec.ts`, dan shell syntax checks.
