# Mobile Backend Implementation Plan (Phase 2)

**Scope:** Duty sessions, patrol sessions/events, sync push/pull, media upload,
incidents + urgent broadcast. Backend only; Flutter UI and dashboard UI stay out.

**Source of truth:** `docs/features/backend/03_scheduling_duty_and_patrol.md`,
`docs/features/backend/04_sync_ingestion_and_media.md`,
`docs/features/backend/05_incident_broadcast_and_pdf.md`,
`docs/architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md`,
`docs/api/03_SYNC_PROTOCOL_SPECIFICATION.md`.

## Decisions carried from Phase 1

- Mobile uses Sanctum bearer tokens with `role:guard` + `device:{id}` abilities.
- One active duty session per guard, one in-progress patrol session per duty
  session, one active device per guard (enforced by partial unique indexes).
- Patrol sessions snapshot route checkpoints and random-selfie plan at start.
- Events are immutable; `sync_receipts` is the idempotency ledger.
- QR signature verification uses the existing Ed25519 service and public keys.
- `sync_changes.cursor` is the monotonic pull cursor.

## Tasks

1. **Duty sessions** — `POST /duty-sessions/start`, `POST /duty-sessions/{id}/end`.
2. **Patrol sessions** — start snapshot, show, events, complete with fixed/flexible rules.
3. **Event ingestion** — shared service used by patrol events + sync push.
4. **Sync** — push (idempotent per event), pull (monotonic cursor, audience filter), status.
5. **Incidents** — create with server report number, urgent recipient snapshot,
   list/urgent/show/acknowledge, admin priority/status/assign/action.
6. **Media** — upload sessions, content upload fallback, completion verification,
   authorized download.
7. **Contract + docs** — OpenAPI paths/schemas, implementation notes, full suite.

## Out of scope for this slice

- FCM delivery implementation (queue job placeholder only).
- PDF rendering/versioning is **not** part of this slice; implemented separately in Phase 3 (`GenerateIncidentPdfJob` + `IncidentDocumentController`).
- Flutter client and Vue dashboard.
