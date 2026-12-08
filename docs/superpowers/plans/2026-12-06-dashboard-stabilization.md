# Dashboard Stabilization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stabilize the Vue supervisor dashboard for truthful workflows, mobile usability, consistent errors, and verified tests without implementing FCM or LiteRT.

**Architecture:** Keep Vue 3 + TypeScript + Vite + Vitest and existing Laravel APIs. Add focused dashboard tests before production changes, then update CSS, page workflows, safe API mapping, documentation, and the progress ledger. Do not introduce a UI library or production mutation.

**Tech Stack:** Vue 3, TypeScript, Vite, Vue Router, Axios, Vitest, Laravel 13, PostgreSQL, Flutter.

**Spec:** `docs/superpowers/specs/2026-12-06-dashboard-stabilization-design.md`

## Global Constraints

- FCM and LiteRT remain deferred.
- No fake data, no secrets in UI, no production mutation.
- Supervisor-only admin mutations remain enforced by backend.
- No `localStorage` token storage.
- Keep Sanctum session flow and `/api/v1` contract.
- UI copy edited in this slice must not add em dash characters.
- Every data view keeps loading, empty, and error states.
- Every mutation displays success or safe backend error feedback.
- Do not claim visual PASS without browser evidence.
- Use M3 Expressive as an inspired token direction, not as a full compliance claim.

## Review Focus

- Mobile table and nav must not create horizontal overflow; test CSS/source invariants and build.
- A failed admin mutation must show a safe error instead of an unhandled promise; test action helpers and rendered error state.
- Document navigation must not show incidents under a document label; test route/endpoint mapping.
- QR note must not appear as a saved field when backend ignores it; test request payload.
- ConfirmDialog must restore focus and trap Tab; add component tests.

---

### Task 1: Dashboard test harness and API behavior tests

**Files:**
- Create: `apps/dashboard/tests/unit/admin-workflows.spec.ts`
- Create: `apps/dashboard/tests/unit/confirm-dialog.spec.ts`
- Modify: `apps/dashboard/tests/unit/api.spec.ts`

**Interfaces:**
- Tests use existing `admin`, `incidents`, and Vue component exports without changing backend contracts.

- [ ] **Step 1: Write failing tests**
  - Assert `publishSchedule` sends `POST` with no body.
  - Assert `resetGuardPassword` sends only `password` and `password_confirmation`.
  - Assert `changePriority` sends `priority_id` and `reason`.
  - Assert QR issue payload excludes unsupported `note`.
  - Assert ConfirmDialog moves focus to confirm, closes on Escape, traps Tab, and restores focus.

- [ ] **Step 2: Run focused tests and verify expected failures**

Run: `npm test -- tests/unit/admin-workflows.spec.ts tests/unit/confirm-dialog.spec.ts`

Expected: FAIL because the new assertions and component behavior are not covered or do not yet pass.

- [ ] **Step 3: Keep test fixtures minimal and avoid production changes**

- [ ] **Step 4: Run existing dashboard tests**

Run: `npm test`

Expected: Existing tests remain green or expose only the new intended failures.

---

### Task 2: Fix admin workflow feedback and truthful controls

**Files:**
- Modify: `apps/dashboard/src/pages/admin/QrCodeAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/FaceVerificationReviewPage.vue`
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue`
- Modify: `apps/dashboard/src/pages/admin/GuardAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/AssignmentAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`
- Modify: `apps/dashboard/src/components/state/ConfirmDialog.vue`
- Test: `apps/dashboard/tests/unit/admin-workflows.spec.ts`, `apps/dashboard/tests/unit/confirm-dialog.spec.ts`

**Interfaces:**
- Mutations expose safe `message` and `error` refs in the rendered page.
- ConfirmDialog retains `open`, `confirm`, and `update:open` events.

- [ ] **Step 1: Implement the minimum code for failing workflow tests**
  - Catch each mutation error and render `response.data.message` or a safe fallback.
  - Add success feedback after QR issue/revoke, face review, assignment, action, PDF, reject, reset, and publish.
  - Clear sensitive password refs after reset and never echo their values.
  - Make ConfirmDialog focus behavior run both on open transitions and initial open state.
  - Keep destructive actions explicitly confirmed.

- [ ] **Step 2: Run focused tests and verify green**

Run: `npm test -- tests/unit/admin-workflows.spec.ts tests/unit/confirm-dialog.spec.ts`

Expected: PASS.

- [ ] **Step 3: Run dashboard suite**

Run: `npm test`

Expected: All tests pass.

---

### Task 3: Correct documents, monitors, reporter data, active navigation, and QR contract

**Files:**
- Modify: `apps/dashboard/src/pages/admin/DocumentAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/DutyMonitorPage.vue`
- Modify: `apps/dashboard/src/pages/admin/PatrolMonitorPage.vue`
- Modify: `apps/dashboard/src/layouts/AppShell.vue`
- Modify: `apps/dashboard/src/pages/admin/QrCodeAdmin.vue`
- Modify: `apps/server/app/Services/Mobile/IncidentService.php`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/QrCodeController.php` only if a supported field is added, otherwise remove UI note field
- Test: `apps/server/tests/Feature/Admin/DutyPatrolIncidentListTest.php`, `apps/dashboard/tests/unit/admin-workflows.spec.ts`

**Interfaces:**
- Incident list includes safe reporter identity fields needed by existing dashboard rendering.
- QR issue request contains only backend-supported fields.
- Document nav either uses a real document endpoint or is removed until one exists.

- [ ] **Step 1: Add failing backend assertion for reporter relation**

Run the focused backend test after adding the assertion.

Expected: FAIL because `IncidentService::list` does not eager-load reporter.

- [ ] **Step 2: Implement reporter eager-loading and rerun focused backend test**

Expected: PASS.

- [ ] **Step 3: Remove the misleading Document route or replace it with a real document listing**

Use the smallest truthful change. Do not map `/incidents` to a page titled Dokumen.

- [ ] **Step 4: Remove stale monitor copy and use shared loading, empty, and error components**

- [ ] **Step 5: Apply active class to Vue Router links and remove unsupported QR note field**

- [ ] **Step 6: Run focused and full tests**

Run: `php artisan test --compact` and `npm test`.

Expected: PASS.

---

### Task 4: Responsive and M3-inspired token cleanup

**Files:**
- Create: `apps/dashboard/DESIGN.md`
- Modify: `apps/dashboard/src/styles.css`
- Modify: `apps/dashboard/index.html` only if copy needs em dash removal
- Modify: `apps/mobile/lib/poc_home.dart` and affected POC screen copy only where the slice changes existing UI text
- Test: source checks and dashboard build

**Interfaces:**
- CSS semantic variables cover surface, text, primary, outline, spacing, and radius.
- Existing class names continue to work.

- [ ] **Step 1: Write source-level checks or test assertions for responsive invariants**
  - Interactive controls have minimum 44px target where practical.
  - Tables have an explicit responsive containment strategy.
  - Router active state has visible styling.
  - No edited UI text contains em dash.

- [ ] **Step 2: Run checks and verify the new assertions fail**

- [ ] **Step 3: Add `DESIGN.md` with direction and dials**

Direction: supervisor operations, calm utilitarian M3-inspired; ENERGY 1 / RHYTHM 1 / MOTION 1.

- [ ] **Step 4: Add semantic CSS variables and responsive rules**
  - Keep surface hierarchy calm.
  - Set interactive minimum height to 44px.
  - Add mobile/tablet reflow for workspace, tables, forms, action groups, and nav.
  - Add safe `overflow-x: auto` only to table wrappers.
  - Preserve visible focus and reduced-motion rules.
  - Use M3 radius values only where they clarify hierarchy; record local spacing choices in `DESIGN.md`.

- [ ] **Step 5: Run source checks and build**

Run: `npm run build`.

Expected: PASS.

---

### Task 5: Update plan ledger and verify whole project

**Files:**
- Create: `.superpowers/sdd/2026-12-06-dashboard-stabilization/progress.md`
- Modify: `docs/superpowers/plans/2026-12-06-dashboard-stabilization.md`
- Modify: `docs/superpowers/plans/2026-12-06-vue-dashboard-small-follow-up-slice.md` only to record completed items if appropriate

- [ ] **Step 1: Record task evidence and deferred work**

Include exact commands, counts, FCM deferred, LiteRT deferred, and visual verification status.

- [ ] **Step 2: Mark plan checkboxes only for verified work**

- [ ] **Step 3: Run full verification**

Run:

```bash
cd apps/server && php artisan test --compact
cd apps/server && ./vendor/bin/pint --test
cd apps/dashboard && npm test
cd apps/dashboard && npm run build
cd apps/mobile && flutter test
cd apps/mobile && flutter analyze
```

Expected: all commands pass. PHP startup extension warnings remain an environment note if present.

- [ ] **Step 4: Run final source checks**

Check no new `console.log`, no `localStorage`, no secret fields in dashboard responses, and no em dash in edited dashboard copy.

- [ ] **Step 5: Report remaining risks**

Do not claim Full Phase 1, visual PASS, FCM completion, or LiteRT completion without corresponding evidence.
