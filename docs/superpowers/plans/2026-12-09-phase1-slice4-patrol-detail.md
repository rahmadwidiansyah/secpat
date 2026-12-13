# Phase 1 Slice 4 — Patrol Session Detail Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close gap 2: a supervisor can open one patrol session and inspect its checkpoints, checklist results, device-vs-server timeline, photo evidence, and face verification outcome.

**Architecture:** Enrich the existing admin `GET /admin/patrol-sessions` list (filters + names) and add `GET /admin/patrol-sessions/{patrolSession}` on the same controller. The detail reuses snapshot columns on `patrol_session_checkpoints` and eager-loads events/media/checklist/face verification. The dashboard adds one detail page linked from the monitor list.

**Tech Stack:** Laravel 12 + PostgreSQL, Vue 3 + TypeScript + Vite, Vitest, Playwright (E2E deferred until the isolated environment runs).

**Spec:** `docs/superpowers/specs/2026-12-09-phase1-gap-closure-design.md` (§8.2, §8.5, §9.3, §12.1–12.3)

## Global Constraints

- No migration and no new table; only relations, eager loads, and one admin route.
- Admin routes stay behind `role:supervisor`; a guard token must get 403.
- Never expose binary media, storage keys, embeddings, templates, landmarks, or `similarity_score`.
- Media JSON is metadata + computed `download_path` only.
- Do not touch `security_patrol`; feature tests use `security_patrol_test`.
- Do not commit; the working tree already contains earlier slices.
- Dashboard keeps `LoadingState`, `ErrorState`, `EmptyState`, `.table-wrap`, and 390px responsive behavior.

## Review Focus

- A session whose checkpoint was renamed or deleted still shows the snapshot code/name from `patrol_session_checkpoints`.
- A checkpoint with no checklist results renders an empty list, not a fabricated `pass`.
- Events are ordered by `occurred_at_device`, then `received_at_server`; a null device time must not jump the order unpredictably.
- A face verification with `review_status = pending` is visually flagged, while `similarity_score` never appears in the JSON.
- An unstored media asset produces no download link; the timeline still shows the event.

---

### Task 1: Media payload helper and patrol relations

**Files:**
- Modify: `apps/server/app/Models/MediaAsset.php`
- Modify: `apps/server/app/Models/PatrolSessionCheckpoint.php`
- Modify: `apps/server/app/Models/PatrolEvent.php`
- Modify: `apps/server/app/Models/PatrolSession.php`
- Modify: `apps/server/app/Services/Mobile/IncidentService.php`

**Interfaces:**
- Produces: `MediaAsset::forApiPayload(): self` → hides `storage_disk`/`storage_key`, appends `download_path`.
- Produces: `PatrolSessionCheckpoint::checklistResults(): HasMany<PatrolChecklistResult>`
- Produces: `PatrolEvent::media(): HasMany<PatrolEventMedia>` and `PatrolEvent::faceVerification(): HasOne<FaceVerification>`
- Produces: `PatrolSession::faceVerifications(): HasMany<FaceVerification>`

- [ ] **Step 1: Refactor the incident media serialization to the helper without changing behavior**

Replace the inline `makeHidden(...)->append(...)` in `IncidentService::show()` with `forApiPayload()`. Run `php artisan test tests/Feature/Admin/IncidentDetailTest.php`; expected PASS (existing assertions pin behavior).

- [ ] **Step 2: Add the patrol relations**

```php
// PatrolSessionCheckpoint
public function checklistResults(): HasMany
{
    return $this->hasMany(PatrolChecklistResult::class, 'session_checkpoint_id');
}

// PatrolEvent
public function media(): HasMany
{
    return $this->hasMany(PatrolEventMedia::class);
}

public function faceVerification(): HasOne
{
    return $this->hasOne(FaceVerification::class, 'patrol_event_id');
}

// PatrolSession
public function faceVerifications(): HasMany
{
    return $this->hasMany(FaceVerification::class);
}
```

- [ ] **Step 3: Verify the server suite still passes**

Run: `php artisan test`
Expected: PASS, no new failures.

---

### Task 2: Admin list filters and session detail endpoint (backend)

**Files:**
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/PatrolSessionController.php`
- Modify: `apps/server/routes/api.php:117` (add the `show` route next to `index`)
- Test: `apps/server/tests/Feature/Admin/PatrolSessionDetailTest.php` (create)

**Interfaces:**
- Consumes: relations from Task 1 and `MediaAsset::forApiPayload()`.
- Produces: `GET /api/v1/admin/patrol-sessions?from&to&status&guard_user_id&route_id&per_page` rows with `guard` and `route` objects.
- Produces: `GET /api/v1/admin/patrol-sessions/{id}` with `checkpoints[].checklist_results`, `events[]` (device/server times, GPS, validation, media, face_verification), and `face_verifications[]`.

- [ ] **Step 1: Write the failing detail test**

In `PatrolSessionDetailTest` (extends `ApiTestCase`), create one `PatrolSession` with one `PatrolSessionCheckpoint` (planned_order 1, snapshot code/name), one `PatrolChecklistResult` (`item_key_snapshot`, `label_snapshot`, `result`), one `PatrolEvent` with `occurred_at_device`, `received_at_server`, GPS, and one `PatrolEventMedia` backed by a stored `MediaAsset`, plus one `FaceVerification` with `review_status = pending`. Then:

```php
$this->withToken($supervisorToken)
    ->getJson("/api/v1/admin/patrol-sessions/{$session->id}")
    ->assertOk()
    ->assertJsonPath('data.checkpoints.0.code', 'CP-SNAP')
    ->assertJsonPath('data.checkpoints.0.checklist_results.0.result', 'pass')
    ->assertJsonPath('data.events.0.occurred_at_device', '2026-12-09T01:00:00Z')
    ->assertJsonPath('data.events.0.received_at_server', '2026-12-09T01:05:00Z')
    ->assertJsonPath('data.events.0.media.0.download_path', "/api/v1/evidences/{$media->id}/download")
    ->assertJsonPath('data.events.0.face_verification.review_status', 'pending')
    ->assertJsonMissingPath('data.events.0.face_verification.similarity_score')
    ->assertJsonPath('data.face_verifications.0.review_status', 'pending');
```

Also add: `test_guard_cannot_open_admin_patrol_detail` → guard token → 403, and `test_list_filters_by_guard_and_route` → two sessions, filter by `guard_user_id`, assert only the matching id.

- [ ] **Step 2: Run test to verify it fails**

Run: `php artisan test tests/Feature/Admin/PatrolSessionDetailTest.php`
Expected: FAIL 404 for the detail route (and no `guard`/`route` relations on the list).

- [ ] **Step 3: Implement index filters and show**

`index(Request $request)` validates `from`, `to` (date), `status` (string max 30), `guard_user_id`, `route_id` (uuid), `per_page` (1–100, default 50). Query:

```php
PatrolSession::query()
    ->with(['guardUser:id,name,username', 'route:id,code,name'])
    ->when($data['from'] ?? null, fn ($q, $from) => $q->whereDate('started_at_server', '>=', $from))
    ->when($data['to'] ?? null, fn ($q, $to) => $q->whereDate('started_at_server', '<=', $to))
    ->when($data['status'] ?? null, fn ($q, $status) => $q->where('status', $status))
    ->when($data['guard_user_id'] ?? null, fn ($q, $id) => $q->where('guard_user_id', $id))
    ->when($data['route_id'] ?? null, fn ($q, $id) => $q->where('route_id', $id))
    ->orderByDesc('started_at_server')
    ->paginate($data['per_page'] ?? 50)
```

Return each row with `guard` and `route` keys mapped from the relations (setRelation, same pattern as the incident media transform). `show(PatrolSession $patrolSession)` eager loads:

```php
$patrolSession->load([
    'guardUser:id,name,username',
    'route:id,code,name',
    'sessionCheckpoints.checklistResults',
    'events' => fn ($q) => $q->orderBy('occurred_at_device')->orderBy('received_at_server')->limit(500),
    'events.media.mediaAsset',
    'events.faceVerification',
    'faceVerifications',
]);
```

Transform each event media to `media` with `forApiPayload()`, and select only face-verification fields allowed by the spec (`id`, `result`, `liveness_result`, `model_version`, `review_status`, `review_note`, `performed_at_device`, `patrol_event_id`) — never `similarity_score`.

- [ ] **Step 4: Run the detail tests**

Run: `php artisan test tests/Feature/Admin/PatrolSessionDetailTest.php`
Expected: PASS.

---

### Task 3: Dashboard API client, monitor filters, and detail page (frontend)

**Files:**
- Create: `apps/dashboard/src/api/patrol.ts`
- Create: `apps/dashboard/src/pages/admin/PatrolDetailPage.vue`
- Modify: `apps/dashboard/src/router.ts` (or the router file in use) and `apps/dashboard/src/layouts/AppShell.vue` if a nav entry is needed
- Modify: `apps/dashboard/src/pages/admin/PatrolMonitorPage.vue`
- Test: `apps/dashboard/tests/unit/patrol-detail.spec.ts` (create)

**Interfaces:**
- Consumes: admin list/detail payloads from Task 2.
- Produces: `listPatrolSessions(params)`, `getPatrolSession(id)`, and typed detail interfaces.

- [ ] **Step 1: Write the failing contract test**

```ts
const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/PatrolDetailPage.vue'), 'utf8');

it('shows checkpoints, checklist, timeline, media, and face review state', () => {
  for (const token of ['checkpoints', 'checklist_results', 'occurred_at_device', 'received_at_server', 'download_path', 'face_verification', 'review_status', 'Perlu review']) {
    expect(page).toContain(token);
  }
  expect(page).not.toContain('similarity_score');
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `npm test -- tests/unit/patrol-detail.spec.ts`
Expected: FAIL because the page does not exist.

- [ ] **Step 3: Implement the API client, page, routing, and monitor link**

- `patrol.ts`: `PatrolSessionRow`, `PatrolDetail`, `PatrolEvent`, `PatrolMedia`, `PatrolChecklistResult`, `PatrolFaceVerification`; `listPatrolSessions(params: { from?: string; to?: string; status?: string; guard_user_id?: string; route_id?: string })`; `getPatrolSession(id)`.
- `PatrolDetailPage.vue`: load on mount with `LoadingState`/`ErrorState`; header guard/route/status/times/sequence mode/summary; checkpoint table (order, snapshot code/name, zone/building, status, visited, checklist result rows); event timeline (device vs server time, type, validation status/reason, GPS, media thumbnail + download link); face verification section with a `Perlu review` badge when `review_status` is `pending`; empty states.
- Router: add `/admin/patrol/:id` with the same supervisor guard as other admin routes.
- `PatrolMonitorPage.vue`: add filter inputs (date range, status, guard id, route id) and make each row link to the detail page.

- [ ] **Step 4: Run tests and build**

Run: `npm test && npm run build`
Expected: PASS, build exit 0.

---

### Task 4: E2E and acceptance matrix (deferred until the isolated environment runs)

**Files:**
- Modify: `apps/dashboard/tests/e2e/phase1-api-smoke.sh`
- Modify: `apps/dashboard/tests/e2e/phase1-browser.mjs`
- Modify: `docs/implementation/PHASE0_PHASE1_ACCEPTANCE_MATRIX.md`

- [ ] Smoke: create a patrol session with a scanned checkpoint, checklist result, photo, and a `manual_review` face verification; then `GET /admin/patrol-sessions/{id}` as supervisor asserts each section.
- [ ] Browser: open the monitor list, filter, open the detail, assert checklist, timeline device/server times, media link, and the review badge.
- [ ] Run only against `security_patrol_e2e` (API 8001, dashboard 5174).
- [ ] Update Web04-1..3 in the matrix to PASS only after the browser run leaves evidence; otherwise record the blocker.

## Completion Verification

- [ ] `php artisan test`
- [ ] `npm test`
- [ ] `npm run build`
- [ ] E2E smoke + browser (deferred; never against `security_patrol`)
