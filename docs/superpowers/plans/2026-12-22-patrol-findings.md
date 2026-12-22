# Patrol Findings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement task-by-task. Use TDD: write each failing test first, run it, implement the minimum, and rerun.

**Goal:** Store light patrol findings separately from incidents. Guards can record findings from a failed checklist item or manually during patrol, with optional immediate resolution. Only open findings can be promoted by an admin into a linked incident without duplicating media or deleting finding history.

**Architecture:**
- Server: new `patrol_findings` and `patrol_finding_media` tables, `PatrolFinding`/`PatrolFindingMedia` models, `PatrolFindingService` for create/resolve/promote, validation inside `EventIngestionService::checklist()` for checklist findings, a mobile findings endpoint for idempotent manual creation, and an admin promotion endpoint. Admin patrol detail includes a `findings` relation grouped from the patrol session. Incident lists/stats/urgent broadcasts stay untouched because findings live in a separate table until promoted.
- Mobile: Drift schema v11 adds a `patrol_findings` table (local capture/history) and syncs via the existing outbox. Manual findings enqueue `patrol.finding_created` with a locally generated finding UUID; checklist findings are carried in `patrol.checklist` results and created on the server with their client finding UUID. Media uploads use existing `outbox_uploads` with finding roles, and sync holds finding creation until media uploads finish.
- Dashboard: `PatrolSessionDetail.findings` is rendered as a grouped "Temuan" section showing ID, note, urgency, handling status, photo count, linked incident reference, and an admin-only promote action for open unpromoted findings.

**Tech Stack:** Laravel/PHP (PostgreSQL, PHPUnit/Pest-style `php artisan test`), Flutter/Dart (Drift, Bloc, mocktail), Vue 3 + TypeScript (Vitest).

**Spec:**
1. Findings are separate patrol records, not incidents by default. Resolved findings never need to become incidents.
2. Normal checkpoint verification (pass/not_applicable + photos) remains ordinary patrol evidence and never creates findings.
3. Checklist `fail` creates a light finding; manual "Catat Temuan" is available during patrol both at a checkpoint and outside one (checkpoint nullable).
4. Finding input: required note, urgency `low|medium|high|urgent` (Rendah/Sedang/Tinggi/Darurat), optional photos, and immediate handling either open (`Belum ditangani`) or resolved (`Sudah ditangani langsung`).
5. Immediately resolved findings require a resolution note and allow an optional after-photo. Any resolved finding cannot be promoted.
6. Only admin/supervisor can promote an open finding into an incident. Promotion creates a linked incident carrying notes, urgency, patrol/session/duty/checkpoint/location context and photos without duplicating media assets. The finding remains as patrol history linked via `incident_id`.
7. Unpromoted findings never appear in incident lists, statistics, urgent broadcasts, or admin incident queue.
8. Admin patrol detail shows a grouped "Temuan" section with finding ID, note, urgency, status, photo count, and linked incident reference when promoted.
9. Offline creation uses outbox with idempotent sync; retries/duplicates never create duplicate findings, incidents, or media rows.
10. Never commit runtime storage files, secrets, `.env*`, keys, `google-services.json`, or build artifacts.

**Global Constraints:**
- Runtime storage under `apps/server/storage/` is untracked working data. Never stage it.
- Existing incident priority codes (`low`, `medium`, `high`, `urgent`) are reused for urgency; map names Rendah/Sedang/Tinggi/Darurat in UI.
- Do not change production QR signing env configuration.
- Preserve existing APIs and tests; new fields are additive.
- Mobile DB schema bump must be from 10 to 11 with an upgrade migration and updated migration tests.
- Promotion is transactional and locked on the finding row; non-open findings and already-promoted findings are rejected, and media links are unique.

## Review Focus
- Idempotency on client-provided finding UUID for manual and checklist paths.
- Promotion race: two concurrent promotions must not create two incidents.
- Media ownership/storage checks and no duplicate `MediaAsset` rows when promoting; finding media must not leak into `unlinked_media` or become unlinked.
- Immediate resolution requires a non-empty resolution note and cannot later be promoted.
- Unpromoted findings excluded from every incident query/stat/broadcast path (separate table guarantees this; add tests for incident index/urgent).
- Checklist pass/not_applicable does not create findings; only fail with required note/urgency does.
- Mobile offline queue ordering: media uploads complete before finding create; retries mark duplicate/accepted correctly.

---

## Tasks

### Server
- [ ] Add migration `2026_12_22_000000_create_patrol_findings_tables.php` with `patrol_findings` and `patrol_finding_media`; add models and relations on `PatrolSession`, `PatrolChecklistResult`, `Incident`, `MediaAsset`.
- [ ] Add `PatrolFindingService` with `createForPatrol`, `createFromChecklistFail` (idempotent), and `promoteToIncident` (locked, only open + unpromoted, copies context/notes/priority, links stored reporter-owned media without duplicating `MediaAsset`/`IncidentAttachment` rows, records sync change and audit log).
- [ ] Extend `EventIngestionService::checklist()` so each `fail` result with finding metadata creates an idempotent finding in the same transaction; validate required note and resolution note; ignore `pass`/`not_applicable`.
- [ ] Add mobile route `POST /api/v1/patrol-sessions/{patrolSession}/findings` (idempotent by client finding UUID, ownership/in-progress checks, manual checklist optional + outside checkpoint), validation, and `PatrolFindingController`.
- [ ] Extend `MediaService::MEDIA_ROLES` for `finding_photo` and `finding_resolution_photo`; ensure finding media links to the finding and is excluded from admin `unlinked_media` without breaking event media.
- [ ] Extend admin `PatrolSessionController::show()` with `findings` payload (id, patrol_session_id, checkpoint context, source, note, urgency, handling_status, resolution note, resolution timestamp, photos with media metadata, incident reference `{id, report_number, title, status}` when linked) and admin route `POST /admin/patrol-sessions/{patrolSession}/findings/{finding}/promote` (supervisor guard). Promotion via `IncidentService`-compatible flow.
- [ ] Server tests (`PatrolFindingTest`, `PatrolFindingAdminTest`, additions to `PatrolSessionDetailTest`/`IncidentTest`): idempotent manual create, checklist fail creates finding and pass does not, resolved immediate requires note and cannot promote, admin-only promotion creates linked incident with media/context, second promotion rejected, unpromoted finding absent from incidents/urgent/stats, patrol detail grouping fields, unlinked media exclusion.

### Mobile
- [ ] Drift schema v11: add `PatrolFindings` table and DAO, add finding media link/attachment type support, write migration `from < 11`, update schema migration test expecting v11 and table existence.
- [ ] Domain entity `PatrolFinding`, repository methods: create manual finding (open or resolved with resolution note, optional photos/after-photo), create checklist findings via checklist results metadata, list findings for a session (local history). Repository persists finding + media assets locally and enqueues outbox (`patrol.finding_created` for manual; checklist findings embedded in `patrol.checklist` payload with client finding UUID/urgency/status/resolution/photos), queues media uploads with finding roles.
- [ ] Sync: handle `patrol.finding_created` in `SyncRepositoryImpl` (wait for media uploads, POST idempotent finding endpoint with server patrol session mapping, store server finding id map/status, accepted/duplicate handling), extend `patrol.checklist` payload to carry fail finding metadata, add media role resolution for finding roles, and tests for offline/idempotent sync.
- [ ] UI: manual "Catat Temuan" action on active patrol screen (outside checkpoint) with form: required note, urgency choices Rendah/Sedang/Tinggi/Darurat, open/resolved toggle, resolution note if resolved, optional photos and after-photo. Checklist fail UI captures urgency, required note, open/resolved, resolution note, optional finding photos/after-photo; pass/not_applicable unchanged.
- [ ] Mobile tests: repository outbox/idempotency, checklist fail metadata, resolved validation, sync duplicate/retry, schema migration; run `flutter analyze` and `flutter test`.

### Dashboard
- [ ] Extend `src/api/patrol.ts` with `PatrolFinding` types, `findings` on `PatrolSessionDetail`, and `promotePatrolFinding` API function.
- [ ] Add grouped "Temuan" section in `PatrolDetailPage.vue` (ID, note, urgency label, status label, photo count, linked incident reference/link, promote button only for open unpromoted findings with confirmation + error handling + reload) and styles.
- [ ] Update `patrol-detail.spec.ts` contract tests and run dashboard tests/build.
