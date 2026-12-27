# Proses Rilis Android TVRI Security

Dokumen ini menjelaskan pipeline rilis resmi Android TVRI Security (`com.tvri.security`, channel `stable`), mulai dari konvensi commit, build dan signing APK, validasi artefak, publikasi GitHub Release, metadata API Laravel, hingga In-App OTA Updater di aplikasi Flutter. Dokumen juga memuat bukti audit APK produksi yang menjadi dasar kebijakan baseline.

> **Status gate:** Baseline monorepo `v0.3.1` sudah dibuat secara lokal sebagai annotated tag pada commit `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40` (commit yang sama dengan `mobile-v0.3.1`). Tag tersebut **wajib di-push ke `origin`** sebelum perubahan pipeline rilis di-push ke `main`. Publikasi rilis produksi pertama dan upgrade test dengan APK rilis baru masih menunggu otorisasi eksplisit.

---

## 1. Ringkasan Keputusan Teknis

| Aspek | Keputusan |
| --- | --- |
| Package ID resmi | `com.tvri.security` |
| Channel distribusi | `stable` (hanya channel ini yang didukung saat ini) |
| Format tag rilis | `vMAJOR.MINOR.PATCH` (utama, monorepo); `mobile-vMAJOR.MINOR.PATCH` dipertahankan sebagai legacy yang tetap dibaca OTA |
| Pemicu rilis | Commit Conventional Commits pada branch `main` untuk semua scope (`server`, `dashboard`, `mobile`, `infra`, atau tanpa scope) |
| Build tool | Single workflow `.github/workflows/release.yml` + `semantic-release` (`changelog`, `exec`, `git`, `github`) |
| Artefak APK | `tvri-security-android-universal.apk` (universal, release, signed) |
| Artefak metadata | `update-manifest.json`, `SHA256SUMS.txt` |
| Artefak Docker | Image mono `ghcr.io/rahmadwidiansyah/secpat` tag `vX.Y.Z`, `X.Y.Z`, `X.Y`, `latest` |
| Distribusi | GitHub Releases → API Laravel publik → Flutter In-App Updater → Android system installer; GHCR untuk deployment |
| Signing | Keystore produksi yang sama dengan APK terpasang `0.1.9` dan APK rilis `v0.2.2` |
| Formula `versionCode` | `major × 1.000.000 + minor × 1.000 + patch` |
| Baseline commit | `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40` (commit produksi `mobile-v0.3.1` / baseline `v0.3.1`) |

Package ID, signing key, dan identitas aplikasi **tidak boleh diubah** tanpa otorisasi eksplisit. Jangan melakukan rotasi key, mengganti package ID, atau membuat ulang baseline secara diam-diam.

---

## 2. Bukti Audit APK Produksi

Audit dilakukan sebelum implementasi pipeline untuk memastikan APK baru dapat di-update di atas APK yang sudah terpasang di perangkat petugas.

### 2.1 APK yang terpasang di perangkat

| Item | Nilai |
| --- | --- |
| Package | `com.tvri.security` |
| `versionName` | `0.1.9` |
| `versionCode` | `10` |
| SHA-256 APK terpasang | `e07c9cfab092c0e93fa8dd1860cdde08b304958b7885f7581137f33f84fae14b` |
| SHA-256 sertifikat signer | `fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168` |
| DN sertifikat | `CN=Rahmad Widiansyah, OU=TVRI, O=TVRI, L=Semarang, ST=Jawa Tengah, C=id` |
| Kunci | RSA 2048 |

### 2.2 APK rilis lama `v0.2.2`

| Item | Nilai |
| --- | --- |
| Nama file | `secpat-v0.2.2-android.apk` |
| Ukuran | `96.349.442` byte |
| SHA-256 APK | `6991da81c41722ab136b29c0aaf176718e6caba3214d0e7d0a42e6ab28afdaee` |
| Package | `com.tvri.security` |
| `versionName` | `0.2.2` |
| `versionCode` | `13` |
| SHA-256 sertifikat signer | `fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168` (**sama persis** dengan APK terpasang) |
| Signature | v2, 1 signer |
| Native ABI | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| Application label | `TVRI Security` |
| `targetSdk` | `36` |

**Kesimpulan audit:** package ID cocok, signing certificate cocok, dan `versionCode` meningkat (`10 → 13`). APK baru yang dibangun dengan keystore produksi yang sama dapat dipasang sebagai pembaruan di atas aplikasi terpasang tanpa uninstall dan tanpa menghapus data patroli.

### 2.3 Riwayat versi pada tag lama

| Tag | Versi pubspec |
| --- | --- |
| `v0.1.9` | `0.1.9+10` |
| `v0.2.0` | `0.2.0+11` |
| `v0.2.1` | `0.2.1+12` |
| `v0.2.2` | `0.2.2+13` |

Tag `v0.2.2` adalah annotated tag (`6261719f8deadded90d50bad323972002fd55c46`) yang menunjuk commit `60bc8fe9985f202081c6106cd6ee10b2589369cd`. Kebijakan baseline selalu memakai **commit hasil dereference** (`git rev-list -n1`), bukan object annotated tag.

### 2.4 Keamanan `versionCode`

- `versionCode` aktual pada APK `v0.2.2` adalah `13` (bukan hasil formula baru).
- Tag `mobile-v0.3.1` / baseline `v0.3.1` memiliki `versionCode = 0 × 1.000.000 + 3 × 1.000 + 1 = 3001`.
- Baseline policy: `minimum_next_version_code_exclusive = 3001`.
- Rilis berikutnya (mis. `0.4.0`) memiliki `versionCode = 0 × 1.000.000 + 4 × 1.000 + 0 = 4000`.
- Urutan aman: `10` (terpasang) < `13` (aktual `v0.2.2`) < `3001` (`mobile-v0.3.1`/`v0.3.1`) < `4000` (rilis berikutnya).
- `versionCode` harus selalu monoton dan `check-release-baseline.sh` memeriksa seluruh tag `v*` serta `mobile-v*`; jangan pernah menurunkan atau menjelaskan ulang nomor versi yang sudah terpakai.

---

## 3. Konvensi Commit dan Aturan Semantic Release

Konfigurasi berada di [`release.config.cjs`](../../release.config.cjs) dan [`commitlint.config.cjs`](../../commitlint.config.cjs). Pipeline rilis bersifat monorepo: seluruh scope (`server`, `dashboard`, `mobile`, `infra`, `release`, atau tanpa scope) mengikuti aturan SemVer yang sama.

| Pola commit | Efek rilis |
| --- | --- |
| `feat(...): ...` atau `feat: ...` | MINOR |
| `fix(...): ...` atau `fix: ...` | PATCH |
| `perf(...): ...` atau `perf: ...` | PATCH |
| `revert(...): ...` atau tipe `revert` | PATCH |
| `...!:` atau `BREAKING CHANGE:` (scope apa pun) | MAJOR |
| `docs`, `test`, `chore`, `ci`, `build`, `refactor`, `style` (dengan/tanpa scope) | Tidak memicu rilis |
| `chore(release): vX.Y.Z [skip ci]` dari `semantic-release-bot` | Tidak memicu rilis |

Tipe housekeeping dibuat eksplisit `release: false` agar fallback default `commit-analyzer` tidak memicu rilis. Commit bot memakai header tunggal tanpa body agar aman terhadap batas panjang baris `commitlint`.

Contoh commit yang benar:

```text
feat(mobile): tambah pusat pembaruan aplikasi
fix(server): perbaiki validasi manifest pembaruan
feat(infra): aktifkan migrasi otomatis saat container boot
feat(mobile)!: ganti format outbox sinkronisasi

BREAKING CHANGE: format outbox naik ke versi 2
```

Validasi pesan commit dijalankan oleh `.github/workflows/commit-lint.yml` pada pull request dan push ke `main`. Secara lokal:

```bash
npm run commitlint -- --from HEAD~1 --to HEAD
npm run release:test-rules
npm run release:test-bump
```

---

## 4. Pipeline GitHub Actions

Workflow utama: [`.github/workflows/release.yml`](../../.github/workflows/release.yml). Workflow lama `.github/workflows/android-release.yml` sudah dihapus agar tidak ada dua pipeline rilis yang berjalan bersamaan pada push ke `main`.

### 4.1 Karakteristik workflow

- Satu workflow untuk seluruh siklus rilis monorepo: changelog, bump versi, APK Android, manifest/checksum, Mono Docker Image GHCR, tag `v*`, dan GitHub Release.
- Trigger: `push` ke `main` dan `workflow_dispatch` dengan input `api_base_url` (default `https://patroli.widify.web.id`). Tidak ada input `push_image`; setiap rilis yang memenuhi aturan selalu membangun dan mendorong Docker image.
- `actions/checkout` memakai `fetch-depth: 0` dan `persist-credentials: true` agar seluruh tag/riwayat tersedia dan commit bot dapat di-push.
- Izin default workflow `contents: read`; hanya job release yang mendapat `contents: write` dan `packages: write`.
- `concurrency` group `monorepo-release-${{ github.ref }}`, `cancel-in-progress: false` mencegah dua rilis berjalan bersamaan.
- Action utama dipin ke commit SHA:
  - `actions/checkout@11d5960a326750d5838078e36cf38b85af677262` (v4)
  - `actions/setup-node@49933ea5288caeca8642d1e84afbd3f7d6820020` (v4)
  - `actions/setup-java@cf277c60eb25467037889841efdb72551f06f6c3` (v4)
  - `subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc` (v2)
  - serta `docker/setup-buildx-action@v3` dan `docker/login-action@v3`.
- Toolchain: Node.js 26 (`semantic-release` 26), Java 17 (Temurin), Flutter `3.47.4` stable, Docker Buildx.
- Token: checkout dan `semantic-release` memakai `secrets.RELEASE_TOKEN || secrets.GITHUB_TOKEN`; login GHCR memakai `GITHUB_TOKEN` agar izin `packages: write` selalu tersedia. Disarankan mengisi `RELEASE_TOKEN` (PAT/App token dengan izin `contents: write`, `packages: write`) bila branch `main` dilindungi atau ingin commit/tag bot memicu workflow lain.
- Identitas commit bot dieksplisitkan:
  - `GIT_AUTHOR_NAME` / `GIT_COMMITTER_NAME`: `semantic-release-bot`
  - `GIT_AUTHOR_EMAIL` / `GIT_COMMITTER_EMAIL`: `32174276+semantic-release-bot@users.noreply.github.com`
  - Email noreply tersebut terhubung ke akun bot resmi sehingga commit rilis terhitung di **Contributors** GitHub.

### 4.2 Urutan langkah

1. **Checkout** (`fetch-depth: 0`, `persist-credentials: true`), setup Node/Java/Flutter, setup Docker Buildx, login GHCR.
2. **Install release tooling** (`npm ci`).
3. **Verify monorepo release baseline**:
   - Tag baseline `v0.3.1` harus ada dan menunjuk commit `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40` (`git rev-list -n1`).
   - Bila variable `ANDROID_SIGNING_CERT_SHA256` diset, nilainya harus cocok dengan policy.
   - Bila baseline belum ada, workflow berhenti dengan error yang mengarah ke dokumen ini.
4. **Flutter dependencies** (`flutter pub get`).
5. **Semantic release** (`npx semantic-release --config release.config.cjs`):
   - `@semantic-release/commit-analyzer` menentukan versi dari commit sejak tag `v*` terakhir; tag format `v${version}`.
   - `@semantic-release/release-notes-generator` menyusun catatan rilis.
   - `@semantic-release/changelog` menulis/memperbarui `CHANGELOG.md`.
   - `@semantic-release/exec` `prepareCmd` menjalankan `bash scripts/release/prepare-monorepo-release.sh <version> <tag>`:
     - bersihkan `release-dist/`;
     - validasi baseline dan monotonisitas `versionCode` lintas tag `v*` dan `mobile-v*`;
     - sinkronkan referensi versi monorepo lewat `bump-monorepo-versions.mjs` (`package.json`, dashboard `package.json`, `apkRelease.ts`, `pubspec.yaml`, `app_tokens.dart`, `compose.mono.yaml`, `.env.mono.example`);
     - build APK release bertanda tangan produksi, verifikasi artefak;
     - buat `update-manifest.json` dan `SHA256SUMS.txt`;
     - build & push Mono Docker Image ke GHCR (`vX.Y.Z`, `X.Y.Z`, `X.Y`, `latest`) lewat `publish-docker-mono.sh`.
   - `@semantic-release/git` membuat commit `chore(release): vX.Y.Z [skip ci]` berisi `CHANGELOG.md` dan tujuh referensi versi (delapan aset total), lalu push branch.
   - Core `semantic-release` membuat annotated tag `vX.Y.Z` dan push tag.
   - `@semantic-release/github` membuat GitHub Release dan mengunggah tiga aset: APK, manifest, checksums.
6. Jika baseline, bump, build APK, verifikasi, manifest, atau Docker gagal di `prepareCmd`, semantic-release dibatalkan sebelum commit/tag/publish → **tidak ada tag, release, commit rilis, atau aset yang dipublikasikan**.
7. **Residual risk:** karena commit dan tag dibuat sebelum `@semantic-release/github`, kegagalan API GitHub pada tahap publish dapat meninggalkan commit/tag `v*` tanpa GitHub Release. Perbaiki penyebabnya lalu jalankan ulang pipeline atau buat rilis perbaikan; jangan menghapus/memindahkan tag yang sudah dipakai klien.
8. **Manual dispatch:** menjalankan pipeline penuh. Jika tidak ada commit yang memenuhi aturan rilis sejak tag terakhir, `semantic-release` keluar sukses tanpa membuat rilis. Untuk verifikasi aturan lokal tanpa rilis, gunakan `npm run release:dry-run`.

### 4.3 Build dan signing

`scripts/release/build-android-release.sh`:

- Menghitung `versionCode` dari versi SemVer.
- Menjalankan `check-release-baseline.sh` (tag baseline, monotonisitas tag `mobile-v*`, `versionCode` berikutnya > baseline).
- Menyiapkan keystore dari `ANDROID_KEYSTORE_BASE64` dan `key.properties` dari secret.
- Menyusun Dart defines: `SECPAT_API_BASE_URL` (default `https://patroli.widify.web.id`), `SECPAT_ANDROID_SIGNER_SHA256`, dan definisi FCM (`SECPAT_FCM_API_KEY`, `SECPAT_FCM_APP_ID`, `SECPAT_FCM_SENDER_ID`, `SECPAT_FCM_PROJECT_ID`, `SECPAT_FCM_STORAGE_BUCKET`), `API_CERT_SHA256`, `SECPAT_EMERGENCY_NUMBER` bila tersedia.
- Bila `GOOGLE_SERVICES_JSON` disediakan (JSON mentah atau base64), script mengekstrak nilai FCM dari client `com.tvri.security` (fallback ke client pertama) sebagai nilai default Dart defines; file tersebut tidak ditulis ke repo. Untuk build lokal, bila `GOOGLE_SERVICES_JSON` tidak diset dan `apps/mobile/android/app/google-services.json` ada, script membaca file lokal yang tidak di-commit tersebut sebagai sumber nilai FCM.
- Build universal APK release; output disalin ke `release-dist/tvri-security-android-universal.apk`.

Catatan `key.properties`: `rootProject.file("key.properties")` merujuk `apps/mobile/android/key.properties`, sedangkan `storeFile=app/release-keystore.jks` merujuk `apps/mobile/android/app/release-keystore.jks`. Keduanya file sementara dan dihapus setelah build.

### 4.4 Validasi APK wajib

`scripts/release/verify-android-apk.sh` memvalidasi sebelum publikasi:

- APK ada dan tidak kosong.
- `versionCode` argumen sama dengan hasil formula versi.
- `aapt2 dump badging`:
  - package `com.tvri.security`;
  - `versionName` sama dengan versi rilis;
  - `versionCode` sama dengan hasil formula;
  - application label `TVRI Security`.
- Universal APK: memuat `lib/arm64-v8a/libflutter.so` dan `lib/armeabi-v7a/libflutter.so`.
- `apksigner verify --verbose --print-certs`:
  - output `Verifies`;
  - tepat 1 signer;
  - memakai APK Signature Scheme v2;
  - SHA-256 sertifikat signer sama dengan policy produksi `fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168`.
- Nama file APK harus `tvri-security-android-universal.apk`.

APK debug, unsigned, multi-signer, atau fingerprint berbeda tidak akan pernah lolos langkah ini dan tidak akan diunggah.

### 4.5 Artefak manifest dan checksum

`scripts/release/generate-update-manifest.sh <version> <tag>` menghasilkan `update-manifest.json`:

```json
{
  "schema_version": 1,
  "app_id": "com.tvri.security",
  "platform": "android",
  "channel": "stable",
  "version": "0.4.0",
  "version_code": 4000,
  "minimum_supported_version_code": 0,
  "mandatory_update": false,
  "apk_asset": "tvri-security-android-universal.apk",
  "download_url": "https://github.com/rahmadwidiansyah/secpat/releases/download/v0.4.0/tvri-security-android-universal.apk",
  "sha256": "<sha256 apk>",
  "file_size": 12345678,
  "signer_cert_sha256": "fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168"
}
```

`SHA256SUMS.txt` berisi checksum APK dan manifest. Nilai `minimum_supported_version_code` dan `mandatory_update` dibaca dari `release/android-update-policy.json` (`0` dan `false`).

### 4.6 Secrets dan variables GitHub

Set di repository **Settings → Secrets and variables → Actions**.

Secrets wajib untuk build release:

| Nama | Isi |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Keystore produksi (base64, satu baris) |
| `ANDROID_STORE_PASSWORD` | Password keystore. Fallback alias lama: `ANDROID_KEYSTORE_PASSWORD` |
| `ANDROID_KEY_ALIAS` | Alias key produksi |
| `ANDROID_KEY_PASSWORD` | Password key |

Secrets opsional/ops:

| Nama | Isi |
| --- | --- |
| `RELEASE_TOKEN` | PAT/fine-grained token dengan `contents: write` dan `packages: write` untuk checkout, push commit/tag bot, dan GitHub Release. Bila kosong, fallback ke `GITHUB_TOKEN` Actions |
| `GOOGLE_SERVICES_JSON` | Isi `google-services.json` (JSON mentah atau base64) |
| `SECPAT_FCM_API_KEY`, `SECPAT_FCM_APP_ID`, `SECPAT_FCM_SENDER_ID`, `SECPAT_FCM_PROJECT_ID`, `SECPAT_FCM_STORAGE_BUCKET` | Override Dart defines FCM |
| `API_CERT_SHA256` | Pin sertifikat API (bila dipakai) |
| `SECPAT_EMERGENCY_NUMBER` | Nomor darurat |

Variables opsional:

| Nama | Isi |
| --- | --- |
| `ANDROID_SIGNING_CERT_SHA256` | Fingerprint SHA-256 sertifikat produksi. Bila diset harus sama dengan policy; dipakai sebagai guard tambahan |

`GITHUB_TOKEN` disediakan otomatis oleh Actions dan dipakai untuk login GHCR. Jangan menyimpan `google-services.json`, keystore `.jks`, private key, password, atau file `.b64` di dalam repository.

Penting FCM: `apps/mobile/android/app/google-services.json` lokal sudah diverifikasi berisi satu client untuk `com.tvri.security` (project `tvri-security`), namun file tersebut tetap di-ignore dan tidak boleh di-commit. Karena CI tidak melihat file lokal, salin isi file ini ke secret GitHub `GOOGLE_SERVICES_JSON` (JSON mentah atau base64); pipeline memilih client `com.tvri.security` (fallback ke client pertama) untuk Dart defines FCM.

---

## 5. Aktivasi Baseline

Baseline policy ada di [`release/android-update-policy.json`](../../release/android-update-policy.json):

```json
"tag_prefix": "v",
"legacy_tag_prefixes": ["mobile-v"],
"baseline": {
  "tag": "v0.3.1",
  "version": "0.3.1",
  "commit": "bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40",
  "minimum_next_version_code_exclusive": 3001
}
```

Tag `v0.3.1` dibuat sebagai annotated tag pada commit produksi `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40` (commit yang sama dengan `mobile-v0.3.1`, `versionCode = 3001`). Tag sudah dibuat di repositori lokal dan **wajib di-push** sebelum perubahan pipeline di-push ke `main`:

```bash
git push origin v0.3.1
```

Bila perlu dibuat ulang dari nol (hanya bila belum ada di remote):

```bash
git tag -a v0.3.1 bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40 \
  -m "Baseline monorepo release v0.3.1 (mobile-v0.3.1)"
git push origin v0.3.1
```

Verifikasi:

```bash
git rev-list -n1 refs/tags/v0.3.1
# bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40
bash scripts/release/check-release-baseline.sh 0.4.0
# Baseline OK: v0.3.1 -> 0.4.0 (versionCode 4000, baseline min 3001)
bash scripts/release/check-release-baseline.sh 0.3.1
# harus gagal: versionCode 3001 tidak lebih besar dari baseline 3001
```

Catatan:

- Baseline tidak memerlukan GitHub Release dan harus menunjuk **commit hasil dereference** (`git rev-list -n1`), bukan object annotated tag.
- Tag lama `v0.2.0`–`v0.2.2` dan `mobile-v0.2.2`–`mobile-v0.3.1` tetap dipertahankan. Semantic-release hanya memakai tag `v*`; API OTA membaca keduanya.
- `check-release-baseline.sh` memeriksa monotonisitas seluruh tag per prefix (`v*` dan `mobile-v*`) serta memastikan `versionCode` rilis baru lebih besar dari seluruh tag dan dari `3001`.
- Tag baseline bersifat permanen dan tidak boleh dipindahkan atau dihapus.

---

## 6. Script Release

| File | Fungsi |
| --- | --- |
| `scripts/release/calculate-version-code.sh` | Validasi SemVer dan hitung `versionCode` (`major×1.000.000 + minor×1.000 + patch`; minor/patch 0..999; batas Android 2.100.000.000) |
| `scripts/release/check-release-baseline.sh` | Pastikan tag baseline `v0.3.1` ada dan benar, seluruh tag `v*`/`mobile-v*` valid/monoton, `versionCode` baru > semua tag dan > baseline minimum |
| `scripts/release/bump-monorepo-versions.mjs` | Sinkronkan tujuh referensi versi monorepo secara deterministik dan idempoten |
| `scripts/release/build-android-release.sh` | Siapkan signing sementara, build APK release dengan Dart defines, salin ke `release-dist/`, panggil verifikasi |
| `scripts/release/verify-android-apk.sh` | Validasi package/version/label/ABI universal/signer v2/fingerprint/nama aset |
| `scripts/release/generate-update-manifest.sh` | Buat `update-manifest.json` dan `SHA256SUMS.txt` dari APK terverifikasi |
| `scripts/release/publish-docker-mono.sh` | Build & push image mono GHCR (`vX.Y.Z`, `X.Y.Z`, `X.Y`, `latest`); `SECPAT_PUSH_DOCKER=false` memakai `--load` untuk uji lokal |
| `scripts/release/prepare-monorepo-release.sh` | Orkestrasi `prepareCmd` semantic-release: bersihkan `release-dist`, baseline, bump versi, build APK, manifest, Docker publish |
| `scripts/release/test-release-rules.mjs` | Uji aturan scope/tipe/breaking, plugin, aset, dan pesan commit bot semantic-release (33 skenario) |
| `scripts/release/test-bump-monorepo-versions.mjs` | Uji bump versi pada fixture sementara: update, idempoten, validasi input, custom repo |

Semua script shell memakai `set -euo pipefail`. `prepare-monorepo-release.sh` membersihkan `release-dist/` sebelum build ulang dan dipanggil dari `prepareCmd` sebelum commit/tag dibuat.

---

## 7. Metadata API Laravel

Endpoint publik (tanpa autentikasi, rate limit `throttle:api`):

```http
GET /api/v1/mobile/update/android?channel=stable
```

Implementasi:

- Route: `apps/server/routes/api.php` (`v1` prefix, middleware `throttle:api`).
- Controller: `apps/server/app/Http/Controllers/Api/V1/Mobile/UpdateController.php`.
- Service: `apps/server/app/Services/Mobile/AndroidUpdateService.php`.
- Config: `apps/server/config/mobile_update.php`.
- Exceptions: `UpdateNotAvailableException`, `UpdateSourceUnavailableException`.

### 7.1 Perilaku

- Channel default `stable`; channel tidak dikenal → `422` dengan `error.code = INVALID_CHANNEL`.
- Mengambil daftar release dari `GET https://api.github.com/repos/{owner}/{repo}/releases?per_page=30` (bukan `/releases/latest`), lalu memilih release non-draft, non-prerelease, dengan tag cocok prefix utama `v` (`^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`) atau prefix legacy `mobile-v` (`^mobile-v...$`) dari konfigurasi `mobile_update.tag_prefix` dan `mobile_update.legacy_tag_prefixes`.
- Tag non-SemVer, prerelease, draft, dan tag dengan prefix lain diabaikan. Tag `v0.4.0+` dan legacy `mobile-v0.3.1` sama-sama valid.
- Kandidat diurutkan berdasarkan `version_code` menurun sehingga tag `v*` terbaru menang atas legacy `mobile-v*` yang lebih lama; bila kandidat `v*` gagal manifest, kandidat legacy valid berikutnya tetap dapat dipakai.
- Untuk tiap kandidat, ambil `update-manifest.json` dari URL aset rilis yang diharapkan dan validasi ketat:
  - `schema_version = 1`;
  - `app_id = com.tvri.security`, `platform = android`, `channel` sesuai request;
  - `version` cocok dengan tag dan `version_code` cocok dengan formula;
  - `minimum_supported_version_code` integer 0..`version_code`, `mandatory_update` boolean;
  - `apk_asset` sesuai, `download_url` persis URL aset resmi repositori/tag/aset;
  - `sha256` 64 hex, `file_size` integer > 0 dan sama dengan ukuran aset APK di GitHub;
  - `signer_cert_sha256` 64 hex dan sama dengan fingerprint produksi;
  - aset `SHA256SUMS.txt` tersedia, aset APK berstatus `uploaded` dan namanya sesuai.
- Bila manifest rilis terbaru tidak valid, kandidat dilewati dan dicoba rilis valid berikutnya. Bila tidak ada kandidat valid sama sekali → `503 UPDATE_SOURCE_UNAVAILABLE`. Bila tidak ada release `v*`/`mobile-v*` sama sekali → `404 UPDATE_NOT_AVAILABLE`.
- Sukses di-cache 15 menit (`MOBILE_UPDATE_CACHE_TTL=900`); salinan *last-known-good* disimpan 30 hari (`MOBILE_UPDATE_STALE_TTL=2592000`).
- Saat GitHub gagal (timeout, koneksi, 403/429 rate limit, 5xx, JSON rusak/manifest gagal diambil), API mengembalikan data stale terakhir yang valid dengan status `200` dan header `X-Update-Cache: stale`. Bila tidak ada stale → `503`.
- Header `X-Update-Cache`: `hit` (cache segar), `miss` (baru diambil), `stale` (fallback).
- Retry GitHub: default 2 percobaan untuk timeout/exception dan status 429/403/5xx, dengan `connectTimeout=3s`, `timeout=6s` (dapat diatur lewat env).

### 7.2 Bentuk respons sukses

```json
{
  "success": true,
  "data": {
    "app_id": "com.tvri.security",
    "platform": "android",
    "channel": "stable",
    "version": "0.4.0",
    "version_code": 4000,
    "minimum_supported_version_code": 0,
    "mandatory_update": false,
    "apk_asset": "tvri-security-android-universal.apk",
    "download_url": "https://github.com/rahmadwidiansyah/secpat/releases/download/v0.4.0/tvri-security-android-universal.apk",
    "sha256": "<64 hex>",
    "file_size": 12345678,
    "signer_cert_sha256": "fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168",
    "published_at": "2026-12-24T10:00:00Z",
    "release_notes": "...",
    "release_url": "https://github.com/rahmadwidiansyah/secpat/releases/tag/v0.4.0"
  }
}
```

Bentuk error ternormalisasi:

```json
{
  "success": false,
  "error": {
    "code": "UPDATE_NOT_AVAILABLE",
    "message": "Belum ada rilis pembaruan yang tersedia."
  }
}
```

### 7.3 Environment Laravel

Di `apps/server/.env.example`:

```dotenv
GITHUB_UPDATE_REPOSITORY=rahmadwidiansyah/secpat
GITHUB_TOKEN=
MOBILE_UPDATE_TAG_PREFIX=v
ANDROID_SIGNING_CERT_SHA256=fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168
MOBILE_UPDATE_CACHE_TTL=900
MOBILE_UPDATE_STALE_TTL=2592000
```

Disarankan mengisi `GITHUB_TOKEN` (token read-only fine-grained/public repo) di server produksi untuk menghindari rate limit GitHub 60 request/jam tanpa autentikasi. Token tidak pernah dikirim saat mengambil manifest publik (mencegah kebocoran lintas redirect).

---

## 8. In-App OTA Updater Flutter

Lokasi kode: `apps/mobile/lib/features/update/`.

### 8.1 Struktur

- `domain/android_update_info.dart` — model metadata + parsing/validasi + perbandingan `versionCode`/aturan wajib.
- `domain/app_version_info.dart` — versi terpasang (`versionName`, `versionCode`).
- `domain/update_check_result.dart` — sealed result (`UpdateAvailable`, `UpToDate`, `UpdateCheckFailed`, `UpdateCheckSkipped`).
- `data/update_api_service.dart` — panggil endpoint Laravel via `ApiClient`, tangani 404 sebagai belum ada rilis, validasi app/platform/channel.
- `data/update_preferences.dart` — `SharedPreferences`: timestamp cek terakhir + cache metadata update.
- `data/update_download_service.dart` — unduh langsung HTTPS dari asset GitHub (`Dio` streaming), progress, cancel token, validasi status 200, `Content-Length`, ukuran, SHA-256 streaming sambil menulis file `.apk.part`, lalu rename final.
- `data/apk_verifier.dart` — verifikasi akhir di disk: ukuran, SHA-256 streaming, package, `versionCode`, `versionName`, tepat satu sertifikat signer sesuai manifest. APK invalid selalu dihapus.
- `data/update_platform.dart` — antarmuka + implementasi MethodChannel `com.tvri.security/app_update`.
- `data/update_service.dart` — orkestrasi cek/update/download/install dan kontrak `UpdateGateway`.
- `presentation/update_dialog.dart` — dialog opsional/mandatory dengan state prompt/download/verifying/ready/failed dan aksi Nanti/Unduh/Batal/Coba Lagi/Pasang.

### 8.2 Alur startup dan manual

- Startup (`apps/mobile/lib/app.dart`): setelah frame pertama (`addPostFrameCallback`), cek versi native lalu `checkForUpdate`. Semua error ditangkap; tidak memblokir startup dan aman offline.
- Throttle default 12 jam untuk cek otomatis. Pembaruan wajib yang tersimpan di cache tetap ditampilkan walau masih dalam jendela throttle.
- Aksi manual di `profile_screen.dart` tile **Cek Pembaruan**: menampilkan versi runtime, memaksa cek (`force: true`) melewati throttle, menampilkan snackbar “sudah versi terbaru”/error, atau membuka dialog update.
- Perbandingan memakai `versionCode` integer, bukan perbandingan string `versionName`.
- Dialog:
  - Opsional: bisa ditutup (“Nanti”, tombol back, tap barrier).
  - Wajib (`mandatory_update: true` atau `versionCode` terpasang < `minimum_supported_version_code`): tidak bisa ditutup, tanpa tombol “Nanti”.
  - Menampilkan versi baru/kode, catatan rilis, ukuran unduhan; progress unduhan; status verifikasi; tombol Coba Lagi setelah gagal; tombol Pasang Pembaruan setelah terverifikasi.
  - Cancel menghentikan unduhan dan menghapus file parsial.
- Pemasangan:
  - Cek `canRequestPackageInstalls()`. Jika belum diizinkan, arahkan ke pengaturan `ACTION_MANAGE_UNKNOWN_APP_SOURCES` untuk package ini; setelah kembali pengguna menekan Pasang Pembaruan lagi.
  - Pemasangan selalu atas aksi pengguna melalui Android system installer (`ACTION_VIEW` dengan `application/vnd.android.package-archive` + `FLAG_GRANT_READ_URI_PERMISSION`).
  - File APK berada di cache directory `update/` dan dibagikan lewat `FileProvider` (`com.tvri.security.fileprovider`).

### 8.3 Keamanan dan offline-first

- Tidak ada perubahan database, direktori data, atau jalur hapus data. Tidak ada `adb uninstall`, tidak ada pembersihan DB/outbox/PatrolEvents/OutboxUploads/MediaAssets/foto/selfie.
- APK yang sudah terverifikasi disimpan sementara di cache; pemasangan pembaruan biasa mempertahankan data aplikasi.
- Semua unduhan wajib HTTPS dari `github.com` tanpa userinfo; redirect dibatasi 5.
- Tidak ada pemasangan otomatis tanpa interaksi pengguna.
- Jika tidak ada koneksi/API gagal, aplikasi tetap berjalan normal dan hasil cek gagal tidak menimpa cache update valid sebelumnya.

### 8.4 Integrasi native Android

- `apps/mobile/android/app/src/main/AndroidManifest.xml`:
  - `<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />`
  - provider `androidx.core.content.FileProvider`, authority `${applicationId}.fileprovider` (= `com.tvri.security.fileprovider`), `exported=false`, `grantUriPermissions=true`, meta-data `@xml/file_paths`.
- `apps/mobile/android/app/src/main/res/xml/file_paths.xml`: `<cache-path name="update_apk" path="update/" />`.
- `MainActivity.kt`:
  - channel `com.tvri.security/app_update` dengan method `getCurrentVersion`, `inspectApk`, `canRequestPackageInstalls`, `openInstallPermissionSettings`, `installApk`;
  - `inspectApk` memakai `PackageManager.getPackageArchiveInfo` + `GET_SIGNING_CERTIFICATES` (Android 9+) / `GET_SIGNATURES` (fallback), menghitung SHA-256 tiap sertifikat;
  - `installApk` memvalidasi path harus di dalam `cacheDir/update` sebelum membuka FileProvider;
  - dependency `androidx.core:core:1.13.1` ditambahkan di `build.gradle.kts`.

---

## 9. Troubleshooting dan Rollback

### 9.1 Workflow gagal di baseline

Pesan: `Baseline tag v0.3.1 belum ada di remote`. Pipeline berhenti sebelum rilis sampai annotated tag baseline `v0.3.1` pada commit `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40` di-push ke `origin` (lihat bagian 5).

### 9.2 Workflow gagal validasi APK

Lihat log langkah `verify-android-apk.sh`. Penyebab umum:

- Signing memakai debug key / keystore salah → fingerprint tidak cocok.
- Build menghasilkan split APK, bukan universal → `lib/armeabi-v7a/libflutter.so` tidak ada.
- `versionName`/`versionCode` tidak sesuai versi SemVer → periksa output `flutter build` dan `--build-name`/`--build-number`.
- Secret keystore/password kosong atau base64 terpotong.

Jangan menonaktifkan validasi atau publishing manual tanpa persetujuan. Perbaiki konfigurasi lalu commit `fix(mobile): ...` atau `fix(infra): ...` untuk memicu rilis patch. Commit `ci(...)`/`docs(...)` tidak memicu rilis; jangan gunakan commit perbaikan pipeline sebagai `fix` bila tidak ingin merilis ulang APK/Docker.

### 9.3 Rilis buruk sudah terbit

- Utamakan membuat rilis perbaikan baru (`fix(...)`, `feat(...)`, atau breaking change pada scope apa pun) dengan `versionCode` lebih tinggi. API memilih kandidat dengan `versionCode` tertinggi yang manifestnya valid.
- Jangan menghapus/menimpa aset rilis lama yang sudah dipakai klien; cache dan klien bisa masih merujuknya.
- Bila perlu menahan rilis dari API, tandai release GitHub sebagai draft/prerelease atau nonaktifkan manifest; API akan melewatinya dan memakai kandidat valid berikutnya/stale.
- Jangan menurunkan versi atau memakai ulang `versionCode`.
- Rollback APK di perangkat tidak bisa dilakukan dengan menurunkan versi (Android menolak downgrade); pulihkan dengan rilis baru bernomor lebih tinggi.

### 9.4 API mengembalikan 503

Periksa log Laravel `Android update source unavailable` dan koneksi keluar ke `api.github.com`/`github.com`. Jika rate limit, isi `GITHUB_TOKEN` read-only. Selama stale (30 hari) masih ada, seharusnya API mengembalikan `200` dengan `X-Update-Cache: stale`. Setelah stale kedaluwarsa, klien akan menampilkan error dan tetap dapat dipakai offline.

### 9.5 Update gagal di perangkat

- “Sertifikat penandatangan APK tidak sesuai…” → APK bukan dari keystore produksi atau manifest salah; APK dihapus otomatis. Jangan minta pengguna uninstall.
- “Izinkan pemasangan aplikasi dari TVRI Security…” → aktifkan izin di pengaturan Android, kembali ke aplikasi, tekan Pasang Pembaruan lagi.
- “Pemasang Android tidak dapat dibuka” → pastikan ada aplikasi installer/File manager sistem; periksa logcat channel `com.tvri.security/app_update`.
- Unduhan gagal/checksum mismatch → coba lagi; jaringan tidak stabil atau aset belum selesai diunggah.

### 9.6 Ketidakcocokan package atau signing

Jika APK di perangkat memiliki package ID atau sertifikat berbeda dari `com.tvri.security` / `fab8f65a...`:

- **Jangan** mengubah package ID aplikasi atau rotasi key untuk “memaksa” update.
- **Jangan** meminta pengguna uninstall sebagai jalan pintas bila data patroli tertunda belum tersinkron.
- Identifikasi asal APK terpasang, verifikasi kembali fingerprint, dan minta keputusan eksplisit sebelum migrasi apa pun.

### 9.7 Catatan Play Store

Distribusi saat ini adalah sideload APK langsung dari GitHub Releases melalui updater internal. Jika kelak aplikasi dipublikasikan di Google Play, Google Play App Signing dapat mengganti sertifikat penandatangan yang diterima perangkat, sehingga kebijakan signer dan mekanisme update perlu ditinjau ulang (gunakan Play In-App Updates atau channel terpisah). Jangan mencampur APK Play dan APK GitHub untuk package yang sama tanpa rencana migrasi yang disetujui.

---

## 10. Prosedur Uji Upgrade di Perangkat (Setelah APK Baru Tersedia)

Jangan pakai `adb uninstall` atau hapus data aplikasi. Gunakan pembaruan in-place:

```bash
# 1. Pastikan perangkat terhubung dan catat versi terpasang.
adb shell dumpsys package com.tvri.security | grep -E 'versionName|versionCode|firstInstallTime|lastUpdateTime'

# 2. Pasang APK baru di atas aplikasi lama (mempertahankan data).
adb install -r release-dist/tvri-security-android-universal.apk

# 3. Verifikasi versi baru dan data/outbox tetap ada.
adb shell dumpsys package com.tvri.security | grep -E 'versionName|versionCode|lastUpdateTime'
```

Skenario minimal setelah ada rilis baru:

1. Unduh dari GitHub Releases dan bandingkan SHA-256 dengan `SHA256SUMS.txt`.
2. Pasang dengan `adb install -r` di atas `0.1.9`/`0.2.2`; pastikan tidak ada error `INSTALL_FAILED_UPDATE_INCOMPATIBLE` (tanda signing berbeda).
3. Uji updater: dari aplikasi versi lama, cek pembaruan, unduh, verifikasi, arahkan ke installer, selesaikan pemasangan; pastikan data patroli/outbox/foto tetap ada.
4. Uji kondisi offline, download dibatalkan, checksum rusak, izin instalasi belum aktif, dan update wajib (bila diaktifkan).
5. Uji FCM dengan `google-services.json`/Dart define produksi `com.tvri.security`.

---

## 11. Bukti Verifikasi Implementasi

Hasil verifikasi yang sudah dijalankan pada implementasi ini:

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| Analisis statis Flutter | `cd apps/mobile && flutter analyze` | `No issues found!` |
| Test Flutter penuh | `cd apps/mobile && flutter test` | `675` test lulus |
| Test fitur update & manifest | `flutter test test/features/update test/core/security/android_manifest_test.dart test/features/shell/presentation/screens/profile_screen_test.dart` | Lulus |
| Test API Laravel | `php artisan test --filter=MobileUpdateApiTest` | `16` test, `136` assertion lulus |
| Suite Laravel penuh | `php artisan test` (DB host container) | `293` test, `1817` assertion lulus (sebelum perubahan monorepo) |
| Auto-migration command | `php artisan test --filter=AutoMigrateCommandTest` | `7` test, `35` assertion lulus |
| Aturan semantic-release | `npm run release:test-rules` | `33` skenario lulus |
| Bump versi monorepo | `npm run release:test-bump` | Lulus (update 7 file, idempoten, validasi input, custom repo) |
| Baseline & manifest guard | `bash scripts/release/check-release-baseline.sh 0.4.0` / `0.3.1` / `0.2.3`; manifest temp `v0.4.0` | `0.4.0` OK (`4000 > 3001`), `0.3.1`/`0.2.3` ditolak; manifest & SHA256SUMS terbentuk |
| Docker publish script (stub docker) | `PATH=<stub> bash scripts/release/publish-docker-mono.sh 0.4.0 v0.4.0` | Tag `v0.4.0`, `0.4.0`, `0.4`, `latest` + `--push`; mode `SECPAT_PUSH_DOCKER=false` memakai `--load` |
| Syntax script shell | `bash -n scripts/release/*.sh` | Lulus |
| Syntax PHP & Pint | `php -l` file berubah; `./vendor/bin/pint --test` | Lulus |
| Test UI dashboard APK | `npx vitest run tests/unit/apk-release.spec.ts` | `5` test lulus |
| Pipeline YAML | parse `.github/workflows/release.yml` | Valid |
| Commit lint pesan bot | `echo 'chore(release): v0.4.0 [skip ci]' \| npx commitlint --config commitlint.config.cjs` | Lulus |
| Syntax PHP | `php -l` seluruh file baru/berubah | Lulus |
| Build debug Android (kompilasi Kotlin/Manifest) | `cd apps/mobile && flutter build apk --debug` | Berhasil: `✓ Built build/app/outputs/flutter-apk/app-debug.apk` (hanya peringatan plugin KGP dari dependency lama) |
| Validasi APK menolak APK debug | `bash scripts/release/verify-android-apk.sh apps/mobile/build/app/outputs/flutter-apk/app-debug.apk 0.2.2 2002` | Gagal sebagaimana mestinya (versionCode `13` ≠ hasil formula, signer debug `8ef797c5...` ≠ produksi) |

Verifikasi yang **belum bisa** dilakukan sampai baseline/rilis terbit:

- Build APK release bertanda tangan produksi melalui workflow (butuh secrets dan otorisasi).
- Publikasi GitHub Release nyata dan pengambilan metadata oleh API produksi.
- `adb install -r` APK rilis baru di atas aplikasi terpasang (belum ada APK rilis baru).
- Uji end-to-end FCM dengan konfigurasi `com.tvri.security` produksi.

---

## 12. Daftar File Implementasi

### Root / rilis
- `.github/workflows/release.yml`
- `.github/workflows/commit-lint.yml`
- `release.config.cjs`
- `commitlint.config.cjs`
- `release/android-update-policy.json`
- `scripts/release/calculate-version-code.sh`
- `scripts/release/check-release-baseline.sh`
- `scripts/release/bump-monorepo-versions.mjs`
- `scripts/release/build-android-release.sh`
- `scripts/release/verify-android-apk.sh`
- `scripts/release/generate-update-manifest.sh`
- `scripts/release/publish-docker-mono.sh`
- `scripts/release/prepare-monorepo-release.sh`
- `scripts/release/test-release-rules.mjs`
- `scripts/release/test-bump-monorepo-versions.mjs`
- `package.json` / `package-lock.json` (script rilis, `semantic-release`, `@semantic-release/changelog`, `@semantic-release/git`, commitlint)

### Laravel API
- `apps/server/routes/api.php`
- `apps/server/config/mobile_update.php`
- `apps/server/app/Http/Controllers/Api/V1/Mobile/UpdateController.php`
- `apps/server/app/Services/Mobile/AndroidUpdateService.php`
- `apps/server/app/Exceptions/UpdateNotAvailableException.php`
- `apps/server/app/Exceptions/UpdateSourceUnavailableException.php`
- `apps/server/.env.example`
- `apps/server/tests/Feature/MobileUpdateApiTest.php`

### Flutter & Android native
- `apps/mobile/lib/features/update/domain/{android_update_info,app_version_info,update_check_result}.dart`
- `apps/mobile/lib/features/update/data/{update_api_service,update_preferences,update_download_service,apk_verifier,update_platform,update_service}.dart`
- `apps/mobile/lib/features/update/presentation/update_dialog.dart`
- `apps/mobile/lib/app.dart`
- `apps/mobile/lib/features/shell/presentation/screens/profile_screen.dart`
- `apps/mobile/android/app/src/main/AndroidManifest.xml`
- `apps/mobile/android/app/src/main/res/xml/file_paths.xml`
- `apps/mobile/android/app/src/main/kotlin/com/tvri/security/MainActivity.kt`
- `apps/mobile/android/app/build.gradle.kts`
- `apps/mobile/test/features/update/*`
- `apps/mobile/test/core/security/android_manifest_test.dart`
- `apps/mobile/test/features/shell/presentation/screens/profile_screen_test.dart`

### Dokumentasi
- `docs/release/android-release-process.md` (dokumen ini)

---

## 13. Pending / Butuh Otorisasi

1. Push perubahan implementasi ke `origin/main` (commit auto-migration + monorepo semantic release; jangan stage `apps/server/storage/*`, `.opencode/skills/unslop/`, atau artefak build/runtime).
2. Push annotated tag baseline `v0.3.1` ke `origin` **sebelum** push `main`:
   ```bash
   git push origin v0.3.1
   git push origin main
   ```
3. Menjalankan workflow rilis pertama (`release.yml`) yang dipicu push `main` atau `workflow_dispatch`; butuh secrets signing/FCM dan (disarankan) `RELEASE_TOKEN`. Tanpa commit rilis baru, workflow akan selesai tanpa rilis.
4. Rotasi key, migrasi package ID, atau perubahan kebijakan signer — hanya dengan keputusan eksplisit.
5. Upgrade test `adb install -r` dengan APK rilis baru setelah rilis pertama tersedia.
6. Jika `@semantic-release/github` gagal setelah tag terbuat, periksa/buat GitHub Release manual untuk tag tersebut atau rilis perbaikan; jangan hapus/mindahkan tag yang sudah dipakai klien.
