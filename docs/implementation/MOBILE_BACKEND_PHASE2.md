# Mobile Backend Phase 2 — Duty, Patrol, Sync, Media, Incidents

Implementation notes for the slice defined in `MOBILE_BACKEND_PLAN.md`.
Backend only; Flutter and Vue are out of scope. Tests: `cd apps/server && php artisan test`.

## Shared conventions

- Mobile uses Sanctum bearer tokens with `role:guard` + `device:{id}` abilities.
  Duty/patrol/sync/media require a **bound active device**
  (`ResolvesBoundDevice::boundDevice` → `DEVICE_NOT_BOUND` / `DEVICE_REVOKED`).
  Incident endpoints allow guard or supervisor.
- Domain errors render as `{ message, code }`. `ApiException` carries `errorCode`.
  `PatrolIncompleteException` adds `missing_checkpoint_ids`.
- `SyncChangeRecorder` appends to `sync_changes.cursor` (monotonic). Mobile pull
  reads it with audience filtering.

## Task 1 — Duty sessions

`POST /api/v1/duty-sessions/start`, `POST /api/v1/duty-sessions/{id}/end`.
`DutySessionService`: assignment owned by guard, schedule published, not cancelled,
within `early_start_minutes`/`late_grace_minutes`, one active duty per guard
(app + partial unique index), duty end rejected while a patrol is in progress.
Audit `duty.started` / `duty.ended`. Emits `duty_session` sync changes.

## Task 2 — Patrol sessions

`POST /patrol-sessions`, `GET /patrol-sessions/{id}`,
`POST /patrol-sessions/{id}/events`, `POST /patrol-sessions/{id}/complete`.
`PatrolSessionService::start` snapshots route checkpoints + random-selfie plan
into `patrol_sessions.route_snapshot`, creates `patrol_session_checkpoints`,
`run_number`, `route_version_snapshot`. One in-progress patrol per duty. On
complete, required checkpoints must be `visited|skipped|exception`
else `PATROL_INCOMPLETE`. Guard can only view own session; supervisor any.

## Task 3 — Event ingestion

`EventIngestionService::ingest(actor, device, session, event)` shared by
`POST /patrol-sessions/{id}/events` and `POST /sync/push`.
- Event types: `patrol.checkpoint_scanned`, `patrol.checkpoint_skipped`,
  `checklist.submitted`.
- Fixed-route order: scanning a later checkpoint while earlier required are
  `pending` → rejected `FIXED_ROUTE_ORDER_VIOLATION`; skip frees order.
- Re-scan → `warning` / `CHECKPOINT_REVISITED`, `visit_count` increments.
- Foreign checkpoint → `CHECKPOINT_NOT_IN_SESSION`.
- Checklist results persisted to `patrol_checklist_results`.
- `sync_receipts` (`device_id` + `client_event_uuid`, `local_sequence`,
  `payload_sha256`) idempotency. Same id + same hash → `duplicate`;
  same id + different hash → `EVENT_ID_PAYLOAD_MISMATCH`.
- Per-event result `accepted | duplicate | rejected | retryable_error`;
  accepted events emit `patrol_session` sync change (`server_change_id`).

## Task 4 — Sync

- `POST /sync/push` (`sync_batch_id`, `device_id`, `installation_id`, `events`
  ≤100, ≤1MB). `device_id` must match bound device (`DEVICE_MISMATCH`).
  Per-event `results` + `next_pull_cursor` + `server_time`. One invalid event
  never fails the batch.
- `GET /sync/pull?cursor=&limit=` → `from_cursor`, `next_cursor`, `has_more`,
  `server_time`, `changes[]`. `operation` = `upsert|delete`.
- Cursor monotonic; `CURSOR_EXPIRED` if cursor past end or before pruned prefix.
- Audience filtering: guard sees master data + own `duty_session`/`patrol_session`
  + `incident`s where reporter/recipient; supervisor sees all.
  `device_sync_cursors` tracks `last_pull_cursor`.
- `GET /sync/status`.
- `GET /bootstrap` adds `initial_change_cursor`.

## Task 5 — Incidents + urgent broadcast

`IncidentService`. `POST /incidents`, `GET /incidents`, `GET /incidents/urgent`,
`GET /incidents/{id}`, `POST /incidents/{id}/acknowledge`.
Admin: `PATCH /admin/incidents/{id}/priority` (reason required + `priority_changed`),
`PATCH /admin/incidents/{id}/status`, `POST /admin/incidents/{id}/assignments`,
`POST /admin/incidents/{id}/actions`.
- Report number `INS/YYYY/MM/NNN` transactional with `document_sequences`
  `lockForUpdate`; period `YYYY-MM`; not client-supplied.
- `incident_priorities`, `incident_categories` seeded by migration
  `2026_12_06_101200_seed_incident_reference_data`. `urgent` → `broadcast_to_on_duty`.
- Urgent broadcast snapshot at `received_at_server`: all `duty_sessions.status =
  active`, excluding reporter → `incident_recipients`. `DispatchUrgentIncidentPush`
  queue placeholder (FCM deferred). `incident` sync change recorded.
- Acknowledgement sets `incident_recipients.acknowledged_at`; does not change
  `incidents.status`. Urgent inbox excludes acknowledged.
- Status `submitted→verified→in_progress→resolved→closed` + `rejected`;
  supervisor may resolve/close directly. `incident_actions` + `audit_logs`.
- PDF (`incident_documents`) **implemented** in Phase 3 via `GenerateIncidentPdfJob` (Dompdf) + `IncidentDocumentController`; `POST /admin/incidents/{id}/documents`, `GET .../documents`, `GET /admin/documents/{id}/download`; immutable `version` + `supersedes_document_id`. (This Phase 2 slice shipped incidents; PDF added in Phase 3.)

## Task 6 — Media

`MediaService`. `POST /media/upload-sessions`, `PUT /media/{id}/content`
(local private disk fallback), `POST /media/{id}/complete`,
`GET /media/{id}/download`, `GET /evidences/{id}/download`.
- MIME whitelist `image/jpeg`, `image/png`, `application/pdf`. Role whitelist
  `checkpoint_photo`, `random_selfie`, `incident_photo`, `resolution_photo`.
- Local `local` disk (`storage/app/private`). `upload_id` = `media_assets.id`.
- Completion verifies physical file exists, actual `size_bytes`, actual `sha256`
  == claimed; mismatch → `storage_status='quarantined'` + `MEDIA_INTEGRITY_MISMATCH`.
  Stored → `storage_status='stored'`, `received_at_server`, `media` sync change.
- `patrol_event_media` link when `patrol_event_id` supplied + event owned.
- Authorized download; `media_id` idempotent retry. Independent of event metadata.

## Task 7 — Contract + docs

OpenAPI `packages/api-contracts/openapi/openapi.yaml` expanded with duty, patrol,
sync, media, incident + admin incident paths. This document. Full suite + Pint.

## Not in this slice / implemented elsewhere

- FCM delivery (queue placeholder only).
- PDF rendering/versioning implemented in Phase 3 (`GenerateIncidentPdfJob` + `IncidentDocumentController`).
- Incident `media_ids` wiring implemented: `incident_attachments` on create + `incident_action_media` on admin actions for `stored` media owned by actor.
- Flutter full client and full Vue dashboard not part of this backend slice.
