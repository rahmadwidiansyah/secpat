# Phase 4 Backend — Biometric Verification (Ingestion + Review)

Implementation notes for the Phase 4 backend slice. Scope: server-side
ingestion of on-device face verification results and supervisor review,
**without ever receiving or storing face embeddings/templates**. The Flutter
on-device matching slice (LiteRT, enrollment, liveness, fallback UI) is a
separate plan, blocked on a validated `.tflite` model, and is NOT in this doc.

Design: `docs/superpowers/specs/2026-12-06-phase4-biometric-design.md`
Tests: `cd apps/server && php artisan test tests/Feature/Mobile/FaceVerificationTest.php --compact`

## Invariants (enforced by tests)

- `face_verifications` has **no** `embedding`/`template`/`landmark` column and
  accepts none. Any such key in a create payload is hard-rejected with
  `EMBEDDING_NOT_ALLOWED` (422). See `FaceVerificationController::FORBIDDEN`.
- `result` ∈ `passed|failed|manual_review|unavailable` (unknown → 422
  `INVALID_RESULT`).
- `liveness_result` nullable, ∈ `passed|failed|inconclusive|not_checked`
  (unknown → 422 `INVALID_LIVENESS_RESULT`).
- `similarity_score` is `decimal(5,4)` in `[0,1]`; out-of-range/non-numeric →
  422. Stored, but **never emitted in the sync payload** (see
  `FaceVerificationService::payload`).
- `review_status` is server-set, not client-settable on create:
  `manual_review|unavailable` → `pending`, else `not_required`.
- FK ownership is null-safe and cross-guard-protected:
  `duty_session_id`/`patrol_session_id`/`patrol_event_id` must belong to the
  creating guard, else 422 (`DUTY_SESSION_NOT_OWNED` /
  `PATROL_SESSION_NOT_OWNED` / `PATROL_EVENT_NOT_OWNED`).
- Creating a face verification does **not** create a `patrol_events` row and
  does **not** mutate any `patrol_session`/`incident` status.
- Authz: `POST /face-verifications` requires `role:guard` + a bound active
  device. Read (`GET`) allows `guard` (own) or `supervisor` (all).
  Review requires `role:supervisor`.

## Schema

`face_verifications` (migration `2026_12_06_100800`): uuid PK,
`guard_user_id`, `device_id` (both `restrictOnDelete`); nullable FKs
`duty_session_id`, `patrol_session_id`, `patrol_event_id` (all
`restrictOnDelete`); `purpose`(30), `result`(20), `liveness_result`(20,null),
`model_version`(80,null), `threshold_profile`(40,null),
`similarity_score`(5,4,null), `performed_at_device`(timestamptz,null),
`received_at_server`(timestamptz,null), `review_status`(20, default
`not_required`), `review_note`(text,null), `timestampsTz`. CHECK
constraints restrict `result`, `liveness_result`, `review_status` to the
values above.

## Endpoints

All under `/api/v1`. Envelope `{ message, code }` for domain errors.

Mobile (`ResolvesBoundDevice`):
- `POST /face-verifications` (guard, bound device) → `201 {data}`.
  Rejects forbidden biometric keys, unknown enums, out-of-range score.
  `received_at_server=now()`; `review_status` derived from `result`.
  Records `face_verification` sync change + audit `face.verification_recorded`.
- `GET /face-verifications` (guard own / supervisor all; optional
  `?review_status=`) → `200 {data}`.
- `GET /face-verifications/{id}` (owner or supervisor, else 403 `FORBIDDEN`)
  → `200 {data}`.

Admin (`role:supervisor`, `prefix admin`):
- `GET /admin/face-verifications/review-queue` → pending items (limit 100,
  desc `received_at_server`, eager guard/patrol/device).
- `PATCH /admin/face-verifications/{id}/review` body `{review_note}` (required,
  ≤2000). Non-`pending` → `409 FACE_VERIFICATION_ALREADY_REVIEWED`. Sets
  `review_status=reviewed` + `review_note`; does **not** change `result`,
  patrol, or incident. Audit `face_verification.reviewed`.

## Sync + audit

- `SyncChangeRecorder::record('face_verification', id, payload)` where
  `payload` excludes `similarity_score`, any embedding/template/landmark, and
  `review_note` (raw score and biometric material never leave the device /
  never cross sync). Consumed by the existing mobile sync pull.
- Audits: `face.verification_recorded` (result, liveness, review_status),
  `face_verification.reviewed` (supervisor).

## Rulings / caveats

- Two ingestion paths coexist: this canonical `POST /face-verifications` plus
  the pre-existing `EventIngestionService` `face.*` event path (added earlier).
  The canonical path accepts `similarity_score`; the `face.*` event path
  rejects raw score. Neither syncs a raw score. Both are kept; the canonical
  REST endpoint is the one mobile should use going forward.
- `FaceVerification` model was extended to a superset (added `review_note`,
  preserved original fields). Non-git repo; verified green by the full suite.
