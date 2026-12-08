# Phase 4 — Biometric Verification Integration (Backend + Flutter on-device)

**Status:** backend slice implemented; Flutter matching still blocked on validated `.tflite` model
**Scope chosen:** option 2 (backend Laravel + Flutter on-device LiteRT)
**Project source:** `docs/prd/PROJECT_PLAN.md` §Phase 4 + `docs/features/backend/04_sync_ingestion_and_media.md` §2.5

## Intent & why

Verify the guard's identity during patrol without sending biometric data to the
server. On-device matching + liveness; backend records only verification
results. Supports supervised enrollment, random selfie, and retry/fallback when
face capture fails.

## Goals

- Supervised enrollment producing an encrypted local face template.
- On-device face embedding + liveness + matching against local template.
- `face.verification_completed` / `face.verification_failed` patrol events.
- Persist results to `face_verifications`; no embedding on server; no raw
  biometric upload by default; selfie photo via `media_assets`, not biometric DB.
- Random-selfie challenges already snapshotted at patrol start
  (`patrol_sessions.route_snapshot.selfie_challenges`).
- Supervisor review for `manual_review` / `unavailable`.

## Non-goals / anti-goals

- Sending face embeddings to Laravel. **Failure if it happens.**
- Server-side biometric matching. **Failure if it happens.**
- Shipping a fabricated model or claiming matching works without a real model.
  **Failure if it happens.**
- Changing incident/patrol/sync contracts already shipped in Phase 2.
- Flutter full app rebuild; this adds a `face_verification` feature to existing
  `apps/mobile`.

## Constraints

- Laravel 13 backend already has `face_verifications` table; no `FaceVerification`
  model yet; no incident change needed.
- Flutter `apps/mobile` is Phase-0 PoC; `face_verification` feature has
  encrypted vault (`LocalFaceTemplateVault`, AES-GCM + Android Keystore key)
  and a setup screen, but **no LiteRT package** and **no model asset**.
- `assets/ml/face_embedding/` + `assets/ml/liveness/` exist but only `.gitkeep`.
- No bundled `.tflite` model in repo; no model file to download here.
- UU PDP: biometric data local encrypted; consent; delete + re-enrollment.

## Current state

**Backend (`apps/server`):** `face_verifications` schema exists
(`result` passed/failed/manual_review/unavailable; `liveness_result`
passed/failed/inconclusive/not_checked; `review_status`
not_required/pending/reviewed; `similarity_score`; no embedding column).
No `FaceVerification` model; no event handler; no sync change. Face selfie
photos go through `media_assets` + `patrol_event_media`. Phase 2 suite: 70
passing.

**Flutter (`apps/mobile`):** `LocalFaceTemplateVault` saves encrypted
`List<double>` embedding locally; `FaceVerificationSetupScreen` checks for
`assets/ml/face_embedding/mobilefacenet.tflite`, shows data protection,
enrollment disabled, states embedding/template/score not sent to server. No
`tflite_flutter`. No matching engine. No `face_verifications` client DTO.

## Approaches

### A. Backend-only (not chosen)
Add `FaceVerification`, ingest `face.*`, sync. No LiteRT. Smallest. But user
chose option 2.

### B. Backend + Flutter LiteRT (chosen)
- **Backend:** `FaceVerification` model + `FaceVerificationService` + ingest
  `face.verification_completed`/`face.verification_failed` via
  `EventIngestionService` + `POST /face-verifications`? + sync `face_verification`.
- **Flutter:** `tflite_flutter`; `FaceEmbeddingEngine` interface;
  `LiteRtFaceEmbeddingEngine` (loads model if asset present; returns
  `unavailable` otherwise); `LivenessEngine`; `FaceMatcher` cosine similarity;
  supervised enrollment UI; random-selfie flow; `face.*` outbox events; retry
  fallback; **no embedding to server**.
- **Model:** pluggable asset `assets/ml/face_embedding/*.tflite` +
  `assets/ml/liveness/*.tflite`. Real matching only active when a validated
  model is supplied; otherwise `result=unavailable` + supervisor review.

### C. Add `tflite_flutter` only, no model
Add dependency + interface; can't claim matching. Subset of B.

## Recommended

**B with explicit model-asset gate.** Honest status: infrastructure + backend
ingestion + encrypted local vault + UI + tests; **real biometric matching is
not claimed until a validated `.tflite` model is supplied.** Without a model,
`result=unavailable`, `review_status=pending`, no fake success. Two sub-slices:

1. **Backend slice** (testable now): `FaceVerification`, ingest `face.*`,
   sync, audit, supervisor review. (TDD.)
2. **Flutter slice**: `tflite_flutter`, `FaceEmbeddingEngine`, matching,
   liveness, enrollment, random selfie, outbox; real matching gated on model
   asset; not claimed without it.

## Blocker

No validated LiteRT `.tflite` face-embedding or liveness model in repo and no
source to fetch one. Cannot implement or verify real on-device matching without
a model. Need model choice: supply a model file, or ship infrastructure +
`unavailable` fallback?

## What's left to builder

- Exact `tflite_flutter` version (not guessed).
- Exact `threshold_profile` + `similarity_threshold` per model.
- Whether `face.*` is a patrol event type vs separate `POST /face-verifications`.
- Whether supervisor review UI in Flutter or dashboard (dashboard is Phase 3;
  Vue out of scope here).
- FCM/PDF/Phase3 leftovers unaffected.

## Out of scope

- Server-side biometric matching; embedding storage on server; raw biometric
  upload; Phase 5 hardening; Vue dashboard changes.
