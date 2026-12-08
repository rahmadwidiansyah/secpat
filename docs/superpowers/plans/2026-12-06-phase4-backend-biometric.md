# Phase 4 Backend Biometric Verification Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add backend ingestion + review for Phase 4 biometric verification without ever receiving or storing face embeddings/templates.

**Architecture:** `FaceVerification` model + `FaceVerificationService` + `FaceVerificationController`. Guard records on-device result; server validates envelope; `result`/`liveness_result` stored; `similarity_score` stored but never emitted in sync; `face.*` not patrol checkpoint events; random selfie photo via existing `media_assets`. Supervisor can review. Audit + sync `face_verification`. **No LiteRT/Flutter in this slice.**

**Tech Stack:** Laravel 13 + PostgreSQL + Sanctum + existing `SyncChangeRecorder` + `AuditLogger`. No model asset.

**Spec:** `docs/superpowers/specs/2026-12-06-phase4-biometric-design.md` (chosen option 2, backend slice first; Flutter matching held on validated `.tflite`)

## Global Constraints

- `face_verifications` table exists; no embedding/template column; **no embedding accepted**.
- `result` ∈ `passed|failed|manual_review|unavailable`; `liveness_result` ∈ `passed|failed|inconclusive|not_checked` (nullable); `review_status` ∈ `not_required|pending|reviewed`; `similarity_score` decimal(5,4) nullable.
- `purpose` required (string ≤30). `model_version` ≤80. `threshold_profile` ≤40.
- Event names `face.verification_completed` / `face.verification_failed` map to result; `face.verification_requested` not persisted as a result.
- **No raw `similarity_score`, embedding, landmark, template, or raw biometric in sync payload.**
- random selfie photo → `media_assets` `media_role=random_selfie`; face verification separate.
- Bound active device for mobile; guard role; supervisor for review. `POST` requires `duty_session_id`? nullable; `patrol_session_id`? nullable; `patrol_event_id`? nullable.
- No fake matching; no model. `result=unavailable` + `review_status=pending` when no on-device model (client reports; server doesn't infer).
- `.agent`, `.agents`, `skills-lock.json` gitignored. Repo not git; test evidence replaces commits.

## Review Focus

- **No embedding/biometric leakage in sync or audit** — assert serialized payload has no `embedding|template|landmark|similarity_score`. Owned by Task 1.
- **Unknown `result`/`liveness_result` rejected** (422) not silently accepted. Owned by Task 1.
- **`similarity_score` out of range** (<0 or >1 / not finite) rejected. Owned by Task 1.
- **Foreign `duty_session_id`/`patrol_session_id`/`patrol_event_id`** — reject or null-safe, no cross-guard. Owned by Task 1.
- **`manual_review`/`unavailable` → `review_status=pending`, not `not_required`.** Owned by Task 1.
- **Review without note for `reviewed`?** `review_note` optional but `review_status=reviewed` by supervisor only. Owned by Task 2.
- **Ack/review does not change patrol/incident status.** Owned by Task 2.
- **Non-guard cannot create; non-supervisor cannot review.** Owned by Task 1/2.
- **No model claim.** This slice doesn't run LiteRT. Owned by docs.

---

### Task 1: FaceVerification model + ingestion

**Files:**
- Create: `apps/server/app/Models/FaceVerification.php`
- Create: `apps/server/app/Services/Mobile/FaceVerificationService.php`
- Create: `apps/server/app/Http/Controllers/Api/V1/Mobile/FaceVerificationController.php`
- Modify: `apps/server/routes/api.php`
- Test: `apps/server/tests/Feature/Mobile/FaceVerificationTest.php`

**Interfaces:**
- Consumes: `App\Models\Device`, `App\Models\User`, `App\Models\DutySession`, `App\Models\PatrolSession`, `App\Models\PatrolEvent`, `App\Support\AuditLogger`, `App\Services\Mobile\SyncChangeRecorder`, `App\Exceptions\ApiException`, `ResolvesBoundDevice`.
- Produces:
  - `FaceVerification` model (`HasUuids`).
  - `FaceVerificationService::record(User $guard, Device $device, array $data): FaceVerification`
  - `FaceVerificationService::review(User $supervisor, FaceVerification $fv, array $data): FaceVerification` (Task 2; can be added Task 2)
  - `POST /api/v1/face-verifications` (role guard + bound device) → 201 `{data}`.
  - `POST /api/v1/face-verifications/from-event`? **Not implemented.** Use `POST /face-verifications`.
  - `GET /api/v1/face-verifications` (guard own; supervisor all).
  - `GET /api/v1/face-verifications/{id}` (owner/supervisor).

- [ ] **Step 1: Write the failing test** (`FaceVerificationTest`)

```php
public function test_guard_can_record_a_face_verification_result_without_embedding(): void
{
    [$guard, $device, $token] = $this->guardWithDevice();
    $this->publishedAssignment($guard); // factory side effects not required for face

    $response = $this->withToken($token)->postJson('/api/v1/face-verifications', [
        'purpose' => 'random_selfie',
        'result' => 'passed',
        'liveness_result' => 'passed',
        'model_version' => 'mobilefacenet-x',
        'threshold_profile' => 'default',
        'similarity_score' => 0.93,
        'performed_at_device' => now()->toIso8601String(),
        'event_type' => 'face.verification_completed',
    ])->assertCreated();

    $this->assertDatabaseHas('face_verifications', ['id' => $response->json('data.id'), 'result' => 'passed', 'review_status' => 'not_required']);
}
```

Assert rejection tests:
- `test_embedding_or_template_payload_is_rejected`: send `embedding`, `template`, `landmark`, `face_template`, `raw_image_base64` → 422; `assertDatabaseCount('face_verifications', 0)`.
- `test_unknown_result_is_rejected`: `result=nope` → 422.
- `test_unknown_liveness_result_is_rejected`: `liveness_result=nope` → 422.
- `test_similarity_score_out_of_range_is_rejected`: `1.5`/`-0.1` → 422.
- `test_manual_review_and_unavailable_require_supervisor_review`: result `manual_review`/`unavailable` → `review_status=pending`.
- `test_failed_face_verification_does_not_accuse_and_does_not_change_patrol_status`: result `failed` → stored; no patrol status change.
- `test_face_verification_requires_bound_device`.
- `test_face_verification_requires_guard_role` (supervisor cannot create? `role:guard`). 
- `test_sync_payload_does_not_contain_raw_similarity_or_embedding`.
- `test_owner_or_supervisor_can_view_other_cannot`.

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && php artisan test tests/Feature/Mobile/FaceVerificationTest.php --compact`
Expected: FAIL with missing route/model `FaceVerification`.

- [ ] **Step 3: Implement `FaceVerification`, `FaceVerificationService::record`, controller, routes**

`FaceVerification::create([...])`. Validation in controller + service. `review_status` = `pending` for `manual_review|unavailable`, else `not_required`. `received_at_server=now()`. `review_status` not client-settable on create. `similarity_score` only `0..1`. Store but don't sync. `record` calls `SyncChangeRecorder::record('face_verification', id, payload)` + `AuditLogger::log('face.verification_recorded', ...)`. Payload excludes `similarity_score`, `embedding`, `template`, `landmark`. **No `patrol_event` creation; no `PatrolSession` mutation.**

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/server && php artisan test tests/Feature/Mobile/FaceVerificationTest.php --compact`
Expected: PASS. Full suite `php artisan test --compact` still green.

- [ ] **Step 5: No commit (repo not git).** Record test evidence.

### Task 2: Supervisor review

**Files:**
- Modify: `apps/server/app/Services/Mobile/FaceVerificationService.php`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/FaceVerificationAdminController.php` (create)
- Modify: `apps/server/routes/api.php`
- Test: `apps/server/tests/Feature/Mobile/FaceVerificationTest.php`

**Interfaces:**
- Consumes `FaceVerification`, `FaceVerificationService`, `role:supervisor`.
- Produces `PATCH /api/v1/admin/face-verifications/{id}/review` body `{review_status: reviewed|pending, review_note?}` → `FaceVerificationService::review(...)`. `reviewed` → `review_status=reviewed`; does not change `result`, patrol, incident. audit `face.verification_reviewed`. sync `face_verification`.
- `GET /api/v1/admin/face-verifications` (supervisor; filter `review_status=pending`).

- [ ] **Step 1: Write failing test** `test_supervisor_can_review_pending_face_verification` + `test_non_supervisor_cannot_review` + `test_review_does_not_change_result_or_patrol`.
- [ ] **Step 2: Run, verify fails.**
- [ ] **Step 3: Implement `review`.**
- [ ] **Step 4: Run, verify passes; full suite.**
- [ ] **Step 5: No commit.**

### Task 3: `face.*` patrol event payload (non-checkpoint) [optional, within backend slice]

**Decision:** `face.*` are **not** checkpoint events and are **not** routed through `EventIngestionService` checkpoint resolution. `POST /face-verifications` is canonical. `event_type` accepted on create for audit only. `face.verification_failed` → result `failed`; `face.verification_completed` → result required. No `patrol_events` row required. No `UNSUPPORTED_EVENT_TYPE` for `face.*` here.

### Task 4: Docs + OpenAPI

**Files:**
- Modify `packages/api-contracts/openapi/openapi.yaml` add `/face-verifications`, `/admin/face-verifications`, `/admin/face-verifications/{id}/review`.
- Modify `docs/implementation/MOBILE_BACKEND_PHASE2.md` or create `docs/implementation/PHASE4_BIOMETRIC_BACKEND.md`.
- Modify `docs/superpowers/specs/2026-12-06-phase4-biometric-design.md` status `backend slice implemented`; Flutter matching still blocked on `.tflite`.

## Self-Review

1. **Spec coverage:** `face_verifications` table; `face.*`; `result`/`liveness_result`/`model_version`/`threshold_profile`/`performed_at_device`; no embedding; random_selfie separate; manual_review; supervisor review; sync. ✅ Task 1/2/3/4.
2. **Step scan:** concrete signatures + test names. No TBD. 
3. **Type consistency:** `record(User,Device,array): FaceVerification`; `review(User,FaceVerification,array): FaceVerification`. 
4. **Review Focus:** 9 items above; tests added to owning tasks. 
5. **Proportion:** plan shorter than implementation.

## Flutter slice (NOT in this plan)

Blocked on a validated `.tflite` model. No `tflite_flutter`, no matching, no enrollment activation, no claiming biometric matching. Separate plan after model is supplied.
