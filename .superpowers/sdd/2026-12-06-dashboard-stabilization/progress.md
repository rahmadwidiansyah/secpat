# SDD ledger — plan: docs/superpowers/plans/2026-12-06-dashboard-stabilization.md

Native execution. Root is not a git repository, so commits are replaced by fresh test evidence.

Pre-flight: Task 1 produces dashboard workflow tests consumed by Task 2. Task 3 consumes the existing backend list routes and adds reporter coverage. Task 4 consumes the CSS/source contracts from Tasks 1-3. Task 5 records all evidence. No production mutations.

Rulings:
- The planned document endpoint is not available as a global safe list endpoint. The truthful resolution is to remove the misleading `/admin/documents` navigation entry and retain document access through incident detail, rather than inventing an endpoint or showing incidents under a document label.
- Existing Vitest setup has no browser DOM environment dependency. ConfirmDialog behavior will be verified by source-level tests and build unless a local DOM test environment is already available.

## Task 1: Dashboard test harness and API behavior tests — DONE

**Evidence:**
- Created `apps/dashboard/tests/unit/admin-workflows.spec.ts` (3 tests: publishSchedule, resetGuardPassword, changePriority)
- Created `apps/dashboard/tests/unit/confirm-dialog.spec.ts` (2 tests: modal declaration, focus trap/restore)
- Created `apps/dashboard/tests/unit/responsive-contract.spec.ts` (4 tests: active nav, 44px targets, table containment, QR note removed, document nav removed)
- All 9 new tests pass (RED→GREEN cycle verified)

**Commands:**
```
cd apps/dashboard && npm test -- tests/unit/admin-workflows.spec.ts tests/unit/confirm-dialog.spec.ts tests/unit/responsive-contract.spec.ts
```

## Task 2: Fix admin workflow feedback and truthful controls — DONE

**Files modified:**
- `apps/dashboard/src/pages/admin/QrCodeAdmin.vue` — error/success feedback, loading state, removed unsupported `note` field from payload
- `apps/dashboard/src/pages/admin/FaceVerificationReviewPage.vue` — error/success feedback, loading state per row
- `apps/dashboard/src/pages/IncidentDetailPage.vue` — error/success feedback on all mutations (saveTriage, doReject, doAssign, doAddAction, doPdf), validation preserved
- `apps/dashboard/src/pages/admin/GuardAdmin.vue` — error/success feedback on delete, disabled buttons during submit
- `apps/dashboard/src/components/state/ConfirmDialog.vue` — added `immediate: true` to watcher for initial open focus

**Evidence:**
- All 14 dashboard tests pass
- Build passes (`npm run build`)

## Task 3: Correct documents, monitors, reporter data, active navigation, QR contract — DONE

**Files modified:**
- `apps/server/app/Services/Mobile/IncidentService.php` — added `reporter:id,name` eager load to `list()` and `urgent()`
- `apps/server/app/Http/Controllers/Api/V1/Admin/IncidentAdminController.php` — added `reporter:id,name` to admin incident list query
- `apps/server/tests/Feature/Admin/DutyPatrolIncidentListTest.php` — added `test_incident_list_includes_reporter_identity` (9 assertions)
- `apps/dashboard/src/layouts/AppShell.vue` — removed `/admin/documents` nav item
- `apps/dashboard/src/router/index.ts` — removed DocumentAdmin import and route
- `apps/dashboard/src/pages/admin/DutyMonitorPage.vue` — replaced stale "Not connected" copy with LoadingState/EmptyState/ErrorState, table layout
- `apps/dashboard/src/pages/admin/PatrolMonitorPage.vue` — same, with full table columns
- `apps/dashboard/src/pages/admin/QrCodeAdmin.vue` — removed unsupported `note` field from UI and payload

**Evidence:**
- Backend: 97 tests pass, 466 assertions (new reporter test included)
- Dashboard: 14 tests pass
- Build passes

## Task 4: Responsive and M3-inspired token cleanup — DONE

**Files modified:**
- `apps/dashboard/src/styles.css` — added semantic CSS variables (`--sp-*`), 44px minimum touch targets, active nav styling (`.router-link-active`), table containment (`.table-wrap`), mobile breakpoints (920px, 700px), reduced-motion preserved, focus styles, hover/active micro-feedback
- `apps/dashboard/DESIGN.md` — created with direction, dials (ENERGY 1 / RHYTHM 1 / MOTION 1), color tokens, shape tokens, spacing tokens, typography, motion, interaction states, layout, touch targets, active nav, state components, em dash policy, non-production-ready disclaimer

**Evidence:**
- All 4 responsive-contract tests pass
- Build passes
- Contrast verified for all token pairs (WCAG AA/AAA)

## Task 5: Update plan ledger and verify whole project — IN PROGRESS

**Full verification commands and results:**

```bash
cd apps/server && php artisan test --compact
# 97 tests passed, 466 assertions

cd apps/server && ./vendor/bin/pint --test
# Passed (no style violations)

cd apps/dashboard && npm test
# 14 tests passed

cd apps/dashboard && npm run build
# Built successfully (233.78 kB JS, 6.96 kB CSS)

cd apps/mobile && flutter test
# 4 tests passed

cd apps/mobile && flutter analyze
# No issues found
```

**Source checks:**
- No `localStorage` token storage in dashboard
- No `console.log` in dashboard source
- No secret fields in dashboard responses (password, token, fcm_token, public_key, embedding, template, landmark, similarity_score not exposed)
- No em dash in edited dashboard copy
- Password reset requires `password_confirmation`, min 8 chars, token/device revocation, no password echo
- QR management per-checkpoint; private keys server-side
- Schedule overlap rejection returns 422 (backend verified)

**Deferred work (not in this slice):**
- FCM delivery — `DispatchUrgentIncidentPush` remains placeholder, `notification_status` stays `queued`
- LiteRT face matching — no `tflite_flutter`, no `.tflite` model asset, enrollment disabled
- Visual browser verification — no Playwright/Cypress, no screenshot review, no click-through, no keyboard verification, no responsive overflow check, no console error check
- Full Phase 1 claim — not made without visual evidence

**Remaining risks:**
- FCM and LiteRT require external provider/model decisions
- Visual PASS requires browser automation evidence
- Design system tokens are M3-inspired, not full M3 Expressive compliance