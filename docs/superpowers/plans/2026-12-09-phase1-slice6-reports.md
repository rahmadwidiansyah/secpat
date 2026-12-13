# Phase 1 Slice 6 — Operations Report Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close gap 3: a supervisor can filter an operations recap by date/grouping/building/route/guard, read summary and per-period/guard/route tables, and export exactly that filtered data as CSV.

**Architecture:** A supervisor-only `GET /admin/reports/operations` validates filters and delegates to `OperationsReportService`, which loads the filtered sets once and computes every metric in PHP so the JSON summary, breakdowns, and CSV cannot drift. The dashboard calls the same endpoint (JSON for tables, `format=csv` blob for download).

**Tech Stack:** Laravel 12 + PostgreSQL, Vue 3 + TypeScript + Vite, Vitest, Playwright (E2E deferred until the isolated environment runs).

**Spec:** `docs/superpowers/specs/2026-12-09-phase1-gap-closure-design.md` (§8.7, §9.10, §12.1–12.3)

## Global Constraints

- No migration; read-only report queries.
- Admin route behind `role:supervisor`; guard gets 403.
- `from` and `to` are required; `to >= from`; invalid range is 422.
- CSV uses exactly the same filters as the JSON that the supervisor sees.
- Rates are one decimal, `0` when the denominator is zero; never divide by zero.
- Missing dimensions are empty, not invented: no fake guard/route/category rows.
- Do not touch `security_patrol`; feature tests use `security_patrol_test`.
- Do not commit; the working tree contains earlier slices.
- CSV cells are escaped (comma, quote, newline) and never interpolate raw HTML.

## Review Focus

- A range with no sessions yields `completion_rate: 0` and `checkpoint_visit_rate: 0`, not `NaN` or `null`.
- An incident with `resolved_at = null` contributes neither to `resolved_incidents` nor to the average resolution.
- `building_id` filters sessions through the snapshot building name and incidents through `incidents.building_id`; the two are not conflated.
- A guard/route filter on schedules and assignments goes through `schedule_assignments`, so a schedule with no matching assignment is excluded.
- CSV header order matches the spec exactly, and every row has the same column count.

---

### Task 1: Report service and endpoint (backend)

**Files:**
- Create: `apps/server/app/Services/Admin/OperationsReportService.php`
- Create: `apps/server/app/Http/Controllers/Api/V1/Admin/OperationsReportController.php`
- Modify: `apps/server/routes/api.php` (supervisor group)
- Test: `apps/server/tests/Feature/Admin/ReportsTest.php` (create)

**Interfaces:**
- Produces: `GET /api/v1/admin/reports/operations?from&to&group_by&building_id&route_id&guard_user_id&format`
- Produces: `OperationsReportService::build(array $filters): array` with keys `range`, `summary`, `by_period`, `by_guard`, `by_route`, `incidents_by_category`, `incidents_by_priority`.
- Produces: `OperationsReportService::toCsv(array $report): string`.

- [ ] **Step 1: Write the failing test**

Extend `Tests\Feature\Mobile\MobileTestCase`. Fixture: guard + assignment + duty + started patrol session; mark its checkpoint `visited`; one sequence-violation event; one incident resolved with `resolved_at`. Then:

```php
$this->withToken($supervisorToken)
    ->getJson('/api/v1/admin/reports/operations?from='.$from.'&to='.$to)
    ->assertOk()
    ->assertJsonPath('data.summary.schedules', 1)
    ->assertJsonPath('data.summary.assignments', 1)
    ->assertJsonPath('data.summary.patrol_sessions', 1)
    ->assertJsonPath('data.summary.completed_sessions', 0)
    ->assertJsonPath('data.summary.completion_rate', 0)
    ->assertJsonPath('data.summary.checkpoints_expected', 1)
    ->assertJsonPath('data.summary.checkpoints_visited', 1)
    ->assertJsonPath('data.summary.checkpoint_visit_rate', 100)
    ->assertJsonPath('data.summary.sequence_violations', 1)
    ->assertJsonPath('data.summary.incidents', 1)
    ->assertJsonPath('data.summary.resolved_incidents', 1);
```

Also: filter by `guard_user_id` keeps the counts, a random guard yields zeros; `to` before `from` is 422; `format=csv` returns `text/csv`, a filename header, the exact column header, and a first row starting `summary,,`.

- [ ] **Step 2: Run test to verify it fails**

Run: `php artisan test tests/Feature/Admin/ReportsTest.php`
Expected: FAIL 404 because the route does not exist.

- [ ] **Step 3: Implement the service and controller**

- Load once: filtered sessions (`withCount` sequence violations, `sessionCheckpoints:id,patrol_session_id,status`), filtered incidents (`patrolSession:id,route_id`, `category:id,name`, `priority:id,code`), filtered schedules, filtered assignments with `schedule:id,duty_date`.
- `metrics()` computes: schedules, assignments, patrol_sessions, completed_sessions, completion_rate, checkpoints_expected/visited/skipped/exception, checkpoint_visit_rate, sequence_violations, incidents, resolved_incidents, avg_resolution_minutes.
- Summary = metrics over everything. `by_period` groups the four sets by day/week/month key. `by_guard` groups sessions by guard, incidents by reporter, assignments by guard. `by_route` groups sessions by route, incidents by their session route, assignments by route.
- CSV header exactly: `section,period,guard,route,schedules,assignments,patrol_sessions,completed_sessions,completion_rate,checkpoints_expected,checkpoints_visited,checkpoint_visit_rate,sequence_violations,incidents,resolved_incidents,avg_resolution_minutes`; rows `summary`, then each `period`, `guard`, `route`; empty cells for irrelevant dimensions; escape comma/quote/newline.
- Controller validates `from` required date, `to` required date `after_or_equal:from`, `group_by` in day/week/month, UUID filters, `format` in json/csv. CSV header `Content-Disposition: attachment; filename="operations-YYYYMMDD-YYYYMMDD.csv"`.

Register `Route::get('reports/operations', [OperationsReportController::class, 'index']);` in the supervisor group.

- [ ] **Step 4: Run tests**

Run: `php artisan test tests/Feature/Admin/ReportsTest.php && php artisan test`
Expected: PASS.

---

### Task 2: Reports page with CSV export (frontend)

**Files:**
- Create: `apps/dashboard/src/api/reports.ts`
- Create: `apps/dashboard/src/pages/admin/ReportsPage.vue`
- Modify: `apps/dashboard/src/router/index.ts` (`/admin/reports`)
- Modify: `apps/dashboard/src/layouts/AppShell.vue` (nav **Laporan** above Audit)
- Test: `apps/dashboard/tests/unit/reports.spec.ts` (create)

**Interfaces:**
- Consumes: the Task 1 JSON/CSV contract.
- Produces: `getOperationsReport(params)`, `downloadOperationsCsv(params): Promise<Blob>`, and typed `OperationsReport`.

- [ ] **Step 1: Write the failing contract test**

```ts
for (const token of ['Ekspor CSV', 'responseType', 'completion_rate', 'by_period', 'by_guard', 'by_route', 'incidents_by_category', 'from', 'to', 'group_by']) expect(page).toContain(token);
expect(apiModule).toContain('/admin/reports/operations');
expect(apiModule).toContain('blob');
expect(router).toContain('admin/reports');
expect(shell).toContain('to="/admin/reports"');
```

- [ ] **Step 2: Run test to verify it fails**

Run: `npm test -- tests/unit/reports.spec.ts`
Expected: FAIL because the page and module do not exist.

- [ ] **Step 3: Implement**

- `reports.ts`: report types and the two functions (`responseType: 'blob'` for CSV).
- `ReportsPage.vue`: filters `from`/`to` default first day of month → today, `group_by`, building/route/guard UUID inputs, **Terapkan**; summary cards; tables per period/guard/route; incident breakdown; **Ekspor CSV** creates an object URL from the blob and clicks a temporary anchor; loading/empty/error states; server 422 messages shown.
- Router + sidebar entry.

- [ ] **Step 4: Run tests and build**

Run: `npm test && npm run build`
Expected: PASS, build exit 0.

---

### Task 3: E2E and acceptance matrix (deferred until the isolated environment runs)

**Files:** `apps/dashboard/tests/e2e/phase1-api-smoke.sh`, `apps/dashboard/tests/e2e/phase1-browser.mjs`, `docs/implementation/PHASE0_PHASE1_ACCEPTANCE_MATRIX.md`

- [ ] Smoke: report JSON 200 with every summary key; CSV 200 with the exact header; invalid range 422.
- [ ] Browser: open Laporan, filter, export CSV (download event, header check).
- [ ] Run only against `security_patrol_e2e`; update Web06-1 in the matrix only with browser evidence.

## Completion Verification

- [ ] `php artisan test`
- [ ] `npm test`
- [ ] `npm run build`
- [ ] E2E smoke + browser (deferred; never against `security_patrol`)
