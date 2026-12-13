# Phase 3 UI Gaps — Supervisor Media Upload & Face Review Evidence

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** A supervisor can upload a resolution photo from the dashboard when recording an incident action, and the face review queue shows the captured photo, GPS, and download link without exposing raw scores.

**Architecture:** Add one supervisor-only multipart upload endpoint that stores a `MediaAsset` directly as `stored` (no device binding), then reuse the existing `POST /admin/incidents/{id}/actions` `media_ids` contract. Enrich the existing review-queue response with event media metadata and GPS through explicit allowlists.

**Tech Stack:** Laravel 12 + PostgreSQL, Vue 3 + TypeScript, Vitest, PHPUnit.

**Spec:** `docs/superpowers/specs/2026-12-09-phase1-gap-closure-design.md` §6 media constraints, §8.5–8.6 privacy rules.

## Global Constraints

- Media metadata only; never storage keys, binary content, embeddings, templates, or `similarity_score`.
- Supervisor upload reuses the media MIME whitelist and stores in the private disk; `uploaded_by_user_id` is the supervisor.
- Both routes stay behind `role:supervisor`; guard gets 403.
- No migration; `media_assets.device_id` is already nullable.
- Do not touch `security_patrol`; tests use `security_patrol_test`.
- Do not commit; the tree has earlier slices.

## Review Focus

- A supervisor cannot attach a photo uploaded by another user (existing `addAction` ownership check).
- A non-image or oversized upload is rejected 422 and creates no media row.
- The face review payload never includes `similarity_score` or `threshold_profile`.
- A face verification without a patrol event shows an empty media list and null GPS, not an error.
- `download_path` is null for unstored media.

---

### Task 1: Supervisor media upload endpoint (backend)

**Files:**
- Create: `apps/server/app/Http/Controllers/Api/V1/Admin/MediaUploadController.php`
- Modify: `apps/server/routes/api.php` (supervisor group)
- Test: `apps/server/tests/Feature/Admin/MediaUploadTest.php` (create)

- [ ] **Step 1: Failing test** — supervisor `multipart/form-data` POST `/api/v1/admin/media` with a small JPEG (`UploadedFile::fake()->image('resolution.jpg')`) → 201, `data.id`, DB row `storage_status=stored`, `uploaded_by_user_id=supervisor`. Guard token → 403. PDF/text file → 422 and no row.
- [ ] **Step 2: Run** `php artisan test tests/Feature/Admin/MediaUploadTest.php` → 404.
- [ ] **Step 3: Implement** validation `file` required file `mimes:jpg,jpeg,png` max 10240; read bytes; `sha256`; `storage_key = media/{uuid}/{safe original name}`; `Storage::disk('local')->put(...)`; create `MediaAsset` with `storage_status=stored`, `received_at_server=now()`, `source=upload`, supervisor as uploader, nullable GPS/captured fields; return `201 {data: {id, mime_type, size_bytes, sha256, download_path}}`. Register `Route::post('media', ...)` inside the supervisor group (not the device-bound group).
- [ ] **Step 4: Run** the test → PASS, then the full server suite.

### Task 2: Resolution photo in the incident action form (frontend)

**Files:** Modify `apps/dashboard/src/api/admin.ts`, `apps/dashboard/src/pages/IncidentDetailPage.vue`; create `apps/dashboard/tests/unit/incident-action-media.spec.ts`.

- [ ] **Step 1: Failing contract test** asserting `uploadMedia`, `resolutionFile`, `FormData`, `media_ids`, and `resolution_photo` appear where expected.
- [ ] **Step 2: Run** `npm test -- tests/unit/incident-action-media.spec.ts` → FAIL.
- [ ] **Step 3: Implement** `uploadMedia(file)` posting multipart to `/admin/media`; a file input (accept JPEG/PNG) in the Tindak lanjut section; on add action, upload first, then send `media_ids`; show upload errors; reset input on success.
- [ ] **Step 4: Run** the focused test, `npm test`, `npm run build`.

### Task 3: Face review queue media and GPS (backend)

**Files:** Modify `apps/server/app/Http/Controllers/Api/V1/Admin/FaceVerificationController.php`; Test: `apps/server/tests/Feature/Admin/FaceReviewQueueTest.php` (create).

- [ ] **Step 1: Failing test** — patrol fixture + `PatrolEvent` with GPS + `PatrolEventMedia` (stored `MediaAsset`) + `FaceVerification` (`review_status=pending`, `similarity_score=0.12`, `threshold_profile=default`) linked to the event. Supervisor GET `/admin/face-verifications/review-queue` → `data.0.guard.name`, `data.0.gps.latitude`, `data.0.media.0.download_path`, and `assertJsonMissingPath` for `similarity_score`, `threshold_profile`. Second: verification without event → `media: []`, `gps: null`. Guard → 403.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement** eager load `guardUser`, `device`, `patrolSession`, `patrolEvent.media.mediaAsset`; map each row through an explicit allowlist with `media` entries using `MediaAsset::forApiPayload()` and `gps` from the event; never serialize the model directly.
- [ ] **Step 4: Run** the test + full server suite.

### Task 4: Face review page evidence (frontend)

**Files:** Modify `apps/dashboard/src/pages/admin/FaceVerificationReviewPage.vue`; create `apps/dashboard/tests/unit/face-review.spec.ts`.

- [ ] **Step 1: Failing contract test** for `gps`, `media`, `download_path`, `apiUrl`, `Perlu review`, and absence of `similarity_score`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement** guard name, device, GPS text, media thumbnails with download links, review badge, keeping the note/review flow.
- [ ] **Step 4: Run** focused test, `npm test`, `npm run build`.

## Completion Verification

- [ ] `php artisan test`
- [ ] `npm test`
- [ ] `npm run build`
