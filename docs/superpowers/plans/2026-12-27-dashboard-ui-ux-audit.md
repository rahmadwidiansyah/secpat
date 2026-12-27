# Dashboard Web UI/UX Audit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Improve dashboard accessibility, human-readable identity display, and high-cost operational flows without changing backend contracts or mobile code.

**Architecture:** First harden shared shell and dialog behavior, then add pure display helpers for identity/status labels and apply them to incidents. Finally improve shared admin CRUD plus map/overview semantics and document every route. Keep changes local to `apps/dashboard` and avoid new dependencies.

**Tech Stack:** Vue 3, TypeScript, Vue Router, Vitest, Vite, `@vue/test-utils`.

**Spec:** `docs/superpowers/specs/2026-12-27-dashboard-ui-ux-audit-design.md`

## Global Constraints

- Scope is limited to `apps/dashboard` source, directly related dashboard tests, and the page-by-page audit report.
- Do not change backend/API contracts, mobile code, database, domain state, authentication server, or network connectors.
- Do not show a UUID as the primary visible identity when a human-readable name is available.
- Use a human-readable fallback when a name is missing; do not invent names from IDs.
- Add a failing test before each production behavior change and run the failing test before implementation.
- Do not add dependencies.

## Review Focus

- Mobile drawer and modal focus must not escape while open, and focus must return to the trigger after close. Test in `app-shell.spec.ts` and dialog tests.
- Missing related names must not put raw UUIDs in the primary UI label. Test identity helpers and incident source contracts.
- Current incident status must remain selected even when transitions are returned in another order. Test in `incident-detail.spec.ts`.
- Icon-only map controls must remain keyboard reachable and have explicit accessible names. Test in `map-page.spec.ts`.
- Existing rows must remain visible during refresh while users receive a loading indication. Test in the shared admin contract.

---

### Task 1: Harden shell and dialog accessibility

**Files:**
- Modify: `apps/dashboard/src/layouts/AppShell.vue:154-337`
- Modify: `apps/dashboard/src/components/ui/ModalDialog.vue:19-112`
- Modify: `apps/dashboard/src/components/state/ConfirmDialog.vue:7-53`
- Modify: `apps/dashboard/src/styles.css:1492-1504`
- Test: `apps/dashboard/tests/unit/app-shell.spec.ts`
- Test: `apps/dashboard/tests/unit/confirm-dialog.spec.ts`
- Test: create `apps/dashboard/tests/unit/modal-dialog.spec.ts` if needed

**Interfaces:**
- Consumes: existing `useSidebar`, `RouterView`, `ModalDialog`, and `ConfirmDialog` public props/events.
- Produces: semantic `main#main-content`, labeled dialogs, focus restoration, body scroll locking, and dynamic theme action label without changing public component props.

- [ ] **Step 1: Write failing source-contract tests**
  - Assert the shell uses `<main id="main-content" tabindex="-1">`.
  - Assert the mobile drawer has a focusable fallback and does not rely on `aria-modal="true"` unless the implementation fully isolates content.
  - Assert dialogs expose `aria-labelledby`, `aria-describedby`, `aria-label="Tutup"`, and body scroll lock logic.
  - Assert theme control has a dynamic action label.

- [ ] **Step 2: Run the focused tests and verify RED**

  Run: `npm test -- --run tests/unit/app-shell.spec.ts tests/unit/confirm-dialog.spec.ts tests/unit/modal-dialog.spec.ts`

  Expected: FAIL because the current shell/dialog source lacks the asserted contracts.

- [ ] **Step 3: Implement the minimal shell and dialog changes**
  - Make `main-content` a focusable semantic `<main>`.
  - Keep the drawer as a navigation drawer, focus its first interactive element or drawer fallback, and restore trigger focus on close through a local ref or existing sidebar lifecycle.
  - Add unique heading/description IDs, explicit close labels, document body overflow restoration, and `100dvh` modal sizing with fallback.
  - Replace the static theme label with `Aktifkan mode terang` / `Aktifkan mode gelap` based on current state.

- [ ] **Step 4: Run focused tests and verify GREEN**

  Run: `npm test -- --run tests/unit/app-shell.spec.ts tests/unit/confirm-dialog.spec.ts tests/unit/modal-dialog.spec.ts`

  Expected: PASS.

- [ ] **Step 5: Run the dashboard suite**

  Run: `npm test`

  Expected: PASS.

---

### Task 2: Add safe display helpers and fix incident identity/status flows

**Files:**
- Create: `apps/dashboard/src/lib/display.ts`
- Modify: `apps/dashboard/src/pages/OverviewPage.vue:211-227`
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue:62-73,139-149,205-210,551-555,570-573`
- Modify: `apps/dashboard/src/api/incidents.ts:1-40` only for optional related display types if already present in response
- Test: `apps/dashboard/tests/unit/display.spec.ts`
- Test: `apps/dashboard/tests/unit/incident-detail.spec.ts`
- Test: `apps/dashboard/tests/unit/operational-consistency.spec.ts`

**Interfaces:**
- Consumes: strings and optional related-user objects already returned by incident/overview APIs.
- Produces: `displayName(value, fallback)`, `formatPriorityLabel(code, name?)`, and `formatActionTypeLabel(type)` pure helpers. Helpers return human-readable fallback labels and never infer a person name from an ID.

- [ ] **Step 1: Write failing helper and source-contract tests**
  - Test `displayName` prefers a non-empty name and returns the fallback when name is absent.
  - Test known priority/action values map to Indonesian labels and unknown values map to human-readable safe fallbacks.
  - Assert incident detail initializes `status` from `i.status`.
  - Assert primary assignment and recipient labels use the display helper rather than raw IDs.
  - Assert overview online rows use `Nama tidak tersedia` rather than `guard_user_id` as the visible fallback.

- [ ] **Step 2: Run focused tests and verify RED**

  Run: `npm test -- --run tests/unit/display.spec.ts tests/unit/incident-detail.spec.ts tests/unit/operational-consistency.spec.ts`

  Expected: FAIL because the helper does not exist and current source contains raw-ID/status initialization behavior.

- [ ] **Step 3: Implement minimal display helpers and apply them**
  - Add pure helper functions with no API calls.
  - Use them for incident assignments, recipients, action types, notification statuses, priorities, and overview guard labels.
  - Set the current incident status as the initial selection; keep server transitions as allowed options.
  - Preserve IDs only in non-primary diagnostic details where existing UI requires them.

- [ ] **Step 4: Run focused tests and verify GREEN**

  Run: `npm test -- --run tests/unit/display.spec.ts tests/unit/incident-detail.spec.ts tests/unit/operational-consistency.spec.ts`

  Expected: PASS.

- [ ] **Step 5: Run the dashboard suite**

  Run: `npm test`

  Expected: PASS.

---

### Task 3: Improve shared admin CRUD and map control semantics

**Files:**
- Modify: `apps/dashboard/src/components/admin/AdminCrudPage.vue:141-180`
- Modify: `apps/dashboard/src/pages/MapPage.vue:165-307`
- Modify: `apps/dashboard/src/pages/OverviewPage.vue:100-311` only for section labeling and duplicate action reduction
- Modify: `apps/dashboard/src/pages/IncidentListPage.vue:100-216` only for duplicate urgent badge and refresh status copy
- Modify: `apps/dashboard/src/styles.css:704-740` if required for table overflow/loading presentation
- Test: create or modify `apps/dashboard/tests/unit/admin-crud.spec.ts`
- Test: `apps/dashboard/tests/unit/map-page.spec.ts`
- Test: `apps/dashboard/tests/unit/overview.spec.ts`

**Interfaces:**
- Consumes: existing generic `columns`, `rows`, `allowUpdate`, and `allowDelete` props; existing map toggle refs and actions.
- Produces: accessible table metadata, row-specific action names, refresh indication, explicit map control names/states, and less duplicate overview/list chrome without changing domain behavior.

- [ ] **Step 1: Write failing source-contract tests**
  - Assert admin tables have a caption or accessible name, `scope="col"`, row-specific `aria-label` values for Edit/Hapus, and an existing-row refresh state.
  - Assert every icon-only MapPage button has `aria-label`; selected toggles expose `aria-pressed`.
  - Assert major overview sections use `aria-labelledby` and the duplicate header urgent badge is removed or converted into a direct filter link.
  - Assert incident refresh has concise auto-refresh context without retaining a duplicate urgent summary.

- [ ] **Step 2: Run focused tests and verify RED**

  Run: `npm test -- --run tests/unit/admin-crud.spec.ts tests/unit/map-page.spec.ts tests/unit/overview.spec.ts`

  Expected: FAIL on missing shared table/map contracts.

- [ ] **Step 3: Implement minimal shared and page-level changes**
  - Add table caption/label, scoped headers, and row-specific action names using the configured display value where available.
  - Expose `aria-busy` or a polite refresh status while retaining existing rows.
  - Add explicit map `aria-label` and `aria-pressed` semantics without removing keyboard control paths.
  - Add section heading associations and reduce duplicate urgent summary/action presentation while preserving access to urgent incidents.

- [ ] **Step 4: Run focused tests and verify GREEN**

  Run: `npm test -- --run tests/unit/admin-crud.spec.ts tests/unit/map-page.spec.ts tests/unit/overview.spec.ts`

  Expected: PASS.

- [ ] **Step 5: Run the dashboard suite**

  Run: `npm test`

  Expected: PASS.

---

### Task 4: Document audit findings and verify the branch

**Files:**
- Create: `docs/dashboard-ui-ux-audit.md`
- Modify: dashboard tests only if verification reveals a regression

**Interfaces:**
- Consumes: completed source changes, route inventory, audit findings from shell/operational/admin reviews, and test/build output.
- Produces: page-by-page report covering every dashboard route with findings, changes, verification, and deferred items.

- [ ] **Step 1: Write the report structure test**
  - Add a source-level test or script assertion that the report includes route headings for login, setup, overview, map, incidents, incident detail, every admin page, and not-found.
  - Assert the report includes the sections `Temuan`, `Perubahan`, `Verifikasi`, and `Ditunda`.

- [ ] **Step 2: Run the report test and verify RED**

  Run: `npm test -- --run tests/unit/dashboard-audit-report.spec.ts`

  Expected: FAIL because `docs/dashboard-ui-ux-audit.md` does not exist.

- [ ] **Step 3: Write the page-by-page report**
  - List each route and page component.
  - Separate findings from implemented changes and intentionally deferred items.
  - Include accessibility, ID/name, action cost, state, responsive, and performance observations where evidenced.
  - State that backend-dependent name resolution and new incident filters were not changed.

- [ ] **Step 4: Run the report test and verify GREEN**

  Run: `npm test -- --run tests/unit/dashboard-audit-report.spec.ts`

  Expected: PASS.

- [ ] **Step 5: Run final verification**

  Run: `npm test && npm run build`

  Expected: all dashboard tests pass and `vue-tsc`/Vite build completes successfully.
