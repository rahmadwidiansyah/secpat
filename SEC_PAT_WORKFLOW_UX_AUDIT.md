# SEC_PAT Workflow and UX Audit

- **Audit date:** 2026-12-18
- **Repository:** `/home/widi/Belajar/Magang/SecPat`
- **Scope:** backend API and database rules, supervisor dashboard, Flutter mobile app, cross-platform workflow and offline synchronization
- **Mode:** read-only audit. No source files, schema, migrations, or configuration were changed by this audit.
- **Deliverable:** this document only (`SEC_PAT_WORKFLOW_UX_AUDIT.md`).

## Evidence labels used in this document

| Label | Meaning |
| --- | --- |
| `[source]` | Direct inspection of source code, routes, migrations, or tests in this repository. |
| `[automated]` | Test/build result recorded during this workstream. |
| `[manual]` | Manual runtime verification recorded during this workstream. |
| `[assumption]` | Plausible but unverified behavior or deployment assumption; must be validated before implementation. |
| `[question]` | Open product or technical decision that requires owner confirmation. |

### Verification snapshot

- `[automated]` Recorded in this workstream: `flutter analyze` clean, `flutter test` 506 tests passed, and a debug APK was built.
- `[manual]` Recorded earlier in this workstream: production dashboard reachable at `https://secpat.widify.cyou/`; latest debug APK installed and launched on test device `192.168.1.108:36331`; migration `2026_12_17_000000_add_assignment_routes_and_shift_routes` applied in production.
- `[source]` Backend, dashboard, and mobile source were inspected for this audit. Server and dashboard test suites were not re-run during this read-only pass; they must be run during implementation verification (Section 18).
- `[source]` `git status` shows many pre-existing modified and untracked files from prior implementation work; this audit did not revert or overwrite them.

### Fixed business rules used as the audit baseline

1. Patrol is individual per guard.
2. There is a single supervisor center.
3. Urgent reports broadcast to all on-duty guards.
4. The supervisor owns incident documents and closure.
5. Photos belong to the main report.
6. Assignment routes and targets lock once duty starts.
7. Cancellation is blocked while duty or patrol work is active.
8. One active patrol session per duty session.
9. Per-`(duty_session_id, route_id)` run numbering.
10. Guards can view all incidents, but only urgent-report recipients acknowledge.

### Table of contents

1. Executive Summary
2. Project Architecture Overview
3. Existing System Workflow
4. Assignment Workflow Audit
5. Admin Dashboard Audit
6. Flutter Mobile Audit
7. Cross-Platform Consistency Audit
8. Identified Problems and Risks
9. Alternative Workflow Comparison
10. Recommended Assignment Workflow
11. Recommended Dashboard Information Architecture
12. Recommended Mobile Information Architecture
13. Recommended UI/UX Interaction Patterns
14. Proposed State and Status Lifecycle
15. Backend and API Implications
16. Offline-First and Synchronization Implications
17. Implementation Priority
18. Migration and Implementation Roadmap
19. Final Recommendations

---

## 1. Executive Summary

SEC_PAT is an offline-first security patrol system with a Laravel/PostgreSQL backend, a Vue supervisor dashboard, and a Flutter guard application. `[source]` The core domain model is strong: schedule assignments own one or more routes; execution status is derived from real duty and patrol sessions rather than set manually by a supervisor; route/checkpoint rules are enforced server-side; and mobile writes are queued through an idempotent outbox. `[source]` (`apps/server/app/Services/Admin/AssignmentProgressService.php`, `apps/server/app/Services/Mobile/DutySessionService.php`, `apps/server/app/Services/Mobile/PatrolSessionService.php`, `apps/server/app/Services/Mobile/EventIngestionService.php`)

The audit found four categories of risk:

1. **Incident status and acknowledgement drift across platforms.** `[source]` Backend and dashboard use the canonical lifecycle `submitted → verified → in_progress → resolved → closed` plus `rejected`. The mobile "Diproses" filter omits `verified`, the local acknowledgement path rewrites local status to `acknowledged`, and the urgent inbox offers "Konfirmasi" to guards who are not recipients. `[source]` (`apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart`, `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`, `apps/mobile/lib/features/incident/presentation/screens/urgent_inbox_screen.dart`, `apps/server/app/Services/Mobile/IncidentService.php`)
2. **Supervisor workflow friction.** `[source]` Incident triage always requires a priority-change reason, even for status-only work, and saves priority and status as two sequential calls. The dashboard overview does not receive schedule/assignment summary data, the duty monitor shows only presence rows, the map is a static site explorer, and reports lack an explicit assignment-execution section. `[source]` (`apps/dashboard/src/pages/IncidentDetailPage.vue`, `apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php`, `apps/dashboard/src/pages/admin/DutyMonitorPage.vue`, `apps/dashboard/src/pages/MapPage.vue`, `apps/dashboard/src/pages/admin/ReportsPage.vue`)
3. **Mobile entry-point and offline edge cases.** `[source]` The implemented task flow in the two-tab shell is the right primary path, but legacy `DutyHomeScreen`/`PatrolScreen` routes remain reachable through shell fallback code; text-only incident reports do not capture GPS; urgent acknowledgement failures can become terminal outbox rejections without an in-app explanation loop. `[source]` (`apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`, `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart`, `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`)
4. **Test and copy drift.** `[source]` The dashboard E2E spec still asserts the pre-redesign assignment page and English labels ("Atur penugasan", "Publish", "Published"), while the current UI uses inline assignment editing under "Jadwal" with "Terbit". Mobile copy says "Riwayat laporan di perangkat ini" while the feed loads remote data and caches it. `[source]` (`apps/dashboard/tests/e2e/functional-redesign.mjs`, `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`, `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart`)

**Priority verdict:** `[source]` No schema rollback or framework change is needed. The highest-value work is to align the incident lifecycle and acknowledgement contract first, simplify supervisor triage, then close the dashboard visibility gaps (schedule/assignment summary, duty context, reports) and the mobile offline/rejection feedback loop. The proposed state model keeps derived execution status authoritative and preserves the existing locking, overlap, cancellation, and run-numbering safeguards.

---

## 2. Project Architecture Overview

### 2.1 Components

| Layer | Component | Responsibility | Key files |
| --- | --- | --- | --- |
| Client (guard) | Flutter app `apps/mobile` | Presence, duty check-in/out, patrol execution, QR/checkpoint evidence, incident reporting, offline outbox, background sync | `lib/features/shell/`, `lib/features/tasks/`, `lib/features/duty/`, `lib/features/patrol/`, `lib/features/incident/`, `lib/features/sync/` |
| Client (supervisor) | Vue dashboard `apps/dashboard` | Overview, schedules and assignments, shifts, routes, incidents, duty monitor, patrol monitor/review, face review, reports, map | `src/pages/`, `src/pages/admin/`, `src/api/`, `src/lib/status.ts`, `src/lib/assignmentStatus.ts` |
| API | Laravel `apps/server` | Auth/roles, master data, schedules, assignments, mobile execution services, admin operations, sync push/pull, media, reports | `routes/api.php`, `app/Http/Controllers/Api/V1/`, `app/Services/Admin/`, `app/Services/Mobile/` |
| Data | PostgreSQL, MinIO | Relational source of truth, partial unique indexes/exclusion constraints, media object storage | migrations, `infra/docker/compose.yaml` |
| Cache | Mobile SQLite (Drift) | Offline schedule/route/patrol/incident state, outbox, sync cursors, schema v7 with assignment routes | `lib/core/database/` |

### 2.2 Role and route boundaries

`[source]` From `apps/server/routes/api.php`:

| Boundary | Middleware | Examples |
| --- | --- | --- |
| Guard mobile actions | `role:guard` | `presence`, `sos`, `duty-sessions/start|end`, `patrol-sessions`, `patrol-sessions/{id}/events`, `patrol-sessions/{id}/complete`, `face-verifications` |
| Shared guard + supervisor | `role:guard,supervisor` | sync push/pull, media, incident create/read, shared `patrol-sessions/{id}` GET, face-verification GET, `my/schedules`-adjacent access |
| Supervisor only | `role:supervisor` | all `/admin/*` endpoints, including schedules, assignments, incidents, overview, reports, duty/patrol admin |
| Authenticated only | `auth:sanctum` | `my/schedules`, bootstrap, checkpoints, routes, QR keys, incident priorities/categories |

### 2.3 Domain entities

- **Schedule** `[source]`: status `draft/published/cancelled/completed`; contains assignments; must have at least one active assignment to publish; cannot be deleted while assignments exist.
- **Schedule assignment** `[source]`: `id`, `schedule_id`, `guard_user_id`, status `assigned/accepted/cancelled/completed`, multi-route rows in `assignment_routes` with `route_id`, `sort_order`, `expected_patrol_count`; guard overlap constrained by a PostgreSQL exclusion constraint.
- **Duty session** `[source]`: one per assignment/guard; status `in_progress/completed`; start requires ownership, active guard, published schedule, duty window with grace, fresh online presence, and no other active duty; end is blocked while a patrol is in progress.
- **Patrol session** `[source]`: one in-progress per duty (partial unique index); per-`(duty_session_id, route_id)` `run_number`; snapshots route checkpoints/selfie plan; completion validates evidence; idempotent completion; supervisor force-complete with mandatory reason.
- **Events and media** `[source]`: event ingestion enforces ownership, active session, sync receipt/hash idempotency, checkpoint membership, fixed-order scanning, GPS/geofence tolerance, dwell, skip rules, checklist results, and biometric payload prohibition. Photos belong to the main incident report; patrol evidence is attached to the session.
- **Incident** `[source]`: statuses `submitted/verified/in_progress/resolved/closed/rejected`; urgent priority with `broadcast_to_on_duty` snapshots active duty sessions into `incident_recipients`; SOS snapshots fresh online presence excluding reporter; all guards view, only recipients acknowledge; supervisor owns priority/status/assignments/documents/closure.
- **Presence** `[source]`: `guard_presences` tracks online status and device; duty start requires fresh online presence; SOS targets only fresh online presence.

### 2.4 Architecture observations

- `[source]` The backend is the authority for assignment execution. `AssignmentProgressService` derives `execution_status` (`cancelled`, `not_started`, `missed`, `on_duty`, `patrolling`, `completed`, `incomplete`) and route progress from sessions; no persisted manual execution-status column exists.
- `[source]` Mobile offline-first ordering is sound: SQLite write first, outbox enqueue, media upload before dependent completion events, then sync push; `SyncPushService` isolates per-event outcomes and treats 4xx as terminal except retryable cases.
- `[source]` The dashboard already consumes derived assignment progress (`lib/assignmentStatus.ts`) and `ScheduleAdmin.vue` renders inline multi-route assignment editing, but other dashboard surfaces were not updated to expose the same execution context.

---

## 3. Existing System Workflow

### 3.1 Today-to-patrol flow (implemented)

```mermaid
flowchart TD
    A[Supervisor creates or edits shift template<br/>ShiftAdmin.vue] --> B[Supervisor creates schedule draft<br/>ScheduleAdmin.vue]
    B --> C[Add assignments: guard + one or more routes + expected_patrol_count]
    C --> D{Overlap or validation error?}
    D -- Yes --> C
    D -- No --> E[Publish schedule<br/>requires at least one active assignment]
    E --> F[Guard app pulls schedules/assignments/routes<br/>SyncPullProcessor -> SQLite]
    F --> G[Guard sets presence On]
    G --> H[Guard taps Mulai tugas on schedule card]
    H --> I[Create duty session<br/>DutySessionService validates ownership, window, presence, one active duty]
    I --> J[Guard taps Mulai patroli on route row]
    J --> K[Patrol session starts: run_number per duty+route<br/>route snapshot, one in-progress per duty]
    K --> L[QR scan + checkpoint events offline-first<br/>event ingestion validates order, GPS, dwell, checklist]
    L --> M{All expected runs complete?}
    M -- No --> N[Selesaikan Putaran -> next run if expected count remains]
    N --> L
    M -- Yes --> O[Route badge Selesai; supervisor force-complete only with reason]
    O --> P[Guard ends duty -> Check-out hidden while patrol active]
    P --> Q[Supervisor monitors patrol/evidence/reports]
```

### 3.2 Assignment execution states derived today

`[source]` `AssignmentProgressService` maps sessions to:

| Derived `execution_status` | Meaning | UI label |
| --- | --- | --- |
| `cancelled` | Assignment status is cancelled | Dibatalkan |
| `not_started` | No duty session yet | Belum mulai |
| `missed` | Duty window ended without a session | Terlewat |
| `on_duty` | Duty session active, no patrol in progress | Sedang bertugas |
| `patrolling` | Patrol session in progress | Sedang patroli |
| `completed` | Target patrol count met | Selesai |
| `incomplete` | Duty ended below target | Tidak lengkap |

Per-route progress exposes `target`, `completed_runs`, `in_progress`, and sessions. Assignment summary counts total, completed, in progress, not started, incomplete, cancelled.

### 3.3 Incident workflow (implemented)

`[source]` Mobile `incident.created` (with `photo_media_asset_ids`) is queued locally and synced after media upload. Server assigns a report number, links photos only to the reporter's stored media, and for urgent priority `broadcast_to_on_duty` snapshots active duty sessions into recipients (excluding reporter; SOS excludes reporter and requires fresh online presence). Guards see all incidents; only an unacknowledged recipient sees "Akui insiden" / can call acknowledgement. Backend acknowledgement writes recipient state without changing incident status. Supervisor triages priority/status, assigns follow-up, records actions, manages documents, and closes/rejects; only one supervisor center exists.

### 3.4 Existing workflow friction summary

- `[source]` Supervisor schedule/assignment creation is inline and validated, but overview, duty monitor, map, and reports do not present assignment execution as one coherent operational picture.
- `[source]` Guard task execution in `TasksTab` matches the intended simplified flow ("Mulai tugas" → "Mulai patroli" → "Berjalan"/"Selesai" → "Selesaikan Putaran"), but legacy `PatrolScreen`/`DutyHomeScreen` entry points remain in the codebase and shell fallback, creating a second path with different labels/interaction.
- `[source]` Incident acknowledgement semantics differ between backend (does not change status) and mobile local cache (sets `acknowledged`), and the urgent inbox does not know recipient state.

---

## 4. Assignment Workflow Audit

### 4.1 Backend controls that are implemented and should be preserved

`[source]` `apps/server/app/Http/Controllers/Api/V1/Admin/AssignmentController.php`, `apps/server/app/Services/Admin/AssignmentProgressService.php`, `apps/server/app/Services/Mobile/DutySessionService.php`, `apps/server/app/Services/Mobile/PatrolSessionService.php`:

| Rule | Implementation evidence | Audit assessment |
| --- | --- | --- |
| Execution status is derived, not manually persisted | `AssignmentProgressService::executionStatus()` maps sessions to `not_started/missed/on_duty/patrolling/completed/incomplete/cancelled`; no manual execution-status field | Correct; preserve |
| Multi-route assignments | `routes[]` validation, normalization of duplicate/inactive routes, `assignment_routes` rows with `expected_patrol_count` and `sort_order` | Correct; dashboard exposes rows |
| Guard overlap prevention | PostgreSQL exclusion constraint; controller maps `23P01` to validation error | Correct |
| Re-assignment after cancellation | Partial unique index plus cancelled rows excluded | Correct |
| Route/target lock after duty starts | Edit rejected with `ASSIGNMENT_ROUTES_LOCKED` once a duty session exists | Correct; explain clearly in UI |
| Cancel guard | Cancel blocked with active duty/patrol via `ASSIGNMENT_HAS_ACTIVE_WORK` | Correct |
| One active duty per guard | Service check plus partial unique index | Correct |
| One in-progress patrol per duty | Service check plus partial unique index | Correct |
| Per-`(duty_session_id, route_id)` run numbering | `PatrolSessionService` computes `run_number` from prior sessions for same duty+route | Correct |
| Schedule publish/delete guards | Publish requires at least one active assignment; delete blocked when assignments exist; schedule cancel cascades child cancellation unless active work | Correct |

### 4.2 End-to-end workflow observations

- `[source]` The shift template (`ShiftAdmin.vue`) can seed route templates into new assignments, reducing repetitive route entry. `ScheduleAdmin.vue` then lets the supervisor add/edit assignments inline with route rows and expected patrol counts.
- `[source]` The guard app receives schedule/assignment/route data through pull sync (`SyncPullProcessor`, `bootstrap_changes.dart`) and deletes cancelled/removed assignments locally. TasksTab presents schedule cards and route rows, starts duty, starts patrol, tracks round progress (`${completed}/${expected} putaran`), confirms "Selesaikan Putaran", and hides check-out while a patrol is active.
- `[source]` On duty end, a guard can have `incomplete` derived status if completed runs are below target. This is visible in assignment progress but not summarized on the supervisor overview.
- `[source]` Cancellation of a schedule with active duty/patrol is blocked rather than force-cancelled, protecting field evidence. The UI must translate the error into a clear explanation rather than a generic failure (current API provides `ASSIGNMENT_HAS_ACTIVE_WORK` / `PATROL_SESSION_IN_PROGRESS` codes `[source]`).

### 4.3 Assignment workflow findings

#### F-03: Overview lacks assignment execution summary

- **File / module:** `apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php`, `apps/dashboard/src/pages/OverviewPage.vue`
- **Current implementation:** `[source]` Overview payload contains presence online list, today's patrol metrics/sessions, urgent active/unacknowledged counts with recipient ack counts, review queue, and device alerts. It has no schedule or assignment summary even though `AssignmentProgressService::summary()` exists and reports consume it.
- **Problem:** `[source]` The supervisor's landing page cannot answer "how many assignments are not started, on duty, patrolling, complete, incomplete, or cancelled today?" without navigating to the schedule page and interpreting rows manually.
- **User impact:** `[source]` Higher time-to-detect for missed duties and incomplete routes; the overview's "patrol today" KPI is easily mistaken for full assignment execution health.
- **Recommendation:** Add an assignment-execution summary block to the overview payload and page using existing derived statuses, with drill-down into filtered schedule rows. Do not add a new status model.
- **Priority:** High

#### F-04: Duty monitor is presence-only

- **File / module:** `apps/dashboard/src/pages/admin/DutyMonitorPage.vue` (and `OverviewController` presence data)
- **Current implementation:** `[source]` The page lists online presence rows. It does not show whether an on-duty guard has a duty session, which assignment/route is active, or whether a patrol is in progress.
- **Problem:** `[source]` "Online" is presented as the operational duty state, but a guard can be online without starting duty and on duty without a live presence row after presence staleness. Supervisors cannot distinguish presence from actual duty execution on this screen.
- **User impact:** `[source]` Supervisors may believe a post is covered because a guard is online, or miss a guard who is on duty but not actively patrolling.
- **Recommendation:** Reframe the page as "Personel & Tugas" with two clearly separated columns/sections: presence status and duty/patrol execution context (assignment, active route, patrol run, last event). Link each row to patrol detail. Keep presence freshness explicit ("Online · 2 mnt lalu").
- **Priority:** High

#### F-07: Map page is static and not operational

- **File / module:** `apps/dashboard/src/pages/MapPage.vue`
- **Current implementation:** `[source]` Static site-map/building exploration only; no live guard, incident, route, or patrol overlay.
- **Problem:** `[source]` The quick link "Peta" sits among operational shortcuts, implying live situational awareness that the page does not provide.
- **User impact:** `[source]` Supervisors look for guards/incidents on the map and find none; trust in other live views decreases.
- **Recommendation:** Either label the page honestly as "Peta lokasi & gedung" (static reference) and remove operational expectation, or add an explicit overlay toggle fed by existing route/checkpoint/incident coordinates if data exists. Do not imply real-time tracking without a positioning/telemetry source.
- **Priority:** Medium

#### F-08: Reports lack explicit assignment execution breakdown

- **File / module:** `apps/dashboard/src/pages/admin/ReportsPage.vue`, `apps/server/app/Services/Admin/OperationsReportService.php`
- **Current implementation:** `[source]` Reports filter by date/group/building/route/guard, export CSV, and show patrol completion/checkpoint/incident breakdowns. Backend report metrics already compute schedules/assignments/patrol/checkpoint/incident metrics, but the page has no dedicated assignment-execution section.
- **Problem:** `[source]` Assignment completeness (target vs completed runs, missed, incomplete, cancelled) is the accountability metric supervisors need for shift review, yet it is not visible as a first-class report section.
- **User impact:** `[source]` Manual cross-referencing between schedule page and patrol report; CSV consumers get incomplete narrative context.
- **Recommendation:** Add an "Eksekusi penugasan" section with counts and per-guard/per-route table using existing assignment summary data; include target vs completed runs and derived status labels.
- **Priority:** Medium

#### F-12: Incident assignment completion is manually set and visually resembles schedule assignment execution

- **File / module:** `apps/dashboard/src/pages/IncidentDetailPage.vue` (`doMarkAssignment`), `apps/dashboard/src/api/incidents.ts`, migration `incident_assignments_status_check`
- **Current implementation:** `[source]` Incident detail lists incident assignments and provides buttons that set incident-assignment status to `completed` or `cancelled` manually. This is separate from derived schedule-assignment execution status.
- **Problem:** `[source]` The same words ("Selesai", "Dibatalkan") and manual buttons can blur the boundary between schedule assignment execution (derived, tamper-resistant) and incident follow-up assignment state (manual dispatch state). A supervisor can mark an incident assignment completed with no field evidence or timestamp rationale.
- **User impact:** `[source]` Reporting can overstate resolution; guards and supervisors may disagree about what "Selesai" refers to.
- **Recommendation:** Rename the incident assignment section and actions to "Tindak lanjut insiden" with states "Ditugaskan / Diterima / Dikerjakan / Selesai / Dibatalkan", require a short completion note, and visibly distinguish it from schedule execution. Do not connect it to schedule assignment statuses.
- **Priority:** Medium

---

## 5. Admin Dashboard Audit

### 5.1 Page inventory

`[source]` Routes from the dashboard router: `/` → `/overview`; `/admin/schedules` is the canonical schedule and assignment page; `/admin/assignments` redirects to `/admin/schedules`; `/admin/duty` and `/admin/patrol` (plus `/admin/patrol/:id`) are separate monitors. AppShell groups navigation into Operasional, Konfigurasi, and Laporan & audit, with sub-navigation for schedules.

| Page | Current capability | Strength | Main gap |
| --- | --- | --- | --- |
| `OverviewPage.vue` | KPIs: online guards, patrol today, urgent unacked, face review; panels: urgent incidents, patrol today, online guards, attention rows, quick links | Clear operational landing page; recipient ack counts and device alerts | No schedule/assignment summary (F-03); "online" conflates presence and duty (F-04) |
| `ScheduleAdmin.vue` | Calendar, inline create/edit assignment modal with multi-route rows, derived execution labels/badges, progress, cancel/lock handling, Indonesian labels ("Tambah jadwal", "Terbit", "Batalkan", "Hapus") | Assignment workflow is centralized and matches backend derivation | Execution details not cross-linked from overview/duty; no explicit lock explanation audit beyond error handling |
| `ShiftAdmin.vue` | Shift templates with route rows and validation | Removes repetitive route setup | No direct preview of derived execution outcomes |
| `RouteAdmin.vue` | Route mode/version, checkpoint ordering, photo requirement, dwell, selfie range; note versions apply only to new patrol sessions | Strong configuration guardrails | Version effects only discoverable from notes; need stronger "berlaku untuk sesi baru" cue at point of edit |
| `IncidentListPage.vue` | Status filters, search, urgent count, 15s polling | Simple list, clear status labels | No priority filter, no acknowledgement-status filter, no assignment-recipient state column |
| `IncidentDetailPage.vue` | Triage/priority/status, follow-up assignment, actions, PDF, broadcast recipients, incident assignments | Complete supervisor ownership surface | Triage friction (F-05); unconstrained status transitions (F-16); manual incident-assignment completion (F-12); duplicate assignment call (F-17) |
| `DutyMonitorPage.vue` | Online presence rows | Simple presence reference | Lacks duty/assignment/route/patrol context (F-04) |
| `PatrolMonitorPage.vue` / `PatrolDetailPage.vue` | Patrol list/detail: checkpoints, events, evidence, face review, force-complete with mandatory reason | Evidence trail and guarded override | Needs clearer link from duty/assignment context |
| `FaceVerificationReviewPage.vue` | Review queue; explicitly states review notes do not change patrol status | Honest scope statement | Review outcomes not summarized on overview beyond queue count |
| `ReportsPage.vue` | Date/group/building/route/guard filters, CSV export, patrol/checkpoint/incident breakdowns | Practical export | No assignment-execution section (F-08) |
| `MapPage.vue` | Static site/building explorer | Useful reference | Labeling implies live operations (F-07) |
| `lib/status.ts`, `lib/assignmentStatus.ts` | Shared Indonesian labels and badge classes; derived execution labels and route progress | Single source for display labels | Mobile duplicates status labels separately (cross-platform drift risk) |

### 5.2 Detailed dashboard findings

#### F-05: Triage always requires a priority-change reason and saves two steps non-atomically

- **File / module:** `apps/dashboard/src/pages/IncidentDetailPage.vue` (`saveTriage`, `changePriority`, `changeStatus`)
- **Current implementation:** `[source]` `saveTriage()` disables submit unless the reason field is filled, then calls `changePriority` followed by `changeStatus`, even when only the status is changing. The triage modal therefore treats status triage as a priority change.
- **Problem:** `[source]` Status-only verification/in-progress work pays unnecessary reason-entry friction; if the second call fails after the first succeeds, the incident is left in a partially applied state with a misleading error.
- **User impact:** `[source]` Slower triage during urgent incidents; risk of priority changed without status change on partial failure; supervisors may enter filler reasons, degrading audit quality.
- **Recommendation:** Split "Verifikasi/Status" from "Ubah prioritas". Only require a reason when priority changes (or when policy requires a reason for reject/close). Prefer a single backend triage endpoint that applies priority and status atomically when both change, with idempotent semantics and one audit entry; keep existing endpoints for compatibility.
- **Priority:** High

#### F-13: Dashboard E2E test is stale against current UI

- **File / module:** `apps/dashboard/tests/e2e/functional-redesign.mjs`
- **Current implementation:** `[source]` The spec expects a separate "Atur penugasan" link and "Penugasan" heading, "Publish"/"Published" labels, a `row` helper against old schedule/assignment rows, and an "Incident operations" heading. Current UI uses inline `ScheduleAdmin` under "Jadwal" with "Terbit" and Indonesian labels.
- **Problem:** `[source]` The only end-to-end regression suite for the redesign cannot pass against the current implementation, masking real regressions and encouraging test bypass.
- **User impact:** `[source]` Indirect: regressions in schedule/assignment flow can ship unnoticed; future changes risk breaking untested UI.
- **Recommendation:** Update the E2E spec to current IA and Indonesian labels, and add assertions for derived execution labels, multi-route rows, lock error copy, and triage flow. Do not change app wording to satisfy stale tests.
- **Priority:** Medium

#### F-16: Incident status dropdown exposes unconstrained transitions

- **File / module:** `apps/dashboard/src/pages/IncidentDetailPage.vue`
- **Current implementation:** `[source]` The status dropdown lists all six statuses (`submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected`) and allows selecting any of them; backend stores supervisor-owned status changes.
- **Problem:** `[source]` The UI does not express a transition model, so jumps such as `closed → submitted` or `rejected → verified` appear equally valid. Backend constraint enforces allowed values, not allowed transitions.
- **User impact:** `[source]` Accidental reopening or invalid lifecycle jumps; audit trail becomes harder to interpret; mobile displays states that may not follow the guard's mental model.
- **Recommendation:** `[assumption]` Confirm intended allowed transitions with the product owner. Then present only valid next states, require reason for reject/close/reopen, and enforce the transition table server-side (see Section 14).
- **Priority:** Medium

#### F-17: Duplicate submitting assignment in incident detail

- **File / module:** `apps/dashboard/src/pages/IncidentDetailPage.vue` (`doMarkAssignment`)
- **Current implementation:** `[source]` `submitting.value = true` is assigned twice in `doMarkAssignment`.
- **Problem:** `[source]` Redundant write indicates rushed edit; low runtime risk but contributes to noise and possible incomplete state reset patterns.
- **User impact:** `[source]` Negligible direct impact; maintainability/audit hygiene.
- **Recommendation:** Remove duplicate assignment and ensure busy state resets in `finally` (consistent with mobile section fix pattern).
- **Priority:** Low

### 5.3 Dashboard UX strengths to preserve

- `[source]` `ScheduleAdmin.vue` already treats assignment execution as derived and does not offer a manual "mark complete" control for schedule assignments, aligning with the business rule.
- `[source]` Force-complete on patrol detail requires a mandatory reason and writes audit/sync change records.
- `[source]` `FaceVerificationReviewPage.vue` explicitly states that review notes do not change patrol status, avoiding a common supervisor misunderstanding.
- `[source]` `lib/assignmentStatus.ts` centralizes derived execution labels/badges and route progress labels, reducing drift within the dashboard.
- `[source]` Incident detail includes broadcast-recipient visibility and recipient acknowledgement counts in overview data for urgent incidents.

---

## 6. Flutter Mobile Audit

### 6.1 Implemented screen and navigation map

`[source]` Primary shell `MainShell` (`apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`) has two top tabs, **Peta** and **Tugas**, plus a drawer for incidents, urgent inbox, profile/site, schedule tasks, recap, and targets. The shell owns presence On/Off control, sync banner/indicator, duty/patrol orchestration, check-in, route start, round completion, and check-out.

| Surface | Key files | Current behavior |
| --- | --- | --- |
| Shell / presence / sync | `main_shell.dart`, `sync_banner`, sync blocs | Presence header On/Off; drawer On Duty toggle warns when turning off during active duty ("Masih ada tugas aktif. Patroli tidak bisa dimulai sampai On Duty lagi."); loads schedules, duty, patrol, map, presence |
| Tasks tab | `tasks_tab.dart` | Schedule cards with "Mulai tugas"; route rows with "Mulai patroli"; active route shows "Berjalan" badge (not "Lanjutkan"); target reached shows "Selesai" and no "Ulangi"; round progress `${completed}/${expected} putaran`; "Selesaikan Putaran" confirmation; Check-out only in active-duty summary when no active patrol; On Duty slider when off duty |
| Schedule list / duty home | `schedule_list_screen.dart`, `duty_home_screen.dart` | Secondary/legacy duty surfaces; `DutyHomeScreen` still opens legacy `PatrolScreen` from route rows |
| Patrol execution | `TasksTab` → `QrScannerScreen`, `PatrolBloc`, `patrol_repository_impl.dart`, `CheckpointCameraScreen` | Auto-detect QR, signed payload validation, checklist bottom sheet, photo or explicit unavailability reason, random selfie challenge with skip reason, geofence warning/best-effort GPS, dwell timing, event + checklist record, local selfie plan; camera lens/flash, compression (second pass if >3 MB), geotag/stamp, SHA-256/file size, multi-photo preview |
| Incident feed | `incident_feed_screen.dart`, `incident_status_pill.dart` | Remote history plus cache; filter chips incl. "Diproses"; status pill labels `verified` and `acknowledged` as "Diterima" |
| Incident report | `incident_report_screen.dart`, `IncidentPhotoSection` | Local-first create with photos/report queued in outbox; snackbar "Laporan tersimpan lokal, akan tersinkron saat online"; photo preview as tappable list thumbnail and full preview; GPS captured only when photos are present |
| Incident detail | `incident_detail_sheet.dart` | Read-only for guards except "Akui insiden" shown only when `detail.canAcknowledge` |
| Urgent inbox | `urgent_inbox_screen.dart` | Lists open urgent incidents; always shows "Konfirmasi" button; supports SOS action |
| Sync / outbox | `sync_repository_impl.dart`, `sync_retry_policy.dart`, `sync_pull_processor.dart`, `bootstrap_changes.dart` | Batches checkpoint/checklist up to 100; retries network/408/429/5xx; other 4xx terminal; uploads media before `patrol.complete`/`incident.created`; pull handles schedules/assignments routes and deletes cancelled/removed; schema v7 includes assignment routes |

### 6.2 Implemented UX decisions confirmed

- `[source]` The latest task-flow simplifications are present: "Mulai tugas", "Mulai patroli", "Berjalan" badge, "Selesai" without "Ulangi", check-out hidden during patrol, and photo preview before/after capture.
- `[source]` Local-first writes queue `incident.created` with `photo_media_asset_ids`, link pending outbox uploads, and upload media before dependent events.
- `[source]` Patrol payloads carry `assignment_id`, `route_id`, `run_number`, `local_sequence`, `recorded_at_device`, `device_timezone`, and `schema_version`; legacy event-name aliases (`duty.started`/`duty.start`, `patrol.complete`/`patrol.completed`, etc.) are accepted.
- `[source]` `patrol_repository_impl.dart` queues patrol start, events, checklist, media, and completion in the outbox, plans selfie challenges locally, and maps dependency/retry states.

### 6.3 Mobile findings

#### F-02: Urgent inbox offers acknowledgement to non-recipients, and rejection has no recovery UX

- **File / module:** `apps/mobile/lib/features/incident/presentation/screens/urgent_inbox_screen.dart`, `apps/server/app/Services/Mobile/IncidentService.php`, `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`, `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`
- **Current implementation:** `[source]` `UrgentInboxScreen` always shows "Konfirmasi" for open urgent incidents regardless of recipient/ack state. Backend acknowledgement requires the user to be in `incident_recipients` and otherwise throws `NOT_A_RECIPIENT` (403). Mobile sync treats 4xx (except 408/429) as terminal, so the outbox item becomes rejected.
- **Problem:** `[source]` A guard who can see an urgent incident (all guards can view incidents) is invited to acknowledge even when they are not an on-duty recipient; tapping produces a server rejection that cannot succeed and is marked terminal. There is no recipient/acknowledged state displayed in this screen.
- **User impact:** `[source]` Confusing failure for guards; false sense that an action is pending or failed; risk that recipients rely on guards who were never notified; unactionable rejected outbox entries accumulate.
- **Recommendation:** `[source]` Use the server-provided recipient/ack fields (already present in detail as `canAcknowledge`) to drive the inbox: show "Konfirmasi" only for unacknowledged recipients, "Dikonfirmasi" after acknowledgement, and a neutral "Bukan penerima" / info state otherwise. Show a clear message if a rejection ever occurs and provide a dismiss/refresh action for rejected items. Never silently send acknowledgements for non-recipients.
- **Priority:** High

#### F-09: Legacy patrol and duty entry points remain alongside the primary task flow

- **File / module:** `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart` (`_openLegacy`, drawer/page dispatch), `apps/mobile/lib/features/duty/presentation/screens/duty_home_screen.dart` (`PatrolScreen` push), `apps/mobile/lib/features/duty/presentation/screens/schedule_list_screen.dart`, `apps/mobile/lib/features/patrol/presentation/screens/patrol_screen.dart`
- **Current implementation:** `[source]` `MainShell` maps fallback drawer entries (`_openLegacy`) to `IncidentFeedScreen`, `UrgentInboxScreen`, `ProfileScreen`, and `DutyHomeScreen`; `DutyHomeScreen` route rows open standalone `PatrolScreen` with `routeId`. The primary task flow opens `QrScannerScreen`/patrol flow from `TasksTab`.
- **Problem:** `[source]` The same domains are reachable through two different UI flows and labels. Legacy screens may not reflect the newest assignment/route state or patrol orchestration rules, and future fixes must be applied twice.
- **User impact:** `[source]` Guards can enter a screen that behaves differently from the flow they were trained on; support burden and regression risk increase.
- **Recommendation:** Make `TasksTab` + canonical incident/urgent screens the single path. Route legacy drawer links to the canonical destinations (`Jadwal & Tugas`, `Insiden`, `Urgent`, `Profil`), and remove or gate legacy `PatrolScreen`/`DutyHomeScreen` entry points behind no user-visible navigation before deleting in a later cleanup. Do not change patrol business logic.
- **Priority:** Medium

#### F-10: Text-only incident reports do not capture location

- **File / module:** `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart`
- **Current implementation:** `[source]` `_captureLocation()` runs only when `_photos.isNotEmpty`; text-only reports submit with `location = null`.
- **Problem:** `[source]` Location is attached as a side effect of photo presence rather than a property of the report. The backend accepts incidents with optional zone/room/checkpoint/location fields, and text-only reports lose the strongest disambiguation data.
- **User impact:** `[source]` Supervisors receiving text-only reports cannot locate the incident reliably; guards may attach unnecessary photos just to obtain GPS.
- **Recommendation:** Capture best-effort GPS at submit for all reports regardless of photos, with graceful permission/denial handling and an explicit "Lokasi tidak tersedia" state. Keep photos attached to the main report as the only photo attachment path.
- **Priority:** Medium

#### F-11: Incident feed subtitle misdescribes data source

- **File / module:** `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart`, `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`
- **Current implementation:** `[source]` Feed subtitle says "Riwayat laporan di perangkat ini", but `getIncidentHistory` calls remote `getMyIncidents` and upserts the cache; when `userId == null` fallback uses `getOpenIncidents()`. Backend returns all guard-visible incidents per policy.
- **Problem:** `[source]` Copy promises a device-local history while the list is server-driven and includes incidents beyond the guard's own reports.
- **User impact:** `[source]` Guards may distrust the list ("why is this report here if it is only device history?") or assume offline data is complete when it depends on last sync.
- **Recommendation:** Change subtitle to reflect the actual scope, e.g. "Laporan insiden yang dapat Anda lihat" with a separate small offline indicator when showing cached data. Keep offline cache behavior.
- **Priority:** Medium

#### F-14: Queued offline duty start depends on server-time presence and duty window

- **File / module:** `apps/server/app/Services/Mobile/DutySessionService.php`, `apps/mobile/lib/features/duty/data/repositories/duty_repository_impl.dart`, `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`
- **Current implementation:** `[source]` Duty start is queued through the outbox when offline. Server-side start requires assignment ownership, active guard, published schedule, duty window including early/late grace, fresh online `GuardPresence`, and no existing active duty; replay returns the existing duty idempotently. Presence is refreshed online; offline presence changes cannot reach the server until sync.
- **Problem:** `[source]` An offline check-in recorded during the valid window and while "On Duty" locally can be rejected when synced later because server presence is stale, the duty window has elapsed, or a later local duty/patrol sequence conflicts. The client cannot know server validation until sync.
- **User impact:** `[source]` Guard performs work offline that the server later refuses; patrol/incident events could become orphaned or rejected; guard may not understand why a completed shift is not credited.
- **Recommendation:** `[assumption]` Validate whether offline duty start is a required field scenario. If yes, define an explicit offline duty-start envelope: capture `recorded_at_device` and local presence evidence, let server accept events within a documented grace window tied to offline sync age, or clearly tell guards that duty start requires connectivity. At minimum, surface server rejection reason on the task card and keep local evidence exportable. Do not weaken idempotency or one-active-duty rule.
- **Priority:** Medium (High if offline check-in is an operational requirement `[question]`)

#### F-15: Stale incident model comments and duplicated status vocabulary

- **File / module:** `apps/mobile/lib/features/incident/data/models/incident.dart`, `apps/mobile/lib/features/incident/presentation/widgets/incident_status_pill.dart`, `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart`
- **Current implementation:** `[source]` `Incident` model comment lists stale statuses `submitted, acknowledged, in_progress, resolved, closed`. Status pill maps `verified` → "Diterima" and `acknowledged` → "Diterima"; other labels match Indonesian backend labels. Feed filter "Diproses" matches only `acknowledged` or `in_progress` (see F-01).
- **Problem:** `[source]` Multiple status vocabularies (`acknowledged` vs `verified`, `in_progress` in both status and recipient acknowledgement) exist in one client area, inviting future filter/display bugs.
- **User impact:** `[source]` Indirect: inconsistent counts/labels and misleading filters.
- **Recommendation:** Centralize status constants/enum and labels in one mobile module aligned with the backend canonical lifecycle; keep recipient acknowledgement state separate from incident status. Remove stale comments.
- **Priority:** Low

#### F-18: No guard-facing resolution flow for terminal rejected outbox items

- **File / module:** `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`, sync outbox UI/state, `apps/mobile/lib/features/sync/data/repositories/sync_retry_policy.dart`
- **Current implementation:** `[source]` Retry policy retries network/408/429/5xx; other 4xx are marked rejected final. Sync repository distinguishes pull failure and uploads media before completion. There is no documented guard-facing screen explaining rejected items or enabling correction/retry.
- **Problem:** `[source]` Terminal rejections (e.g., `NOT_A_RECIPIENT`, validation failures, locked/expired window) can leave records silently unsynced while the app appears "synced" after pushing remaining items.
- **User impact:** `[source]` Guard believes evidence was submitted when server rejected it; supervisor sees missing patrol/incident data without explanation.
- **Recommendation:** Add a visible "Perlu tindak lanjut" sync status when rejected items exist, with per-item reason, timestamp, entity reference, and safe actions (refresh state, re-open form, dismiss with confirmation). Alert supervisors in overview when guards have rejected sync items if that signal is available. `[assumption]` Presence of a rejected-items indicator in current build needs runtime confirmation.
- **Priority:** Medium

---

## 7. Cross-Platform Consistency Audit

### 7.1 Status vocabulary map (current)

`[source]` Comparison across backend enums/migrations, dashboard `lib/status.ts` / `lib/assignmentStatus.ts`, and mobile widgets/models:

| Concept | Backend canonical | Dashboard | Mobile | Consistency |
| --- | --- | --- | --- | --- |
| Incident lifecycle | `submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected` | Indonesian labels: Terkirim, Diterima, Dalam proses, Selesai, Ditutup, Ditolak | Pill maps `verified` → "Diterima", `submitted` → "Terkirim", `in_progress` → "Diproses", etc.; model comment stale; "Diproses" filter excludes `verified`; local ack writes `acknowledged` | **Broken** (F-01, F-06, F-15) |
| Incident acknowledgement | Recipient row `notification_status` and acknowledgement fields; incident status unchanged | Shows recipient/ack counts for urgent incidents | Local `acknowledgeIncident` sets local incident status `acknowledged`; detail uses `canAcknowledge` | **Broken** (F-06) |
| Schedule status | `draft`, `published`, `cancelled`, `completed` | "Draft", "Terbit", "Dibatalkan", "Selesai" | Mobile displays published schedules; pull deletes cancelled/removed | Mostly consistent; `ScheduleStatus` mobile exists |
| Assignment row status | `assigned`, `accepted`, `cancelled`, `completed` | Uses raw status as separate from derived execution | Schedules DAO comments note server `assigned/accepted` vs legacy local `active`; ScheduleList maps `completed` → "Selesai" | **Potential ambiguity** (legacy `active` mapping); derived execution not shown in mobile schedule card beyond duty/patrol flow |
| Assignment execution | Derived: `cancelled/not_started/missed/on_duty/patrolling/completed/incomplete` | `assignmentStatus.ts` labels/badges | TasksTab derives UI from duty/patrol state ("Belum mulai", route "Berjalan"/"Selesai") and round counts; does not display missed/incomplete labels | Mostly aligned for active flow; incomplete/missed not surfaced on mobile |
| Duty session | `in_progress` (service also writes completion fields); active one per guard | Shown indirectly via patrol/overview | `DutyBloc` handles active/completed; queue statuses; check-out hidden while patrol active | Consistent enough; duty-status enum naming varies in local DB |
| Patrol session | `in_progress`, `completed`, force-completed by supervisor with reason | Patrol monitor/detail | Local status `active` mapped to server id; pull compares `patrol_id_map` | Consistent via explicit mapping; ensure UI labels distinguish force-complete |
| Presence | Online presence rows with freshness | Overview online list; Duty monitor rows | Header On/Off; sync banner; warning when turning off during active duty | Consistent |
| Incident priority/urgent | Priority relation with `broadcast_to_on_duty` | Urgent count, priority UI | Urgent inbox, SOS | Recipient gating gaps (F-02) |

### 7.2 Findings

#### F-01: Incident status taxonomy diverges between backend/dashboard and mobile

- **File / module:** `apps/server/app/Services/Mobile/IncidentService.php`, migration `incidents_status_check`, `apps/dashboard/src/lib/status.ts`, `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart` (`applyIncidentFilter`), `apps/mobile/lib/features/incident/presentation/widgets/incident_status_pill.dart`, `apps/mobile/lib/features/incident/data/models/incident.dart`
- **Current implementation:** `[source]` Backend canonical statuses are `submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected`; status changes are supervisor-owned and constrained by DB check. Dashboard filters by status with canonical Indonesian labels. Mobile "Diproses" filter matches only `acknowledged` or `in_progress`, excluding `verified`. The mobile `Incident` model comment lists `submitted, acknowledged, in_progress, resolved, closed`; status pill maps both `verified` and legacy `acknowledged` to "Diterima".
- **Problem:** `[source]` A supervisor-verified incident disappears from the mobile "Diproses" tab and appears where guards do not expect it; counts and status chips disagree between platforms; legacy `acknowledged` is treated as a status even though it is an acknowledgement state.
- **User impact:** `[source]` Guards miss verified incidents that still need field follow-up; supervisors and guards see different queues for the same incident; escalation delays during urgent response.
- **Recommendation:** Adopt the backend six-status lifecycle as the only incident status vocabulary across platforms. Make "Diproses" include `verified` and `in_progress` (or rename tabs to match exact statuses: Semua, Terkirim, Diterima, Dalam proses, Selesai, Ditutup, Ditolak). Remove status mutation from mobile acknowledgement; store acknowledgement separately. Add a shared fixture/contract test asserting status labels and filter membership across dashboard and mobile.
- **Priority:** Critical

#### F-06: Mobile acknowledgement mutates local incident status to `acknowledged`, contradicting backend semantics

- **File / module:** `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`, mobile incident local schema/DAO, `apps/server/app/Services/Mobile/IncidentService.php`
- **Current implementation:** `[source]` Backend acknowledgement records recipient acknowledgement and deliberately leaves incident status unchanged (`test_acknowledgement_does_not_change_incident_status`). Mobile `acknowledgeIncident` optimistically updates local status to `acknowledged` and enqueues `incident.acknowledged`; pill displays `acknowledged` as "Diterima".
- **Problem:** `[source]` Client introduces a status value the server does not own. After sync/pull, the server status (`submitted` or `verified`) can overwrite or conflict with local `acknowledged`, causing flicker/queue mismatch and hiding the true lifecycle stage.
- **User impact:** `[source]` Guard sees "Diterima" meaning acknowledgement, supervisor sees incident still "Terkirim"; incident appears to move backward after sync; filter behavior depends on pending outbox state.
- **Recommendation:** Split local fields into `incident_status` (canonical six values) and `acknowledgement_state` (`not_recipient/pending/acknowledged/rejected`). On acknowledgement success, update only acknowledgement fields; on pull, never overwrite acknowledgement state with incident status or vice versa. Migrate existing local rows with `acknowledged` status to `submitted` + ack flag during local schema version bump, with server pull as reconciliation source.
- **Priority:** Critical

### 7.3 Recommended supervisor-to-guard interaction model

`[source]` Interaction contract derived from existing backend rules and screens; diagram shows the recommended sequence that preserves current ownership and offline outbox:

```mermaid
sequenceDiagram
    autonumber
    participant S as Supervisor (Dashboard)
    participant API as Laravel API
    participant G1 as On-duty Guard (Recipient)
    participant G2 as Guard (Off duty or not in broadcast snapshot)
    participant O as Other Guard (Offline/Not on duty)

    S->>API: Review incident (status/priority)
    alt Priority changes
        S->>API: Triage atomically with reason (priority + optional status)
    else Status only
        S->>API: Advance status (valid transition, reason if required)
    end
    API-->>S: Updated incident + audit entry

    Note over API,G1: Urgent broadcast snapshots active duty sessions<br/>(SOS uses fresh online presence, excluding reporter)
    API-->>G1: Push/pull incident (recipient row)
    API-->>G2: Push/pull incident (visible, not recipient)
    API-->>O: Pull on next sync (visible, not recipient)

    G1->>G1: Show "Konfirmasi" only if canAcknowledge
    G1->>API: Acknowledge (outbox if offline)
    API-->>G1: Ack stored; incident status unchanged
    G1->>G1: Show "Dikonfirmasi" (ack state separate from status)

    G2->>G2: View incident; show "Bukan penerima" (no ack action)
    O->>O: View incident (all guards can view); no ack action

    Note over S,API: Supervisor owns documents, follow-up, resolution, closure
    S->>API: Resolve / close with reason and documents
    API-->>G1: Status update via sync pull
    API-->>G2: Status update via sync pull

    opt Offline rejection (e.g. stale state or invalid transition)
        API-->>G1: 4xx rejected outcome
        G1->>G1: "Perlu tindak lanjut" with reason + safe retry/dismiss
    end
```

---

## 8. Identified Problems and Risks

### 8.1 Risk register

`[source]` Findings are derived from the file inspections documented in Sections 4 s.d. 7; priorities combine user impact, business-rule impact, and likelihood.

| ID | Priority | Area | Finding summary | Primary risk | Source section |
| --- | --- | --- | --- | --- | --- |
| F-01 | Critical | Cross-platform incident status | Mobile filter/local vocabulary diverges from backend six-status lifecycle; "Diproses" excludes `verified` | Verified incidents missed; cross-platform queues inconsistent | 7.2 |
| F-06 | Critical | Cross-platform acknowledgement | Mobile sets local status `acknowledged`; backend ack leaves status unchanged | Status flicker/reversal; guard vs supervisor disagreement | 7.2 |
| F-02 | High | Mobile urgent inbox | "Konfirmasi" shown to non-recipients; 403 `NOT_A_RECIPIENT` becomes terminal rejection | False failure, mistaken coverage, stuck outbox | 6.3 |
| F-03 | High | Dashboard overview | No schedule/assignment execution summary on `/overview` | Missed/incomplete duties detected late | 4.3 |
| F-04 | High | Dashboard duty monitor | Presence rows only; no duty session/route/patrol context | Online mistaken for on-duty; supervisor blind to execution | 4.3 |
| F-05 | High | Dashboard triage | Priority reason required for status-only; priority + status saved in two calls | Slower triage; partial state on failure; filler audit reasons | 5.2 |
| F-07 | Medium | Dashboard map | Static map presented among live operational shortcuts | Supervisors expect live overlay, lose trust | 4.3 |
| F-08 | Medium | Dashboard reports | No explicit assignment-execution breakdown despite backend metrics | Manual reconciliation for shift accountability | 4.3 |
| F-09 | Medium | Mobile navigation | Legacy `DutyHomeScreen`/`PatrolScreen` paths remain reachable | Conflicting UX paths and duplicate maintenance | 6.3 |
| F-10 | Medium | Mobile incident report | GPS captured only when photos exist | Text-only reports lack location | 6.3 |
| F-11 | Medium | Mobile incident feed copy | Subtitle claims device-local history while data is remote/cached, all visible incidents | Guard mistrust or false offline completeness assumption | 6.3 |
| F-12 | Medium | Incident assignment semantics | Manual completion/cancel of incident assignment uses same language as derived schedule execution | Ambiguous "Selesai"; overstated resolution | 4.3 |
| F-13 | Medium | Test coverage | Dashboard E2E spec asserts old UI/labels | Regressions escape; stale test pressure | 5.2 |
| F-14 | Medium* | Offline duty start | Server rejects delayed synced check-in for stale presence/window/conflict | Offline work rejected; orphaned events | 6.3 |
| F-15 | Low | Mobile model hygiene | Stale status comment and duplicated status vocabulary | Future filter/display bugs | 6.3 |
| F-16 | Medium | Incident lifecycle transitions | Dropdown allows any status jump; no transition table | Accidental reopen/invalid transitions; noisy audit | 5.2 |
| F-17 | Low | Dashboard code hygiene | Duplicate `submitting.value = true` in incident assignment action | Minor maintainability risk | 5.2 |
| F-18 | Medium | Offline rejection UX | No guard-facing resolution screen for terminal rejected outbox items | Evidence silently unsynced; incomplete supervisor record | 6.3 |

\* `[assumption]` F-14 becomes High if field operations require check-in without connectivity; confirm with owner `[question]`.

### 8.2 Cross-cutting risk themes

1. **One concept, two vocabularies** `[source]`: incident status vs acknowledgement state is the root cause of F-01, F-02, F-06, F-15. Fixing the data model removes multiple symptoms at once.
2. **Visibility gaps around derived execution** `[source]`: the backend's derived execution model is well designed, but overview, duty monitor, and reports do not surface it coherently (F-03, F-04, F-08). This is an information-architecture problem, not a domain-model rewrite.
3. **Offline optimistic UI without server-contract states** `[source]`: outbox idempotency and retry policy are solid, but terminal rejection and queued duty-start validation lack explicit UX states (F-02, F-14, F-18).
4. **Multi-step writes where one intent exists** `[source]`: triage saves priority and status separately and demands a priority reason for status-only changes (F-05); mobile acknowledgement conflates ack and status (F-06).
5. **Implementation drift in tests and secondary surfaces** `[source]`: stale E2E spec and legacy mobile paths (F-09, F-13) increase regression risk as the redesigned flow evolves.

### 8.3 Business-rule compliance check

`[source]` Current implementation against fixed rules:

| Rule | Status | Evidence / gap |
| --- | --- | --- |
| Individual patrol | Pass | Patrol session owned by guard; one in-progress per duty |
| Single supervisor center | Pass | `/admin/*` supervisor-only; supervisor owns status/docs/closure |
| Urgent reports broadcast to all on-duty guards | Pass backend | Snapshot active duty sessions; reporter excluded; mobile UX must respect recipient state (F-02) |
| Supervisor owns incident documents/closure | Pass | Admin endpoints; detail modals; transition clarity needed (F-16) |
| Photos belong to main report | Pass | Incident media restricted to reporter's stored media; patrol evidence separately attached to session; `IncidentPhotoSection` previews list + full |
| Route/targets lock once duty starts | Pass backend | `ASSIGNMENT_ROUTES_LOCKED`; UI must explain error clearly |
| Cancel blocked with active duty/patrol | Pass backend | `ASSIGNMENT_HAS_ACTIVE_WORK`; `PATROL_SESSION_IN_PROGRESS` on duty end |
| One active patrol at a time | Pass | Partial unique index + service check |
| Per-`(duty_session_id, route_id)` run numbering | Pass | `PatrolSessionService` |
| Guards see all incidents; only recipients acknowledge | Pass backend; mobile gap | Detail honors `canAcknowledge`; urgent inbox does not (F-02, F-06) |

---

## 9. Alternative Workflow Comparison

### 9.1 Options considered

#### Option A: Keep current structure, fix labels only

- Description: `[assumption]` Retain separate overview, schedule, duty monitor, map, and reports. Correct mobile filter/labels and triage wording without changing information architecture.
- Pros: `[source]` Lowest implementation effort; minimal regression surface; preserves backend derivation and existing endpoints.
- Cons: `[source]` Overview and duty monitor still cannot answer "who is not executing?"; supervisor must jump across pages; mobile ack model still lacks a separate acknowledgement field if only labels change.
- Complexity: Low.
- Operational risk: Medium. Status and visibility gaps persist; guard/supervisor disagreement remains under time pressure.

#### Option B: Incremental unified operations flow (selected)

- Description: `[source]` Keep the existing domain model and pages, but align incident status/acknowledgement contracts across platforms, add derived assignment summary to overview and reports, add duty context to the monitor, simplify triage atomicity, and add explicit offline rejection UX. Reuse `AssignmentProgressService`, `IncidentService`, and existing sync/outbox.
- Pros: `[source]` Fixes critical cross-platform mismatches with targeted contract changes; makes derived execution visible without manual statuses; preserves business-rule enforcements, offline-first order, and existing routes; can be delivered in small verifiable slices.
- Cons: `[source]` Touches backend payloads and both clients; needs careful local DB migration for acknowledgement split; moderate test updates.
- Complexity: Medium.
- Operational risk: Low to Medium. Behavior changes are additive except local ack migration; rollback straightforward per slice.

#### Option C: Manual assignment status board

- Description: `[assumption]` Let supervisors manually mark assignment/route state (not started/on duty/patrolling/complete/incomplete) on a unified board.
- Pros: `[assumption]` Familiar board mental model; appears simple in UI.
- Cons: `[source]` Directly violates the fixed rule that execution status is derived from real sessions and not manually set by a supervisor; duplicates patrol/duty evidence; creates disputes when board differs from server-derived status; undermines auditability.
- Complexity: Medium UI, High governance.
- Operational risk: High (rejected).

#### Option D: Real-time command-center rebuild

- Description: `[assumption]` Replace dashboard IA with a single live map/telemetry command center including live guard positions, incident overlays, and route traces.
- Pros: `[assumption]` Strong situational awareness if live telemetry and staffing exist.
- Cons: `[source]` No live positioning/route overlay pipeline exists today (map is static; mobile captures best-effort checkpoint GPS). Requires new backend telemetry, privacy/consent work, infrastructure, and operational staffing; violates audit constraint against invented features and architecture replacement before validation.
- Complexity: High.
- Operational risk: High (out of scope for this remediation).

### 9.2 Comparison matrix

| Criterion | A: Label fixes | B: Incremental unified flow (selected) | C: Manual status board | D: Command-center rebuild |
| --- | --- | --- | --- | --- |
| Fixes F-01/F-06 critical drift | Partly (C requires model split too) | Yes | No | Not directly |
| Respects derived execution rule | Yes | Yes | **No** | Yes |
| Supervisor visibility of assignment execution | Low | High | High but unreliable | High |
| Mobile offline/sync compatibility | Keeps gaps | Explicit rejection + ack split | Requires new sync overrides | Requires new telemetry |
| Implementation complexity | Low | Medium | Medium to High | High |
| Operational risk | Medium | Low to Medium | High | High |
| Time to first safe release | Fast | Slice 1 (contract alignment) fast | Risky | Long |
| Reversibility | High | High per slice | Low (data divergence) | Low |

### 9.3 Selection and justification

`[source]` **Select Option B.** It addresses the Critical cross-platform incident drift and the High dashboard visibility/triage issues using data and services that already exist (`AssignmentProgressService::summary()`, recipient/ack fields, derived execution statuses, outbox/sync outcomes). It preserves all fixed business rules, including derived (non-manual) execution status and single-supervisor ownership. Option C is rejected because it contradicts the audit baseline. Option D is rejected as premature: the repo has no live-positioning pipeline and such a rebuild would violate the audit constraints against invented features and architecture replacement before this audit is accepted.

**Sequencing principle:** Ship Option B in vertical slices that end in verifiable behavior: (1) incident lifecycle/acknowledgement contract, (2) triage atomicity and transition clarity, (3) derived assignment visibility on overview/duty/reports, (4) mobile offline rejection/duty-start UX and legacy path cleanup. Each slice can be independently tested and rolled back.

---

## 10. Recommended Assignment Workflow

### 10.1 Recommended end-to-end flow

```mermaid
flowchart TD
    A[Supervisor: buka Jadwal] --> B[Pilih tanggal dan shift]
    B --> C[Tambah jadwal draft]
    C --> D[Tambah penugasan: petugas, rute, target putaran]
    D --> E{Validasi: overlap, rute aktif,<br/>petugas aktif, target 1-50}
    E -- Gagal --> D
    E -- Lolos --> F[Terbitkan jadwal<br/>minimal 1 penugasan aktif]
    F --> G[Sync pull ke perangkat petugas]
    G --> H[Petugas: buka tab Tugas]
    H --> I[Kartu jadwal menampilkan status turunan<br/>Belum mulai / Sedang bertugas / Selesai / Terlewat / Tidak lengkap]
    I --> J[Petugas On Duty lalu Mulai tugas]
    J --> K{Validasi server: kepemilikan, jendela waktu,<br/>presence, satu duty aktif}
    K -- Ditolak --> L[Tampilkan alasan dan langkah perbaikan]
    K -- Diterima --> M[Sesi bertugas aktif<br/>rute dan target terkunci]
    M --> N[Petugas pilih rute lalu Mulai patroli]
    N --> O[Sesi patroli berjalan: run_number per duty+rute<br/>satu sesi berjalan per duty]
    O --> P[Scan QR dan periksa titik secara offline-first]
    P --> Q{Putaran mencapai target?}
    Q -- Belum --> R[Selesaikan Putaran lalu mulai putaran berikutnya]
    R --> P
    Q -- Ya --> S[Badge rute Selesai<br/>status penugasan Selesai]
    S --> T[Petugas Check-out<br/>hanya jika tidak ada patroli berjalan]
    T --> U[Status turunan: Selesai atau Tidak lengkap]
    U --> V[Dashboard: ringkasan eksekusi di Beranda,<br/>konteks tugas di Personel & Tugas, rincian di Laporan]
    O --> W[Supervisor hanya dapat force-complete patroli<br/>dengan alasan wajib; semua tercatat audit]
```

### 10.2 Current vs recommended assignment workflow

| Stage | Current implementation | Recommended adjustment | Finding addressed |
| --- | --- | --- | --- |
| Template setup | `ShiftAdmin.vue` validates route rows; used as assignment template | Keep; add helper text that template does not auto-publish schedules | None |
| Schedule creation | `ScheduleAdmin.vue` creates draft, inline assignments with multi-route rows | Keep; surface derived execution status filter (Belum mulai, Sedang bertugas, Sedang patroli, Selesai, Terlewat, Tidak lengkap, Dibatalkan) and show lock indicator once duty exists | F-03 |
| Publish | Blocked unless at least one active assignment | Keep; show explicit reason when publish disabled | None |
| Guard schedule card | "Mulai tugas", route "Mulai patroli", "Berjalan"/"Selesai", round progress | Keep; add derived assignment status text from server (`Belum mulai`, `Sedang bertugas`, `Selesai`, `Terlewat`, `Tidak lengkap`) and reason when duty start is unavailable/offline | F-14, F-09 |
| Duty start validation | Ownership, active guard, published schedule, window + grace, fresh online presence, one active duty | Keep server rules; make rejection reason visible on task card; define offline acceptance policy if offline duty start is required | F-14, F-18 |
| Route/target lock | Backend rejects with `ASSIGNMENT_ROUTES_LOCKED` | Translate to "Rute dan target terkunci karena tugas sudah dimulai" in creation/edit modal | Section 13 |
| Patrol rounds | One in-progress per duty; `run_number` per duty+route; expected count | Keep; ensure schedule card distinguishes `Selesai` from `Tidak lengkap` at checkout | F-03, F-14 |
| Duty end | Blocked while patrol in progress; check-out hidden in patrol section | Keep; if patrol is active, explain "Selesaikan putaran atau hubungi supervisor" near check-out affordance | Section 13 |
| Supervisor override | Force-complete with mandatory reason; audit and sync change | Keep; link from duty/patrol context; label clearly as override | F-04 |
| Visibility | Overview has no assignment summary; duty monitor presence-only; reports lack execution section | Add derived summary to overview, duty context to monitor, execution breakdown to reports | F-03, F-04, F-08 |

### 10.3 Ownership and handoff rules (recommended presentation)

| Action | Guard | Supervisor | System/derived |
| --- | --- | --- | --- |
| Create/edit draft schedule/assignment | No | Yes before duty starts | Validates overlap, active routes, guards |
| Route/target edits after duty starts | No | Blocked (`ASSIGNMENT_ROUTES_LOCKED`) | Enforces immutability |
| Cancel schedule/assignment | No | Yes only when no active duty/patrol | Rejects with `ASSIGNMENT_HAS_ACTIVE_WORK` / `PATROL_SESSION_IN_PROGRESS` |
| Start/end duty, start/complete patrol rounds | Yes (own assignment) | No | Validates and records sessions; derives execution status |
| Mark assignment execution status manually | No | **No** | Derived only; supervisor sees read-only progress |
| Force-complete patrol | No | Yes with mandatory reason | Audit + sync change |
| Incident triage, documents, closure | No | Yes | Valid transition table (Section 14) |
| Urgent incident acknowledgement | Recipient only | No | Recipient row, status unchanged |

---

## 11. Recommended Dashboard Information Architecture

### 11.1 Navigation structure

`[source]` Keep the existing AppShell groups and canonical `/admin/schedules` route; refine labels and information placement rather than adding new sections.

| Group | Destination | Purpose | Changes from current |
| --- | --- | --- | --- |
| Operasional | Beranda (`/overview`) | Shift command view: what needs attention now | Add derived assignment execution summary; clarify online vs on duty |
| Operasional | Personel & Tugas (`/admin/duty`) | Presence + active duty/route/patrol context | Replace presence-only table with context columns and drill-down |
| Operasional | Patroli (`/admin/patrol`) | Patrol list/detail/evidence/force-complete | Add assignment/route breadcrumb and derived status context |
| Operasional | Insiden | Incident list/detail workspace | Add priority and ack-state filters; clarify incident assignments as follow-up |
| Operasional | Peta lokasi & gedung | Static site/building map reference | Rename honestly; remove impression of live tracking |
| Operasional | Jadwal (`/admin/schedules`) | Schedule + inline multi-route assignment management | Keep; add derived status filter and one-click filtered view from overview |
| Konfigurasi | Shift, Rute, Pengguna, Perangkat, Face review | Master data and devices | Keep; strengthen "berlaku untuk sesi baru" note at route edit |
| Laporan & audit | Laporan | Operational reporting + CSV | Add "Eksekusi penugasan" section |
| Laporan & audit | Audit/aktivitas | Existing audit visibility | Keep |

### 11.2 Recommended Overview composition

`[source]` Built from `OverviewController` fields plus existing `AssignmentProgressService::summary()`:

1. **Shift readiness strip** (top): assignment summary counts for today: Belum mulai, Sedang bertugas, Sedang patroli, Selesai, Terlewat, Tidak lengkap, Dibatalkan. Each count opens `/admin/schedules` filtered to that status/date.
2. **KPI row**: Petugas online and Petugas bertugas shown as separate KPIs (or one paired KPI with both numbers) so presence is never mistaken for duty; Patroli hari ini; Urgent belum dikonfirmasi; Tinjauan face verification.
3. **Prioritas perhatian**: urgent incidents (with recipient ack counts), Terlewat/Tidak lengkap assignments, face review queue, pending/revoked/stale devices.
4. **Sedang berjalan**: active patrol sessions with guard, route, run progress, and last checkpoint time.
5. **Pintasan**: Peta lokasi & gedung, Insiden, Patroli, Personel & Tugas, Jadwal, QR Code. Label map as reference, not live.

`[question]` Should the overview poll or refresh at the same cadence as incident list (15s), or rely on manual refresh? Validate with supervisor workflow before adding live claims.

### 11.3 Recommended Schedule page (assignment workspace)

- Keep calendar + day list + inline create/edit modal (`ScheduleAdmin.vue`).
- Add status filter chips using derived execution statuses, plus guard/route filter if list grows; do not add a second assignment page.
- Show a compact progress column per assignment: `2/3 putaran · Sedang patroli · Rute A (Berjalan), Rute B (Belum mulai)`.
- Display a lock chip ("Terkunci: tugas sudah dimulai") on assignments with an existing duty session; edit modal shows the same explanation and disables route/target fields.
- Keep cancel/purge rules; translate backend error codes into Indonesian explanations.
- After publishing/cancelling, show what changed ("Jadwal diterbitkan · 2 petugas akan menerima jadwal saat sinkronisasi").

### 11.4 Recommended Personel & Tugas page (replaces presence-only monitor)

Table columns: Petugas, Presence ("Online · 2 mnt lalu" / "Offline"), Status turunan penugasan, Rute aktif, Patroli (putaran ke-n/target), Aktivitas terakhir. Rows for online guards without duty show "Online, belum mulai tugas"; rows for on-duty guards without fresh presence show "Sedang bertugas · presence tidak segar" to expose staleness. Each row links to patrol detail or filtered schedule row.

### 11.5 Recommended Incident workspace

- **List**: keep search and status filters; add priority filter (Semua, Mendesak/Urgent, Normal) and "Perlu konfirmasi" filter based on recipient ack state. Show a small ack summary on urgent cards (e.g., "2/3 penerima mengonfirmasi") `[assumption]` list payload already contains or can contain counts; verify API shape before UI dependency.
- **Detail**: split action bar into "Status" and "Prioritas" to avoid accidental priority edits; keep documents/closure supervisor-owned; show a timeline with status changes, priority changes (with reason), acknowledgements, assignments, actions, documents.
- **Triage modal**: single submit intent. If both priority and status change, call one atomic endpoint; if only status changes, no priority reason is required unless transition policy requires a reason (reject/close/reopen). Show valid next statuses only.
- **Incident assignments**: label section "Tindak lanjut" and states/actions distinctly; completion requires a note; no link to schedule assignment statuses.
- **Map/location**: if incident has coordinates from report GPS, show text coordinates or link to static map reference; do not promise live pin without overlay work.

### 11.6 Recommended Reports

Add "Eksekusi penugasan" section before or beside patrol breakdown:
- Totals: total, selesai, sedang berjalan, belum mulai, terlewat, tidak lengkap, dibatalkan.
- Table per guard/route: target putaran, putaran selesai, sesi patroli, status turunan, catatan override (force-complete reason).
- CSV columns expanded to include derived status and target vs completed runs.
- Keep existing date/group/building/route/guard filters; ensure assignment section respects the same filters.

---

## 12. Recommended Mobile Information Architecture

### 12.1 Keep two-tab shell, remove conflicting paths

`[source]` Retain the two top tabs (Peta, Tugas) and the drawer, but make destinations canonical:

| Destination | Recommended target | Notes |
| --- | --- | --- |
| Tab 1: Peta | Existing map/site view | Reference map; no unsupported live claims |
| Tab 2: Tugas | `TasksTab` | Single place for schedule cards, duty start, route start, active patrol, round completion, check-out |
| Drawer: Insiden | Canonical incident feed | Keep status filters aligned with six-status lifecycle; rename subtitle |
| Drawer: Urgent | Urgent inbox | Recipient-aware acknowledgement states; SOS preserved |
| Drawer: Jadwal & Tugas | Opens Tasks tab / schedule tasks page | Redirect legacy `ScheduleListScreen`/`DutyHomeScreen` expectations to the same task model or keep read-only history only |
| Drawer: Profil / Zona & Posko / Notifikasi / Rekap | Existing screens | Keep; remove legacy `PatrolScreen` push from `DutyHomeScreen` by retiring that entry |
| Presence header | On/Off toggle with active-duty warning | Keep existing warning copy |
| Sync indicator | Add "Perlu tindak lanjut" state for rejected outbox items | See 12.4 |

### 12.2 Tasks tab hierarchy (within each schedule/assignment card)

1. **Header**: shift name, time window, derived status label ("Belum mulai", "Sedang bertugas", "Selesai", "Terlewat", "Tidak lengkap"), and sync freshness if offline.
2. **Primary action**: "Mulai tugas" when eligible; disabled with reason when not (e.g., "Di luar jendela waktu", "On Duty diperlukan", "Menunggu sinkronisasi"). After duty active, show "Sedang bertugas" and check-out only when no patrol is active.
3. **Route rows**: route name, expected/completed rounds (`2/3 putaran`), "Mulai patroli" when eligible, "Berjalan" badge while active, "Selesai" badge when run target reached (no "Ulangi").
4. **Active patrol panel**: checkpoint timeline, next checkpoint guidance, "Selesaikan Putaran" with confirmation; no check-out control inside this section.
5. **Help/override**: if patrol was force-completed by supervisor, show "Dihentikan supervisor" with reason and next-step guidance.

### 12.3 Incident flow IA (mobile)

- **Report**: photo section remains attached to main report; GPS captured best-effort for all reports; local-first save with clear offline snackbar; show pending sync badge on the saved report card.
- **Feed**: subtitle reflects all visible incidents plus offline cache indicator; filter chips match canonical statuses exactly, with "Diproses" defined as `verified` + `in_progress` (or renamed per Section 13 decision).
- **Detail**: show canonical status pill plus separate acknowledgement badge ("Anda penerima", "Sudah dikonfirmasi", "Bukan penerima"); "Akui insiden" only when `canAcknowledge`.
- **Urgent inbox**: same recipient-aware states; no "Konfirmasi" for non-recipients; SOS action stays prominent; urgent items can be viewed by all guards per policy.

### 12.4 Offline sync states to make visible

`[source]` Derived from existing outbox/retry behavior:

| State | Trigger | Mobile presentation |
| --- | --- | --- |
| Tersimpan lokal | Local write succeeded, outbox pending | Snackbar "Laporan tersimpan lokal, akan tersinkron saat online"; item badge "Menunggu sinkronisasi" |
| Sedang sinkron | Push in progress | Sync banner/indicator |
| Ditolak | 4xx terminal (e.g., `NOT_A_RECIPIENT`, validation) | "Perlu tindak lanjut" list with reason, time, entity, safe actions |
| Gagal sementara | Network/408/429/5xx | Retrying indicator; manual "Coba lagi" allowed |
| Selesai | Server receipt confirmed | Clear pending badge; refresh pulled state |

---

## 13. Recommended UI/UX Interaction Patterns

### 13.1 Cross-platform interaction principles

`[source]` Apply consistently to dashboard and mobile without changing business rules:

1. **Server owns workflow state; UI shows intent and feedback.** Never present a manual control for derived assignment execution status. Supervisor actions are explicit intent controls (verify, advance status, assign follow-up, close) with clear results.
2. **Separate concepts visually.** Incident status and acknowledgement state use distinct badges and labels; schedule execution status is never labeled the same as incident follow-up status.
3. **One intent, one submit.** A modal with priority and status changes performs one backend intent or clearly separates two independent actions; disable submit while pending and reset busy state in `finally`.
4. **Explain blocks before they fail.** Disable or annotate actions with the reason ("Terkunci: tugas sudah dimulai", "Check-out tidak tersedia saat patroli berjalan"), while still handling backend error codes defensively.
5. **Offline is a first-class state.** Show pending, retrying, rejected, and confirmed states; never show a plain success state for data that is only local.
6. **Indonesian copy, consistent punctuation.** Use "·" or "s.d." for separators/ranges; avoid em/en dashes in UI strings. Keep existing Indonesian terms: jadwal, penugasan, petugas, patroli, putaran, titik, insiden, laporan, konfirmasi.
7. **Destructive and override actions are deliberate.** Cancel, purge, force-complete, close/reject require confirmation with context and, where already required by backend, a mandatory reason.

### 13.2 Component patterns and copy

| Situation | Pattern | Example Indonesian copy |
| --- | --- | --- |
| Derived execution badge | Read-only badge with label + icon; tooltip/popover explains derivation | "Sedang patroli · 2/3 putaran"; "Tidak lengkap · 1 dari 3 putaran" |
| Route/target locked | Disable route/target fields; keep read-only summary; show lock chip | "Rute dan target terkunci karena tugas sudah dimulai" |
| Cancel blocked | Confirmation dialog explains active work; on API error show inline alert | "Tidak dapat dibatalkan: masih ada tugas atau patroli berjalan" |
| Duty start disabled | Button disabled with helper text; if tapped area, show reason | "Belum bisa mulai tugas: di luar jendela waktu" / "Aktifkan On Duty terlebih dahulu" |
| Offline save | Snackbar + persistent pending badge on item | "Laporan tersimpan lokal, akan tersinkron saat online" |
| Sync rejected | "Perlu tindak lanjut" panel with reason and safe actions | "Konfirmasi ditolak: Anda bukan penerima insiden ini" |
| Incident status vs ack | Status pill + separate acknowledgement chip | "Status: Terkirim" alongside "Konfirmasi Anda: Sudah dikonfirmasi" |
| Urgent inbox action | Show "Konfirmasi" only when eligible; otherwise info row | "Bukan penerima · hanya dapat melihat" |
| Non-recipient attempt (defensive) | Inline toast/panel, no retry loop | "Hanya petugas yang menerima siaran yang dapat mengonfirmasi" |
| Triage modal | Tabs or sections "Status" and "Prioritas"; submit validates only changed sections | "Ubah status" / "Ubah prioritas" |
| Required reason | Inline counter and validation; explain policy | "Alasan perubahan prioritas wajib diisi" (only for priority changes) |
| Status transition | Select shows only valid next states; explanatory note for reopen/close | "Selesaikan insiden" / "Tutup insiden" / "Buka kembali" |
| Incident follow-up assignment | Distinct section title/actions | "Tindak lanjut insiden"; "Tandai selesai" with note field |
| Map page | Reference styling and label; explanatory caption | "Peta lokasi dan gedung · bukan pelacakan langsung" |
| Force-complete patrol | Destructive-styled modal with mandatory reason and consequence summary | "Hentikan patroli oleh supervisor" + "Alasan wajib dicatat" |
| Publish schedule disabled | Show checklist why | "Minimal 1 penugasan aktif diperlukan untuk menerbitkan" |

### 13.3 State coverage requirements

For every modified screen, implement and verify:

- **Loading:** skeleton or inline spinner without layout shift; disabled actions while loading.
- **Empty:** explains what is missing and the next action (e.g., "Belum ada penugasan hari ini · Tambah jadwal").
- **Error:** inline message with retry; preserve user input; map API error codes to Indonesian text.
- **Partial success:** when an offline batch has mixed results, show confirmed vs rejected counts and direct user to "Perlu tindak lanjut".
- **Success:** concrete confirmation of what happened and what happens next (sync timing, recipient impact).
- **Accessibility:** status not conveyed by color alone (label/icon); modal focus trap; touch targets adequate on mobile; screen-reader labels for badges and destructive actions.

### 13.4 Navigation and feedback pitfalls to avoid

- `[source]` Avoid quick links whose names promise live capability not delivered (Peta): rename or clearly caption.
- `[source]` Avoid duplicating a screen under two routes where behavior differs (legacy PatrolScreen vs TasksTab): single canonical path.
- `[source]` Avoid optimistic local status rewrites that are not part of the server state machine (mobile ack): use separate local state fields.
- `[source]` Avoid polling-driven lists that wipe user filters or scroll position: preserve filter state across 15s refresh (validate during implementation `[assumption]`).

---

## 14. Proposed State and Status Lifecycle

### 14.1 Incident status lifecycle (recommended)

`[source]` Statuses are fixed by backend migration `incidents_status_check`; recommended transitions below refine UX/API enforcement and must be confirmed by the product owner `[question]`. `[assumption]` Transition policy is inferred from supervisor ownership and current labels.

```mermaid
stateDiagram-v2
    [*] --> submitted: Petugas membuat laporan
    submitted --> verified: Supervisor memverifikasi
    submitted --> rejected: Supervisor menolak (alasan wajib)
    verified --> in_progress: Supervisor menugaskan tindak lanjut
    verified --> rejected: Supervisor menolak (alasan wajib)
    in_progress --> resolved: Supervisor menandai selesai
    resolved --> closed: Supervisor menutup (dokumen lengkap)
    resolved --> in_progress: Buka kembali (alasan wajib)
    closed --> in_progress: Buka kembali (alasan wajib)
    rejected --> submitted: Buka kembali (alasan wajib)
    note right of submitted
      Konfirmasi penerima (acknowledgement)
      disimpan terpisah dan tidak mengubah status.
    end note
    note right of in_progress
      Tindak lanjut insiden bersifat manual
      dan terpisah dari status eksekusi penugasan.
    end note
```

| Status | Guard-visible meaning | Supervisor actions (recommended) | Mobile display |
| --- | --- | --- | --- |
| `submitted` | Laporan terkirim, menunggu verifikasi | Verifikasi, tolak dengan alasan | "Terkirim" |
| `verified` | Sudah diverifikasi, belum ditindaklanjuti | Mulai tindak lanjut (`in_progress`), tolak dengan alasan | "Diterima" (masuk filter Diproses) |
| `in_progress` | Tindak lanjut berjalan | Tandai selesai (`resolved`), tolak jika belum ditangani | "Diproses" |
| `resolved` | Selesai menunggu penutupan | Tutup (`closed`), buka kembali dengan alasan | "Selesai" |
| `closed` | Ditutup, dokumen final | Buka kembali dengan alasan | "Ditutup" |
| `rejected` | Ditolak | Buka kembali dengan alasan | "Ditolak" |

`[question]` Confirm whether `verified → rejected` and `resolved → rejected` are allowed, and whether reopening `closed` is permitted for the supervisor center.

### 14.2 Incident acknowledgement lifecycle (separate from status)

`[source]` Recipient rows exist for urgent broadcasts and SOS; backend acknowledgement does not change incident status. Recommended distinct states for UI/local cache:

| Acknowledgement state | Meaning | UI |
| --- | --- | --- |
| Bukan penerima | Guard can view incident but has no recipient row | "Bukan penerima · hanya dapat melihat" |
| Penerima belum konfirmasi | Recipient row exists, no acknowledgement | "Konfirmasi" action (Urgent inbox/detail) |
| Menunggu sinkron | Local acknowledgement queued offline | "Menunggu sinkronisasi" badge |
| Sudah konfirmasi | Server confirmed acknowledgement | "Sudah dikonfirmasi" chip |
| Ditolak | Server rejected acknowledgement (e.g., stale/not recipient) | "Perlu tindak lanjut" explanation |

### 14.3 Schedule and assignment lifecycle

`[source]` Current backend behavior to preserve:

| Entity/state | Values | Rules |
| --- | --- | --- |
| Schedule | `draft`, `published`, `cancelled`, `completed` | Publish requires at least one active assignment; cancel cascades child cancellation unless active duty/patrol; delete blocked while assignments exist |
| Assignment row status | `assigned`, `accepted`, `cancelled`, `completed` | Supports re-assignment after cancellation via partial unique index; guard overlap exclusion enforced |
| Derived execution status | `not_started`, `on_duty`, `patrolling`, `completed`, `incomplete`, `missed`, `cancelled` | Read-only, derived from duty/patrol sessions; never set manually by supervisor |
| Route progress | `target`, `completed_runs`, `in_progress` per route | Expected count 1 s.d. 50; locked after duty starts (`ASSIGNMENT_ROUTES_LOCKED`) |

### 14.4 Duty and patrol lifecycle

| Entity | States / transitions | Guards |
| --- | --- | --- |
| Duty session | start → active/in-progress → completed | One active per guard; ownership; active guard; published schedule; duty window + grace; fresh online presence; end blocked while patrol in progress (`PATROL_SESSION_IN_PROGRESS`); start idempotent for replay |
| Patrol session | start → in_progress → completed (or force-completed by supervisor with reason) | One in-progress per duty; per-duty+route `run_number`; route must be assigned and active/non-empty; completion validates evidence; idempotent completion |
| Patrol event | queued → synced / rejected / retry | Validated against active session, checkpoint membership/order, GPS/geofence, dwell, checklist, biometric prohibition; sync receipt/hash idempotency |
| Face verification | verification submitted → review queue | Review notes do not change patrol status (existing explicit rule) |

### 14.5 Recommended enforcement

- `[source]` Keep DB check constraints for allowed status values; enforce transition rules in application service (and add tests) before tightening via DB triggers, since current UI/status history must be migrated cleanly.
- `[source]` Require reason for `rejected`, reopen to `in_progress`/`submitted`, and priority changes; store audit entries in existing audit/change mechanisms.
- `[source]` Do not add a persisted manual execution-status field for schedule assignments; expose only derived values and force-complete audit metadata.

---

## 15. Backend and API Implications

### 15.1 Contract alignment recommendations

`[source]` Minimal additive changes built on existing endpoints/services:

| Area | Change | Backward compatibility / notes |
| --- | --- | --- |
| Incident list/detail payload | Ensure canonical six statuses plus recipient/ack fields (including `can_acknowledge`, recipient status/counts) are exposed wherever mobile renders lists, not only detail | Additive fields; keep existing keys; mobile derives UI states from these fields |
| Incident filters | Support optional priority filter and acknowledgement-state/needs-ack filter on admin index; document exact query params used by dashboard | Additive query validation; 15s polling unchanged |
| Triage | Add one supervisor endpoint (e.g., triage action) that applies optional priority and optional status atomically in a DB transaction with one reason field validated conditionally; keep existing changePriority/changeStatus endpoints for compatibility | No schema change; audit records; transition validation in service |
| Status transitions | Server validates allowed state transitions from Section 14 and returns a stable error code (e.g., invalid transition) with current status | Confirm transition table with owner `[question]`; tests for each allowed/disallowed edge |
| Overview | Include derived assignment summary for today (counts per execution status) and optionally active duty/patrol context; reuse `AssignmentProgressService::summary()` | Additive JSON; frontend can fall back gracefully if absent during rolling deploy |
| Duty monitor | Provide admin duty-session/context rows (guard, assignment, route, active patrol, last activity) or compose from existing admin patrol list + presence endpoints if sufficient | Verify existing endpoints before adding new route `[assumption]`; avoid duplicate sources |
| Reports | Ensure report payload/CSV exposes assignment-execution counts and per-route target vs completed runs (service already computes assignment metrics) | Additive fields/CSV columns; keep existing columns stable for consumers |
| Map | No backend feature work; only dashboard labeling unless real telemetry is separately approved | Do not introduce tracking claims |
| Incident follow-up assignments | Clarify naming in API payload/UI; optionally require completion note for incident-assignment completion | Validate whether DB columns support note/timestamp; if not, decide whether feature is in scope `[question]`: do not invent fields silently |
| Mobile ack | Server endpoint remains correct (acknowledgement does not change incident status); ensure response returns acknowledgement state so mobile does not infer status changes | No server schema change |

### 15.2 Preserve existing safeguards

`[source]` The following server behaviors must remain intact through any change:

- Role middleware boundaries (`role:guard`, `role:guard,supervisor`, `role:supervisor`) and supervisor-only ownership of incident status/priority/documents/closure.
- Assignment route/target lock (`ASSIGNMENT_ROUTES_LOCKED`), active-work cancel block (`ASSIGNMENT_HAS_ACTIVE_WORK`), overlap exclusion (`23P01`), schedule publish/delete constraints, and partial unique indexes.
- `DutySessionService` validations (ownership, active guard, published schedule, window + grace, fresh online presence, one active duty, idempotent replay, patrol-in-progress end block).
- `PatrolSessionService` validations, run numbering, route snapshots, evidence requirements, idempotent completion, supervisor force-complete reason/audit.
- `EventIngestionService` ordering/geofence/dwell/checklist/biometric rules; `SyncPushService` receipt/hash idempotency, batch max 100, per-event isolation, retryable vs rejected classification.
- Incident creation media restriction (photos only reporter's stored media), report number generation, urgent broadcast snapshot semantics, SOS presence targeting.

### 15.3 Testing implications (backend)

- Add contract tests proving incident statuses and acknowledgement are independent (extend existing `test_acknowledgement_does_not_change_incident_status`).
- Add transition matrix tests for allowed/disallowed status changes and reason requirements.
- Add API tests for overview assignment summary counts matching `AssignmentProgressService` for seeded sessions (not started, on duty, patrolling, completed, incomplete, missed, cancelled).
- Add tests that triage atomic endpoint rolls back both fields on validation failure and emits one coherent change record.
- Verify existing server suite before/after each slice; no schema migration required for the recommended contract alignment.

---

## 16. Offline-First and Synchronization Implications

### 16.1 Principles to preserve

`[source]` Existing offline-first behavior is a strength:

- Local SQLite write first, then outbox enqueue; no network dependency for capturing events, checklist, media references, or incident drafts.
- Media upload precedes dependent `patrol.complete` / `incident.created` pushes.
- Outbox payloads include stable identifiers and ordering fields (`assignment_id`, `route_id`, `run_number`, `local_sequence`, `recorded_at_device`, `device_timezone`, `schema_version`) plus idempotent event/receipt identifiers.
- Sync pull applies schedules/assignments/routes, deletes cancelled/removed items, and preserves active patrol plan safety (`_applyPatrolSession` only updates the active mapped session; supervisor force-close finishes local session appropriately).
- Retry classification: network/408/429/5xx retry; other 4xx terminal (with product decision to revisit for specific recoverable cases if needed).

### 16.2 Required local changes and migrations

| Change | Type | Notes |
| --- | --- | --- |
| Split local incident status from acknowledgement state | Mobile SQLite migration (schema version bump after v7) | Map legacy local `acknowledged` rows to canonical incident status (from last server pull or `submitted` if never synced) plus acknowledgement state; pull remains source for incident status; never map ack back into status |
| Recipient/ack state in local incident cache | Mobile model/DAO + pull processor | Store `canAcknowledge` and ack state from detail/list payloads; stale values show refresh-needed state rather than offering "Konfirmasi" blindly |
| Rejected outbox visibility | Mobile sync state/UI (no schema requirement if outbox already stores status/reason; verify `[assumption]`) | Surface terminal rejections with reason and entity reference; allow dismiss or guided correction |
| GPS for text-only reports | Mobile client only (backend already accepts location fields `[source]`) | Best-effort; must not block offline save if location unavailable/denied; record absence explicitly |
| Offline duty-start policy | Product decision + optional server grace policy | If offline check-in required, define acceptance window and presence evidence; if not, disable "Mulai tugas" offline with clear copy "Mulai tugas memerlukan koneksi" |
| Incident follow-up completion note | Backend/frontend only if scope approved | Check existing schema support before implementation; do not add columns without migration plan |

### 16.3 Synchronization conflict rules (recommended)

- **Server authoritative:** incident status/priority, schedule/assignment rows and locks, duty/patrol session canonical IDs and derived execution status, force-complete override.
- **Client authoritative until acknowledged:** captured patrol events, checklist results, media metadata/hashes, incident report content/photos queued locally; server validates on ingestion and rejects invalid items individually.
- **Acknowledgement:** treat as a recipient-scoped action with idempotent request; on success update ack state only; if rejected (e.g., no longer recipient/stale), show reason and refresh incident/recipient state rather than retrying blindly.
- **Reconnect ordering:** presence/heartbeat and pull refresh should run before or alongside pushing stale queued duty actions when online, so client sees latest schedule/assignment state; preserve outbox sequence and never reorder media after completion dependency.
- **Pull vs pending outbox:** pull must not delete local evidence queued for push; cancelled assignments with active local patrol need explicit resolution guidance (server already blocks cancellation with active patrol, so local mismatch should surface as "perlu sinkronisasi" rather than silent deletion).

### 16.4 Sync observability for supervisors and guards

- Guard: visible pending/retry/rejected counts; detailed "Perlu tindak lanjut" screen; clear retry action when network returns.
- Supervisor: `[assumption]` if mobile sync rejections are reported to server or can be derived from missing evidence, add an overview attention row; otherwise do not claim real-time visibility of device outbox state. At minimum, overview attention should flag derived `missed`/`incomplete` assignments and recent patrol sessions lacking expected evidence.
- Diagnostics: keep last sync time, cursor, and failed item reasons available for support without exposing biometric data (face verification payload prohibition remains in force).

### 16.5 Offline test scenarios to add

1. Create text-only incident offline with GPS unavailable: saves locally, queues, later syncs with null location and explicit UI state.
2. Recipient acknowledges urgent incident offline: local ack state "Menunggu sinkron" while status remains canonical; on sync ack becomes "Sudah dikonfirmasi", status unchanged.
3. Non-recipient opens urgent inbox: no "Konfirmasi"; forced/direct request rejection surfaces "Perlu tindak lanjut" and does not retry forever.
4. Supervisor force-completes active patrol while guard offline: guard pull closes local active session per existing mapping, shows override reason, prevents further events on that session.
5. Duty start queued offline beyond window/stale presence: server rejection reason visible on task card; no orphaned patrol events accepted; local evidence remains exportable/recoverable.
6. Mixed outbox batch with one rejected and others accepted: confirmed items marked done; rejected item isolated and visible; sync cursor advances without losing retry semantics.

---

## 17. Implementation Priority

### 17.1 Prioritized work packages

| Order | Priority | Work package | Findings | Why now | Effort | Risk if deferred |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | P0 (Critical) | Align incident status + acknowledgement contract across backend/dashboard/mobile; add local ack split | F-01, F-06, F-15 | Prevents wrong queues, status reversal, and supervisor/guard disagreement on incidents | Medium | High: verified incidents missed; audit disputes |
| 2 | P0/P1 (High) | Recipient-aware urgent inbox + visible rejected outbox handling | F-02, F-18 | Stops non-recipient "Konfirmasi" dead ends and silent unsynced evidence | Medium | High: perceived failed response; missing evidence |
| 3 | P1 (High) | Supervisor triage simplification + atomic save + reason policy | F-05, F-17 | Removes friction and partial-save inconsistency in the highest-pressure supervisor task | Medium | High: slower urgent response; inconsistent audit |
| 4 | P1 (High) | Derived assignment execution summary on Overview and context on Personel & Tugas | F-03, F-04 | Makes the existing derived execution model operationally useful; no new status model | Medium to High | High: missed/incomplete duties detected late |
| 5 | P2 (Medium) | Valid status transitions and clearer lifecycle UX | F-16 | Completes incident contract safely after transition rules confirmed | Low to Medium | Medium: accidental invalid jumps |
| 6 | P2 (Medium) | Reports assignment-execution section + CSV columns | F-08 | Closes accountability loop for supervisors | Low to Medium | Medium: manual reconciliation |
| 7 | P2 (Medium) | Mobile offline duty-start policy + reason surfacing | F-14 | Protects offline field work from opaque rejection | Medium | Medium/High depending on offline requirement |
| 8 | P2 (Medium) | Text-only GPS capture + incident feed copy + model cleanup | F-10, F-11, F-15 | Low-risk correctness and trust improvements | Low | Medium: unlocatable reports; misleading copy |
| 9 | P2 (Medium) | Single mobile entry path; retire legacy DutyHomeScreen/PatrolScreen navigation | F-09 | Reduces duplicate UX and maintenance | Medium | Medium: inconsistent guard experience |
| 10 | P2 (Medium) | Incident follow-up semantics + completion note rule | F-12 | Prevents "Selesai" ambiguity while respecting supervisor closure ownership | Low to Medium | Medium: overstated resolution |
| 11 | P2 (Medium) | Update dashboard E2E to current IA/labels and add critical flow assertions | F-13 | Restores meaningful regression protection | Medium | Medium: regressions escape |
| 12 | P3 (Low) | Map labeling honesty | F-07 | Removes misplaced expectation; zero backend work | Very low | Low: trust erosion only |

### 17.2 Release slicing

- **Release slice 1 (safe hotfix):** F-01, F-06, F-02, F-15 (incident status/filter, ack split, recipient-aware urgent inbox) plus tests. Highest user-visible safety gain with contained surface.
- **Release slice 2:** F-05, F-16, F-17, F-12, F-13 (supervisor triage/transition semantics, follow-up wording, E2E refresh).
- **Release slice 3:** F-03, F-04, F-08, F-07 (derived execution visibility, duty context, reports, map label).
- **Release slice 4:** F-09, F-10, F-11, F-14, F-18 (mobile navigation cleanup, GPS, copy, offline policy/rejection UX).

### 17.3 Explicit non-goals (do not do as part of this remediation)

`[source]` Based on audit constraints:

- Do not add a manual schedule-assignment execution status control or backend column.
- Do not replace REST/mobile sync architecture, Laravel, Vue, Flutter, Drift, or PostgreSQL.
- Do not add real-time live guard tracking or map telemetry without separate product approval and infrastructure design.
- Do not weaken lock/cancel/overlap/run-numbering/idempotency safeguards to make UI simpler.
- Do not change user-facing copy to English or to old labels to satisfy the stale E2E test.
- Do not add new dependencies for implementing these changes.

---

## 18. Migration and Implementation Roadmap

### 18.1 Phase 0: Baseline verification and coordination

- `[source]` Re-run server tests: `cd apps/server && POSTGRES_PORT=5433 docker compose -f ../../infra/docker/compose.yaml up -d postgres && php artisan test` (not run during this read-only audit).
- `[automated]` Re-run mobile checks before edits: `cd apps/mobile && flutter analyze && flutter test`.
- `[source]` Inventory existing uncommitted work and coordinate changes; do not revert or overwrite pre-existing modifications. Commit only when requested.
- `[manual]` Confirm transition policy and offline duty-start requirement with product owner (`[question]` in Sections 6, 9, 14, 15).
- **Exit criteria:** clean baseline results recorded; open questions answered or explicitly deferred; backup taken before any schema/local-migration work.

### 18.2 Phase 1: Incident contract alignment (P0)

**Scope:** F-01, F-06, F-02, F-15.

**Backend:**
- Confirm incident list/detail payloads expose canonical status plus recipient/ack fields for all mobile list surfaces (additive if missing).
- Keep acknowledgement endpoint semantics unchanged; assert response includes acknowledgement state.
- Ensure admin incident filters support priority and ack/needs-confirmation where dashboard needs them (additive query params).
- Add/enable contract tests covering `verified` membership in "Diproses" semantics and ack-does-not-change-status.

**Mobile:**
- Add local SQLite migration after schema v7: split `incident_status` (six canonical values) from acknowledgement state; map legacy `acknowledged` rows to `submitted` (or last pulled status) + acknowledgement recorded if evidence exists.
- Update `IncidentRepositoryImpl` acknowledgement path and pull processor to update ack fields only.
- Update `IncidentFeedScreen` filters so "Diproses" includes `verified` and `in_progress` (recommended definition) and labels match canonical statuses; update `IncidentStatusPill` and model comments.
- Update `UrgentInboxScreen` to show "Konfirmasi" only when recipient+unacknowledged; display "Dikonfirmasi", "Menunggu sinkronisasi", and "Bukan penerima" states; no terminal rejection for non-recipients.
- Add widget/repository tests for: verified filter membership, ack status unchanged locally, urgent inbox recipient gating, migration from `acknowledged`.

**Dashboard:**
- Verify incident list/detail render canonical labels from `lib/status.ts`; show ack badge separate from status.
- No layout redesign in this phase.

**Rollback:** additive API fields can remain; mobile local migration is forward-only, so ship with migration tests and fallback default; revert UI filter change independently if needed. No server DB migration.

**Exit criteria:** `[automated]` all new tests pass; `[manual]` on test device, verified incident appears in Diproses; recipient ack shows "Dikonfirmasi" without changing status; non-recipient sees no Konfirmasi.

### 18.3 Phase 2: Supervisor triage and lifecycle clarity (P1/P2)

**Scope:** F-05, F-16, F-17, F-12, F-13.

**Backend:**
- Implement transition validation in incident service based on confirmed transition table; stable error code with current status.
- Add single atomic triage endpoint (priority + optional status + conditional reason) or transactional service method; preserve existing endpoints.
- Add tests for transition matrix, reason requirements, atomic rollback, audit entries.

**Dashboard:**
- Refactor triage modal into status/priority intent with conditional reason; single submit; busy state reset in `finally`; remove duplicate assignment.
- Restrict status options to valid next states; add reason prompts for reject/close/reopen.
- Rename incident follow-up section to "Tindak lanjut insiden" (distinct states/actions); add completion note per confirmed scope; translate lock/cancel errors.
- Update `apps/dashboard/tests/e2e/functional-redesign.mjs` to current IA/labels ("Jadwal", "Terbit", inline assignments) and add triage/assignment derived-label assertions.

**Rollback:** old endpoints remain; feature-flag/conditionally render new modal if needed; transition validation can be relaxed if owner changes policy. No schema migration.

**Exit criteria:** `[automated]` server transition tests + updated dashboard build/E2E pass; `[manual]` status-only triage saves without priority reason; atomic save leaves no partial state on induced failure.

### 18.4 Phase 3: Derived execution visibility (P1/P2)

**Scope:** F-03, F-04, F-08, F-07.

**Backend:**
- Add derived assignment summary for today to `OverviewController` using `AssignmentProgressService::summary()`.
- Provide duty-context admin payload (assignment, active route, active patrol, last activity) or compose via existing endpoints after verifying availability `[assumption]`.
- Extend report payload/CSV with assignment execution counts and route target vs completed runs (verify existing `OperationsReportService` coverage first).
- Add tests asserting overview/report counts match seeded sessions and cancelled/active-work constraints unchanged.

**Dashboard:**
- Add "Kesiapan shift" derived summary to `OverviewPage.vue` with drill-down links to filtered `ScheduleAdmin.vue`; split online vs on-duty KPIs.
- Update `DutyMonitorPage.vue` to "Personel & Tugas" with presence + duty/patrol context and explicit freshness/staleness.
- Add "Eksekusi penugasan" section to `ReportsPage.vue` and CSV; ensure filters apply.
- Rename Map page/shortcut to "Peta lokasi & gedung" and caption it as reference; remove live-operation implication.
- Update route edit note to reinforce "berlaku untuk sesi baru" at point of edit.

**Rollback:** additive JSON fields safe; UI blocks can be conditionally hidden if data missing. No DB migration.

**Exit criteria:** `[automated]` backend tests for counts, dashboard build; `[manual]` supervisor can see today's not-started/on-duty/patrolling/completed/incomplete/missed counts from Beranda and drill to matching schedule rows; duty monitor distinguishes online vs on duty.

### 18.5 Phase 4: Mobile offline UX and navigation cleanup (P2)

**Scope:** F-09, F-10, F-11, F-14, F-18.

**Product decisions needed first:** `[question]` offline duty-start support, transition/ack copy approval, rejected-item dismissal policy.

**Mobile:**
- Implement "Perlu tindak lanjut" sync surface for terminal rejected outbox items with reason/time/entity and safe actions; add sync badge count; keep retry behavior unchanged for retryable errors.
- Capture best-effort GPS for all incident reports (including text-only), with explicit unavailable state and no blocking of offline save.
- Update incident feed subtitle and cache/offline indicator wording.
- Make task cards display derived assignment statuses and server rejection reasons for duty start; implement offline duty-start behavior per product decision.
- Redirect legacy shell/drawer entries to canonical screens; remove `PatrolScreen` push from `DutyHomeScreen` by retiring/gating legacy flow; verify no dead navigation.
- Add tests: rejected outbox display, recipient non-retry, text-only GPS, task card status/reason, navigation destinations.

**Rollback:** UI changes are client-local; outbox data model preserved; legacy screens can be reinstated temporarily if redirect causes navigation issue, but avoid maintaining two active flows.

**Exit criteria:** `[automated]` `flutter analyze` clean, `flutter test` passes with new tests, debug APK built; `[manual]` device verification of offline incident, urgent non-recipient, rejected sync, task status, and single navigation path.

### 18.6 Phase 5: Verification, documentation, and release

`[source]` Deployment and validation steps (execute only when implementation is approved; this audit performed none):

1. Run full server test suite, dashboard typecheck/build and updated E2E, mobile analyze/test/build.
2. Deploy backend first (additive fields/endpoints), verify API smoke; deploy dashboard; distribute mobile build.
3. Verify existing production migration remains intact (`2026_12_17_000000_add_assignment_routes_and_shift_routes` applied; no new server migration expected from Sections 14 s.d. 16).
4. `[manual]` Smoke test: publish schedule with multi-route assignment; guard duty + patrol flow; supervisor overview counts; triage status-only and priority-change; urgent broadcast recipient + non-recipient; offline incident sync; force-complete with reason.
5. Monitor sync rejections/audit entries and supervisor feedback; document any deviations from transition policy.
6. Update this audit's assumptions/questions with answers and evidence; keep evidence labels in follow-up reports.

### 18.7 Rollback strategy summary

| Change type | Rollback approach |
| --- | --- |
| Additive API fields/endpoints | Leave fields deployed; revert clients independently; existing endpoints intact |
| Server transition validation/triage | Revert to existing changePriority/changeStatus calls if needed; keep audit entries |
| Dashboard IA additions | Hide new blocks via conditional rendering; old routes remain |
| Mobile SQLite migration | Forward-only; ship with migration tests and backup/reinstall guidance for debug testers; never downgrade database in place |
| Mobile navigation redirects | Temporarily re-enable legacy route while keeping canonical flow primary; fix forward |
| Sync rejection UI | Display-only over existing outbox states; safe to revert UI layer |

### 18.8 Roadmap timeline estimate (relative, not calendar commitment)

`[assumption]` Estimates depend on team size and review cadence:

- Phase 0: 0.5 day
- Phase 1: 2 s.d. 3 days
- Phase 2: 2 s.d. 3 days
- Phase 3: 3 s.d. 4 days
- Phase 4: 2 s.d. 3 days
- Phase 5: 1 s.d. 2 days

Total: approximately 10 s.d. 16 engineering days plus device/manual verification, split into four shippable slices (Section 17.2).

---

## 19. Final Recommendations

### 19.1 Recommended decisions

1. **Fix the incident contract first.** `[source]` Centralize canonical incident statuses (`submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected`) and keep recipient acknowledgement as a separate state across backend payload, dashboard, and mobile. This resolves F-01, F-06, F-15 and removes the root cause of F-02.
2. **Make the urgent inbox recipient-aware.** `[source]` Show "Konfirmasi" only when `canAcknowledge`/recipient state allows it; show "Dikonfirmasi", "Menunggu sinkronisasi", or "Bukan penerima" otherwise, and give terminal sync rejections a visible "Perlu tindak lanjut" path (F-02, F-18).
3. **Simplify supervisor triage without weakening audit.** `[source]` Require reasons only when policy demands (priority changes, reject/close/reopen), support one atomic save for combined changes, and restrict status choices to valid transitions (F-05, F-16). Preserve supervisor ownership of documents and closure.
4. **Expose derived execution, do not manualize it.** `[source]` Keep `AssignmentProgressService` as the sole source of assignment execution status. Surface its summary on Overview, add duty/patrol context to Personel & Tugas, and add an "Eksekusi penugasan" report section for drill-down and CSV accountability (F-03, F-04, F-08).
5. **Be honest about operational claims.** `[source]` Label the map as location/building reference unless live telemetry is separately designed; distinguish online presence from on-duty execution; make incident feed copy match remote/cache behavior and offline state (F-07, F-11).
6. **Preserve offline-first correctness and make its states visible.** `[source]` Keep SQLite-first writes, media-before-completion ordering, idempotency, and existing validation rules. Add best-effort GPS for all reports, expose derived task statuses and duty-start rejection reasons, define offline duty-start policy, and migrate local ack data carefully (F-10, F-14, F-18).
7. **Retire the duplicate mobile path and restore test truth.** `[source]` Route legacy entries to canonical screens and update the dashboard E2E spec to the current Indonesian UI rather than reverting UI labels for stale tests (F-09, F-13).
8. **Clarify incident follow-up semantics.** `[source]` Rename incident assignment completion to a distinct follow-up action with a note, preventing confusion with derived schedule execution (F-12).

### 19.2 What is already good and should not be disrupted

- `[source]` Derived, tamper-resistant execution status with strong backend constraints (one active duty, one in-progress patrol, per-duty+route run numbering, route lock, active-work cancel block, overlap exclusion, publish/delete guards).
- `[source]` Supervisor ownership of incident status, priority, documents, and closure; recipient-scoped acknowledgement; urgent broadcast to active duty sessions; SOS fresh-presence targeting.
- `[source]` Offline-first outbox with idempotent receipts/hashes, per-event isolation, retry classification, media upload ordering, and safe pull handling of cancelled/removed assignments.
- `[source]` Current mobile task simplification and photo preview behavior, and explicit honesty notes such as face-review notes not changing patrol status and forced-complete requiring a reason.
- `[source]` Centralized Indonesian status labels on dashboard (`lib/status.ts`, `lib/assignmentStatus.ts`).

### 19.3 Open questions and assumptions to validate

| ID | Type | Item | Needed decision / validation |
| --- | --- | --- | --- |
| Q-01 | `[question]` | Incident transition matrix | Confirm allowed transitions (especially `verified → rejected`, `resolved → rejected`, reopening `closed`/`rejected`) and required reason per transition |
| Q-02 | `[question]` | Offline duty-start requirement | If required, define server acceptance policy for delayed synced check-ins (presence evidence, time grace) without weakening one-active-duty/ownership; if not required, show clear "memerlukan koneksi" copy |
| Q-03 | `[question]` | Incident follow-up completion note | Decide whether completion requires note/timestamp; verify schema support before promising UI |
| Q-04 | `[assumption]` | Incident list payload ack/recipient fields | Verify list endpoint exposes recipient/ack fields or add them; avoid UI depending on unknown fields |
| Q-05 | `[assumption]` | Admin duty-context data source | Verify existing endpoints provide assignment/route/active patrol/last activity, or add additive admin payload |
| Q-06 | `[assumption]` | Rejected outbox reason persistence | Verify local outbox already stores rejection reason/entity; add only if absent |
| Q-07 | `[question]` | Overview refresh cadence | Decide polling/refresh expectation before implying live status; keep 15s polling consistent with incident list if adopted |
| Q-08 | `[assumption]` | Sync rejection visibility for supervisors | Only add supervisor attention if server can observe rejected items; do not claim visibility of device-only state |
| Q-09 | `[question]` | "Diproses" filter definition | Preferred: `verified` + `in_progress`; alternative: rename tab to exact statuses. Confirm with supervisors/guards |
| Q-10 | `[assumption]` | Route edit lock message coverage | Verify current ScheduleAdmin translates `ASSIGNMENT_ROUTES_LOCKED` and active-work errors; if not, include in Phase 2 dashboard copy work |

### 19.4 Audit compliance and closing note

`[source]` This audit was read-only. It created only `SEC_PAT_WORKFLOW_UX_AUDIT.md` in the project root; no application source, schema, migrations, dependencies, or existing uncommitted work were modified, moved, deleted, or reverted. All recommendations build on the actual implementation inspected in this repository, preserve the fixed business rules, and separate evidence (`source`, `automated`, `manual`) from assumptions and open questions to validate before implementation.

**Recommended immediate next action:** approve Release slice 1 (incident status + acknowledgement contract + recipient-aware urgent inbox) and answer Q-01/Q-09 so implementation can begin with verified tests and no schema rollback.

