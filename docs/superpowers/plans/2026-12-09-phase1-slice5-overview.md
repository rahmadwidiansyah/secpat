# Phase 1 Slice 5 — Overview Dashboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close gap 1: a supervisor lands on a single overview page that auto-refreshes duty, today's patrol progress, URGENT acknowledgement, and attention counters.

**Architecture:** One aggregate admin endpoint (`GET /admin/overview`) computes every counter in a request; the dashboard consumes it with TanStack Query `refetchInterval: 30000` so polling is cache-consistent and cleaned up automatically. No WebSocket, no migration.

**Tech Stack:** Laravel 12 + PostgreSQL, Vue 3 + TypeScript + Vite + TanStack Vue Query, Vitest, Playwright (E2E deferred until the isolated environment runs).

**Spec:** `docs/superpowers/specs/2026-12-09-phase1-gap-closure-design.md` (§8.3, §9.1–9.2, §12.1–12.3)

## Global Constraints

- No migration; read-only aggregate queries.
- Admin route behind `role:supervisor`; guard gets 403.
- Never fill missing numbers with fake defaults: absent data is `0`/`[]` from the server, never invented in the UI.
- Do not touch `security_patrol`; feature tests use `security_patrol_test`.
- Do not commit; the working tree contains earlier slices.
- Polling uses `useQuery` with cleanup, not a raw `setInterval`.
- 390px: card grid becomes one column; tables stay inside `.table-wrap`.

## Review Focus

- An incident that is URGENT but has no recipients shows `0/0`, not a hidden row or a fake recipient.
- A recipient who acknowledged appears in the ack count; a null ack does not.
- A device that is `revoked` is not also counted as `stale`, and a `pending` device is not counted as active.
- Duty sessions that ended (`completed`/`exception`) never appear on duty.
- Polling stops when the tab is hidden (`refetchIntervalInBackground: false`) and does not stack intervals after navigation.

---

### Task 1: Overview aggregate endpoint (backend)

**Files:**
- Create: `apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php`
- Modify: `apps/server/routes/api.php` (supervisor group)
- Test: `apps/server/tests/Feature/Admin/OverviewTest.php` (create)

**Interfaces:**
- Produces: `GET /api/v1/admin/overview` → `{data: {generated_at, on_duty[], patrol_today{...}, urgent{...}, review_queue_count, device_alerts{...}}}` exactly as spec §8.3.

- [ ] **Step 1: Write the failing test**

Extend `Tests\Feature\Mobile\MobileTestCase` (reuse `guardWithDevice`, `publishedAssignment`, duty/patrol start). Fixture: one guard on duty with a started patrol, one on-duty recipient guard, one urgent incident acknowledged by that recipient, one pending `FaceVerification` for the patrol session, plus one `pending`, one `revoked`, and one stale `active` device. Assert:

```php
$this->withToken($supervisorToken)->getJson('/api/v1/admin/overview')
    ->assertOk()
    ->assertJsonPath('data.on_duty.0.guard_name', $guard->name)
    ->assertJsonPath('data.patrol_today.total', 1)
    ->assertJsonPath('data.patrol_today.in_progress', 1)
    ->assertJsonPath('data.patrol_today.review_required', 1)
    ->assertJsonPath('data.urgent.active_count', 1)
    ->assertJsonPath('data.urgent.unacknowledged_count', 0)
    ->assertJsonPath('data.urgent.incidents.0.recipients_total', 1)
    ->assertJsonPath('data.urgent.incidents.0.recipients_acknowledged', 1)
    ->assertJsonPath('data.review_queue_count', 1)
    ->assertJsonPath('data.device_alerts.pending', 1)
    ->assertJsonPath('data.device_alerts.revoked', 1)
    ->assertJsonPath('data.device_alerts.stale', 1);
```

Second test: a supervisor with no data gets `on_duty: []`, all counters `0`, `urgent.incidents: []`. Third: guard token → 403.

- [ ] **Step 2: Run test to verify it fails**

Run: `php artisan test tests/Feature/Admin/OverviewTest.php`
Expected: FAIL 404 because the route does not exist.

- [ ] **Step 3: Implement `OverviewController@index`**

- `on_duty`: `DutySession::where('status','active')->with(['guardUser:id,name,username','assignment:id,route_id'])->orderByDesc('check_in_server_at')->limit(20)`.
- `patrol_today`: `PatrolSession::where('started_at_server','>=', today)->with(['guardUser:id,name','route:id,name'])`; count by status; sessions max 10.
- `urgent`: `Incident::whereIn('status',['submitted','verified','in_progress'])->whereHas('priority', fn($q)=>$q->where('broadcast_to_on_duty',true))` with `withCount(['recipients','recipients as recipients_acknowledged_count' => fn($q)=>$q->whereNotNull('acknowledged_at')])`; `unacknowledged_count` = incidents with at least one null-ack recipient.
- `review_queue_count`: `FaceVerification::where('review_status','pending')->count()`.
- `patrol_today.review_required`: pending verifications whose `patrolSession.started_at_server >= today`.
- `device_alerts`: pending / revoked / active with `last_seen_at < now()-24h`.
- `generated_at`: `now()->toIso8601ZuluString()`.

Register `Route::get('overview', [OverviewController::class, 'index']);` in the supervisor group.

- [ ] **Step 4: Run tests**

Run: `php artisan test tests/Feature/Admin/OverviewTest.php && php artisan test`
Expected: PASS.

---

### Task 2: Overview page with polling (frontend)

**Files:**
- Create: `apps/dashboard/src/api/overview.ts`
- Create: `apps/dashboard/src/pages/OverviewPage.vue`
- Modify: `apps/dashboard/src/router/index.ts` (`/overview`, `/` redirect)
- Modify: `apps/dashboard/src/layouts/AppShell.vue` (nav entry)
- Modify: `apps/dashboard/src/pages/LoginPage.vue` (redirect after login)
- Test: `apps/dashboard/tests/unit/overview.spec.ts` (create)

**Interfaces:**
- Consumes: the Task 1 payload.
- Produces: `getOverview(): Promise<Overview>` and the `/overview` route.

- [ ] **Step 1: Write the failing contract test**

Read `OverviewPage.vue`, `api/overview.ts`, `router/index.ts`, `AppShell.vue`, `LoginPage.vue` and assert:

```ts
for (const token of ['useQuery', 'refetchInterval: 30000', 'refetchIntervalInBackground: false', 'staleTime: 10000', 'on_duty', 'patrol_today', 'urgent', 'device_alerts', 'review_queue_count', 'Muat ulang']) {
  expect(page).toContain(token);
}
expect(apiModule).toContain('/admin/overview');
expect(router).toContain("redirect: '/overview'");
expect(shell).toContain('to="/overview"');
expect(login).toContain("router.push('/overview')");
```

- [ ] **Step 2: Run test to verify it fails**

Run: `npm test -- tests/unit/overview.spec.ts`
Expected: FAIL because the page and module do not exist.

- [ ] **Step 3: Implement**

- `overview.ts`: the full `Overview` type from spec §8.3 and `getOverview` unwrapping `data.data`.
- `OverviewPage.vue`: `useQuery({ queryKey: ['overview'], queryFn: getOverview, refetchInterval: 30000, refetchIntervalInBackground: false, staleTime: 10000 })`; header with `generated_at` and **Muat ulang** (`refetch`); four sections (On duty, Patroli hari ini, URGENT with `ack/total`, Perlu perhatian); `LoadingState`/`ErrorState`/`EmptyState`; no fabricated numbers.
- Router: add `{ path: 'overview', component: OverviewPage }` and change the root redirect to `/overview`.
- `AppShell.vue`: add **Overview** as the first nav item.
- `LoginPage.vue`: push `/overview` after login.

- [ ] **Step 4: Run tests and build**

Run: `npm test && npm run build`
Expected: PASS, build exit 0.

---

### Task 3: E2E and acceptance matrix (deferred until the isolated environment runs)

**Files:** `apps/dashboard/tests/e2e/phase1-api-smoke.sh`, `apps/dashboard/tests/e2e/phase1-browser.mjs`, `docs/implementation/PHASE0_PHASE1_ACCEPTANCE_MATRIX.md`

- [ ] Smoke: `GET /admin/overview` returns the documented keys and non-negative counters.
- [ ] Browser: login lands on `/overview`, cards render, manual reload works, and no stacked interval appears after navigating away and back.
- [ ] Run only against `security_patrol_e2e`; update Web01-3 in the matrix only with browser evidence.

## Completion Verification

- [ ] `php artisan test`
- [ ] `npm test`
- [ ] `npm run build`
- [ ] E2E smoke + browser (deferred; never against `security_patrol`)
