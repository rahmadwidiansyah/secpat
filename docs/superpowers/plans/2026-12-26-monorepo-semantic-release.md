# Monorepo Semantic Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Unify all monorepo releases (server, dashboard, mobile, infra, Docker) into one automatic `semantic-release` pipeline using `vMAJOR.MINOR.PATCH`, `CHANGELOG.md`, version sync, and `semantic-release-bot` commits, while keeping Android OTA compatibility with legacy `mobile-v*` tags and `versionCode > 3001`.

**Architecture:** `semantic-release` runs on push to `main`/manual dispatch in `.github/workflows/release.yml`. `@semantic-release/changelog` writes `CHANGELOG.md`; `@semantic-release/exec` `prepareCmd` runs baseline validation, bumps monorepo version references, builds/verifies the Android APK + manifest, and builds/pushes the mono Docker image; `@semantic-release/git` commits the version/changelog assets as `semantic-release-bot`; core creates the `v*` tag; `@semantic-release/github` publishes the GitHub Release with APK/manifest/checksums. Laravel OTA API accepts both new `v*` and legacy `mobile-v*` tags and picks the highest valid `version_code`.

**Tech Stack:** Node.js 26, semantic-release 26 (`@semantic-release/commit-analyzer`, `release-notes-generator`, `exec`, `github`, plus `changelog` 8 and `git` 12), GitHub Actions, Bash, PHP/Laravel 13, Flutter/Android build scripts, Docker Buildx/GHCR.

**Spec:** [2026-12-26-monorepo-semantic-release-design.md](file:///home/widi/Belajar/Magang/SecPat/docs/superpowers/specs/2026-12-26-monorepo-semantic-release-design.md)

## Global Constraints

- Single unified tag format `vMAJOR.MINOR.PATCH`; all Conventional Commit scopes and unscoped commits can trigger releases (`breaking` major, `feat` minor, `fix`/`perf`/`revert` patch); housekeeping types (`docs`, `test`, `chore`, `ci`, `build`, `style`, `refactor`) never release.
- One pipeline only: `.github/workflows/release.yml`; delete `.github/workflows/android-release.yml`.
- Release commit must be authored/committed by `semantic-release-bot <32174276+semantic-release-bot@users.noreply.github.com>` with message `chore(release): vX.Y.Z [skip ci]`.
- Android APK + manifest + checksums and Docker build/push must succeed before tag/GitHub Release; baseline tag `v0.3.1` at commit `bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40`; `versionCode` must stay `> 3001`.
- OTA updater accepts `v*` and legacy `mobile-v*`, choosing highest `version_code` with valid manifest.
- Do not commit `.opencode/skills/unslop/`, `apps/server/storage/app/private/**`, or runtime/build artifacts.

## Review Focus

- **Baseline transition:** `v0.3.1` exists at `bcc4b7e...`; `check-release-baseline.sh` scans both `v*` and `mobile-v*` and rejects `0.3.1` (3001) while accepting `0.4.0` (4000).
- **Version sync idempotency:** `bump-monorepo-versions.mjs` updates all 7 version references deterministically and a second run produces no diff.
- **Release config:** analyzer rules for cross-scope/unscoped commits, plugins/asset lists, bot commit message, and dry-run safety.
- **Workflow safety:** `prepare` order runs changelog -> exec (build APK + Docker) -> git commit -> core tag -> github release; failed build/Docker prevents tag/release; explicit bot identity and `[skip ci]`.
- **OTA compatibility:** `v0.4.0` wins over `mobile-v0.3.1`; broken/missing `v*` manifest falls back to valid legacy `mobile-v*`; invalid tags ignored.

---

### Task 1: Release Policy, Baseline Guard, Version Sync, and Release Scripts

**Files:**
- Modify: `release/android-update-policy.json`
- Modify: `scripts/release/check-release-baseline.sh`
- Create: `scripts/release/bump-monorepo-versions.mjs`
- Create: `scripts/release/test-bump-monorepo-versions.mjs`
- Create: `scripts/release/prepare-monorepo-release.sh`
- Create: `scripts/release/publish-docker-mono.sh`
- Delete: `scripts/release/prepare-android-release.sh`

**Interfaces:**
- `node scripts/release/bump-monorepo-versions.mjs <version> <versionCode> <tag> [rootDir]` exits non-zero on invalid input/missing patterns and exits 0 after updating all seven version files.
- `bash scripts/release/check-release-baseline.sh <next-version>` validates `v0.3.1` baseline and all `v*`/`mobile-v*` tags.
- `bash scripts/release/prepare-monorepo-release.sh <version> <tag>` calls baseline -> bump -> Android build -> manifest -> Docker publish.
- `bash scripts/release/publish-docker-mono.sh <version> <tag>` builds/pushes tags `vX.Y.Z`, `X.Y.Z`, `X.Y`, `latest` unless `SECPAT_PUSH_DOCKER=false`.

- [x] **Step 1: Update policy JSON and create baseline tag locally**

Set `tag_prefix: "v"`, `legacy_tag_prefixes: ["mobile-v"]`, and baseline `{ "tag": "v0.3.1", "version": "0.3.1", "commit": "bcc4b7ed062b4a8430ca702ec61fe15b5f1dba40", "minimum_next_version_code_exclusive": 3001 }`. Create annotated tag `v0.3.1` at the same commit.

- [x] **Step 2: Update `check-release-baseline.sh`**

Scan every prefix from `.tag_prefix` + `.legacy_tag_prefixes`; validate SemVer per family and monotonic `versionCode`, compute global max, require `NEXT_CODE > max` and `NEXT_CODE > minimum_next_version_code_exclusive`, and verify baseline tag commit.

- [x] **Step 3: Write bump script tests then implement `bump-monorepo-versions.mjs`**

Tests copy real fixture files into temp dir, run script, assert all 7 version references, idempotency, and rejection of invalid version/tag. Implement deterministic regex + validation updates, using `GITHUB_REPOSITORY` (default `rahmadwidiansyah/secpat`) for fallback APK URL.

- [x] **Step 4: Add `prepare-monorepo-release.sh`, `publish-docker-mono.sh`, remove old prepare script**

`publish-docker-mono.sh` builds `linux/amd64` mono Dockerfile with given tags, GHA cache, `VITE_API_BASE_URL=/api/v1`, `--push` by default or `--load` when `SECPAT_PUSH_DOCKER=false`.

- [x] **Step 5: Verify Task 1**

Run bump tests, baseline checks (`0.3.1` fails, `0.4.0` passes, `0.2.3` fails), manifest generation for `v0.4.0` into temp dir, Docker script with stub `docker`, and `bash -n scripts/release/*.sh`.

---

### Task 2: Semantic Release Config, Dependencies, and Rules Test

**Files:**
- Modify: `package.json`, `package-lock.json`
- Modify: `release.config.cjs`
- Modify: `scripts/release/test-release-rules.mjs`

- [x] **Step 1: Install `@semantic-release/changelog` and `@semantic-release/git`**

- [x] **Step 2: Rewrite `release.config.cjs`**

Set `tagFormat: 'v${version}'`, monorepo analyzer rules, changelog plugin, exec `prepareCmd` calling `prepare-monorepo-release.sh`, git plugin with 8 assets and header-only `[skip ci]` bot commit message, github plugin uploading 3 release-dist assets with comments/labels disabled.

- [x] **Step 3: Update `test-release-rules.mjs` and run it**

Verify tag format, plugin presence/config/assets/message, all release rules across scopes/unscoped + housekeeping + bot commit, and highest release wins. Add `release:test-bump` script if helpful.

---

### Task 3: Unified GitHub Actions Workflow

**Files:**
- Modify: `.github/workflows/release.yml`
- Delete: `.github/workflows/android-release.yml`
- Modify: `commitlint.config.cjs` (comment only)

- [x] **Step 1: Replace `release.yml`**

Implement single job triggered on `push: main` and `workflow_dispatch(api_base_url)` with pinned setup actions, Node 26/Java 17/Flutter 3.47.4/Docker Buildx, GHCR login via `GITHUB_TOKEN`, `npm ci`, baseline/signer verification, `flutter pub get`, explicit bot git identity, and `npx semantic-release` with all release secrets.

- [x] **Step 2: Delete `android-release.yml` and validate YAML/syntax**

Parse workflow YAML and check no duplicate release triggers remain.

---

### Task 4: Android OTA Compatibility for `v*` + Legacy `mobile-v*`

**Files:**
- Modify: `apps/server/config/mobile_update.php`
- Modify: `apps/server/app/Services/Mobile/AndroidUpdateService.php`
- Modify: `apps/server/tests/Feature/MobileUpdateApiTest.php`
- Modify: `apps/server/.env.example`

- [x] **Step 1: Update config and `parseTag()`**

Default `tag_prefix` to `v`, add `legacy_tag_prefixes` `['mobile-v']`; parse any configured prefix with strict SemVer and existing version-code bounds.

- [x] **Step 2: Update/add tests**

Update tag helper for `v*`, adjust 404 test not to include old `v0.2.2` as "ignored", add tests: valid `v0.4.0` beats `mobile-v0.3.1`; invalid/missing manifest `v0.4.0` falls back to valid `mobile-v0.3.1`; legacy `mobile-v0.3.1` still works. Run `php artisan test --filter=MobileUpdateApiTest`, `pint --test`, and dashboard APK release test.

---

### Task 5: Documentation and Final Verification

**Files:**
- Modify: `docs/release/android-release-process.md`
- Modify: `docs/superpowers/specs/2026-12-26-monorepo-semantic-release-design.md` (status)
- Modify: this plan (checkboxes)

- [x] **Step 1: Update release documentation** for unified `v*` pipeline, bot identity, Docker tags, baseline `v0.3.1`, and OTA compatibility.

- [x] **Step 2: Run full verification**

`npm run release:test-rules`, `npm run release:test-bump`, `bash -n scripts/release/*.sh`, baseline checks, Docker stub test, `php artisan test --filter=MobileUpdateApiTest`, `pint --test`, dashboard apk-release vitest, commitlint bot message test, workflow YAML parse, `npm run release:dry-run` if feasible.

- [x] **Step 3: Commit changes in logical Conventional Commits** (excluding untracked storage/skills artifacts) and report local unpushed state + `v0.3.1` baseline tag push requirement.
