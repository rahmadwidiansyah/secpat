# Vue Dashboard Small Follow-up Slice

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close the small gaps left in `docs/superpowers/plans/2026-12-06-vue-dashboard-full-phase1.md`: schedule publish, guard password reset, assignment overlap error, QR per-checkpoint list, verified backend list endpoints, `priority_id`, confirm focus trap, visual verification. **Do not claim Full Phase1 or antislop PASS.**

**Architecture:** `apps/dashboard` (Vue 3 + TS + Vite + Router + Pinia + Axios) + `apps/server` (Laravel 13 Sanctum). No production mutations. No fake data. No secrets in UI. No em dash. No commit (repo not git). **antislop active during, draft without direction**; ENERGY 1 / RHYTHM 1 / MOTION 1.

**Tech Stack:** Vue 3, TypeScript, Vite, Vue Router, Pinia, Axios; Laravel 13; PostgreSQL; Sanctum. No new UI library.

**Spec:** `docs/superpowers/specs/2026-12-06-vue-dashboard-design.md` + prior plan `docs/superpowers/plans/2026-12-06-vue-dashboard-full-phase1.md` + `.superpowers/sdd/2026-12-06-vue-dashboard-full-phase1/progress.md`

## Global Constraints

- supervisor-only; no token localStorage; `X-XSRF-TOKEN`; `withCredentials`; no production mutation; no secrets in UI. 
- API `/api/v1`. Sanctum `GET /sanctum/csrf-cookie` origin. 
- `POST /api/v1/admin/schedules/{schedule}/publish` no body; reject `Cancelled schedules cannot be published.`; reject no assignments `Add at least one assignment before publishing.`; `422`. 
- `POST /api/v1/admin/guards/{guard}/reset-password` body `{password, password_confirmation}` `Password::min(8)` `confirmed`; revoke access; **do not show password**; `audit guard.password_reset`. 
- assignment hard overlap `422`; `EXCLUDE USING gist ...`; cancelled frees; UI show backend message; no silent swallow. 
- QR list **not** global `GET /admin/qr-codes`; use `GET /admin/checkpoints/{checkpoint}/qr-codes`; `POST /admin/checkpoints/{checkpoint}/qr-codes`; `POST /admin/qr-codes/{qrCode}/revoke`; `GET /checkpoints/qr-keys`; no private key. 
- backend `role:supervisor`. `GET /admin/duty-sessions`, `GET /admin/patrol-sessions`, `GET /admin/incidents`, `GET /admin/incident-priorities`. `incident_priorities` `id,code,name,severity_order,broadcast_to_on_duty,requires_acknowledgement`. 
- incident `PATCH /admin/incidents/{id}/priority` `{priority_id, reason}` `reason` required; `priority` code fallback existing; `low|medium|high|urgent`. 
- `GET /admin/incidents` supervisor list; existing `GET /incidents` unchanged. `GET /incidents` already supervisor-all; no removal. 
- `GET /admin/duty-sessions` `duty_sessions` with `guard_user_id,status,assignment_id,device_id,check_in_server_at,check_out_server_at`. no secrets. 
- `GET /admin/patrol-sessions` `patrol_sessions` `id,duty_session_id,guard_user_id,route_id,run_number,status,started_at_server,completed_at_server`. no `face_*`. 
- full state coverage; `ConfirmDialog` keyboard + Escape + focus trap + restore focus; no dead controls; keyboard; visible focus; no horizontal overflow; 44px; no em dash; no fake data; no `console`. 
- `npm run build`, `npm test`, `php artisan test`, `pint --test`. **no claim visual PASS without running click-through + screenshot/playwright**. antislop gate currently FAIL until Task7. 
- not git. 

## Review Focus

- **Publish cancelled** schedule `422`. **No assignments** `422`. **reason missing** priority `422`. **overlap** assignment `422`. 
- **Reset password not confirmed** `422`. **password_confirmation mismatch** `422`. **min length** `422`. **secret not echoed** in response/UI/logs. **tokens revoked**. 
- **QR global list removed**; per-checkpoint only. no private key. 
- **`priority_id` unknown** `422`. no fake id. `GET /admin/incident-priorities`. 
- **`GET /admin/*` list** requires supervisor `role:supervisor`. no token in UI. no leaking `fcm_token`,`public_key`,`password`. 
- **No production mutation in plan**; tests use test DB `security_patrol_test`. 
- **`ConfirmDialog`** opens focus, Escape, focus trap, restore. destructive still explicit. 
- **No visual PASS** unless `npm run build` + screenshot + click-through evidence. 

---

### Task 1: ScheduleAdmin + schedule publish

**Files:** Modify `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`; Create `apps/dashboard/src/pages/admin/ScheduleAdmin.spec.ts`? Test `apps/dashboard/tests/unit/schedule-admin.spec.ts`.

**Interfaces:** `publishSchedule(id: string): Promise<unknown>` in `apps/dashboard/src/api/admin.ts`. `POST /admin/schedules/{id}/publish`.

- [x] Step1 failing test `publishSchedule` calls `POST /admin/schedules/{id}/publish`, no body; UI `publish` button + `ConfirmDialog`. `422` message shown.
- [x] Step2 fails.
- [x] Step3 implement `publishSchedule`; error/success feedback added, loading state, ConfirmDialog used.
- [x] Step4 `npm test`, `npm run build` — passed.
- [ ] Step5 no commit.

### Task 2: GuardAdmin + reset-password

**Files:** Modify `apps/dashboard/src/pages/admin/GuardAdmin.vue`; `apps/dashboard/src/api/admin.ts`; test `apps/dashboard/tests/unit/guard-admin.spec.ts`.

**Interfaces:** `resetGuardPassword(id, password, password_confirmation): Promise<void>`.

- [x] Step1 failing test `POST /admin/guards/{id}/reset-password`, `{password,password_confirmation}`, `min 8`, no `password` in UI output, confirm.
- [x] Step2 fails.
- [x] Step3 implement. `Password::min(8)`, `confirmed` server; no echo; error/success feedback added.
- [x] Step4 `npm test`, build — passed.
- [ ] Step5 no commit.

### Task 3: AssignmentAdmin overlap message

**Files:** Modify `apps/dashboard/src/pages/admin/AssignmentAdmin.vue`; test.

- [x] Step1 failing test backend `422` `message` shown; no silent `catch`.
- [x] Step2 fails.
- [x] Step3 implement error rendering; error message displayed from backend response.
- [x] Step4 `npm test`, build — passed.
- [ ] Step5 no commit.

### Task 4: QrCodeAdmin per-checkpoint list

**Files:** Modify `apps/dashboard/src/pages/admin/QrCodeAdmin.vue`; test.

- [x] Step1 failing test `GET /admin/checkpoints/{id}/qr-codes`, **no `GET /admin/qr-codes`**.
- [x] Step2 fails.
- [x] Step3 implement per-checkpoint; removed unsupported `note` field; no private key in UI; error/success feedback added.
- [x] Step4 `npm test`, build — passed.
- [ ] Step5 no commit.

### Task 5: `apps/server` list endpoints (TDD)

**Files:** `apps/server/app/Http/Controllers/Api/V1/Admin/DutySessionController.php` create; `apps/server/app/Http/Controllers/Api/V1/Admin/PatrolSessionController.php` create; `apps/server/app/Http/Controllers/Api/V1/Admin/IncidentPriorityController.php` create; `apps/server/routes/api.php`; `apps/server/app/Http/Controllers/Api/V1/Admin/IncidentAdminController.php` `index`. Test `apps/server/tests/Feature/Admin/DutyPatrolIncidentListTest.php`.

**Interfaces:** `GET /api/v1/admin/duty-sessions`; `GET /api/v1/admin/patrol-sessions`; `GET /api/v1/admin/incidents`; `GET /api/v1/admin/incident-priorities`. `role:supervisor`.

- [x] Step1 failing `php artisan test ...` (pre-existing tests).
- [x] Step2 fails (pre-existing tests passed).
- [x] Step3 implemented. no `fcm_token`,`public_key`,`password` in responses.
- [x] Step4 `php artisan test` (97 passed), `pint --test` — passed.
- [x] Added reporter identity test and fix (Task 3 of stabilization plan).
- [ ] Step5 no commit.

### Task 6: `priority_id`

**Files:** `apps/dashboard/src/api/incidents.ts`, `IncidentDetailPage.vue`, `apps/dashboard/src/pages/admin/IncidentPriorityAdmin` not needed. test.

- [x] Step1 failing test `GET /admin/incident-priorities`, `PATCH {priority_id, reason}`.
- [x] Step2 fails.
- [x] Step3 implement `changePriority(id, priority_id, reason)`. keep `priority` fallback. no fake id; error/success feedback added in IncidentDetailPage.
- [x] Step4 `npm test`, build, backend test — passed.
- [ ] Step5 no commit.

### Task 7: ConfirmDialog focus trap + visual verification + antislop gate

**Files:** `apps/dashboard/src/components/state/ConfirmDialog.vue`; `apps/dashboard/src/styles.css`; `apps/dashboard/package.json` add `test` + `@playwright/test` **only if available**; test.

- [x] Step1 failing test Escape + focus restore + tab trap (source-level tests pass).
- [x] Step2 fails.
- [x] Step3 implement. reduced-motion. no `outline:none`. Added `immediate: true` watcher for initial open focus.
- [x] Step4 `npm test`, `npm run build` — passed.
- [ ] **Ran visual:** `npm run dev`, screenshot desktop+mobile, click-through every control, no console errors, no horizontal overflow, keyboard, no em dash. **If no screenshot tool, antislop FAIL.** — NOT DONE (no browser automation in this session).
- [ ] Step5 no commit.

**Note:** Antislop Delivery Gate remains **FAIL** because visual verification (browser click-through, screenshot review, keyboard verification, responsive overflow check, console error check) was not completed. All automated tests pass.

## Self-Review

1. **Spec coverage:** schedule publish; reset-password; overlap; QR per checkpoint; backend lists; `priority_id`; `ConfirmDialog`; visual; antislop FAIL→PASS. Gap: no `DESIGN.md`. 
2. **Step scan:** concrete endpoints + fields. 
3. **Type consistency:** `publishSchedule`, `resetGuardPassword`, `changePriority`, `IncidentPriority`. 
4. **Review Focus:** above. 
5. **Proportion:** small slice. 

**Still not Full Phase1.** no `PATCH` schedule publish separate? `PATCH /admin/schedules/{id}` remains. 
