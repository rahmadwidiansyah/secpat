# Vue Supervisor Dashboard Full Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn `apps/dashboard` into a working supervisor-only Vue 3 admin dashboard for Phase 1 + incident/PDF/face-review/audit, with real routes, Sanctum SPA auth, CRUD, safe destructive confirmation, full state coverage, no fake data, no dead controls.

**Architecture:** `apps/dashboard` Vue 3 + TS + Vite + `vue-router` + `pinia` + `@tanstack/vue-query` + `axios`. Central `api` client (baseURL includes `/api/v1`, `withCredentials`, `X-XSRF-TOKEN`, `GET /sanctum/csrf-cookie` before session-login, 401 handling). `auth` Pinia + `router`. `apps/server` unchanged except optional list endpoints `GET /admin/duty-sessions`, `GET /admin/patrol-sessions`, `GET /admin/incidents`. **antislop active during, draft without direction**; ENERGY 1 / RHYTHM 1 / MOTION 1; no em dash; no fabricated data; no production mutations; no secrets in UI.

**Tech Stack:** Vue 3, TypeScript, Vite, Vue Router 4, Pinia, TanStack Query, Axios. Backend Laravel 13 Sanctum. No new UI library. 

**Spec:** `docs/superpowers/specs/2026-12-06-vue-dashboard-design.md`

## Global Constraints

- supervisor-only; no token in `localStorage`; `withCredentials`; `X-XSRF-TOKEN`; no production admin mutation; no secrets in UI.
- API baseURL: `VITE_API_BASE_URL` **must end with `/api/v1`** OR code appends `/api/v1`; current `.env.example` `http://localhost:8000` must become `http://localhost:8000/api/v1`. Server is `http://localhost:8000`. 
- incident priorities `low|medium|high|urgent` (not `info|normal|important`); `PATCH /admin/incidents/{id}/priority` body `{priority_id, reason}` `reason` required; `priority` code accepted by backend but `priority_id` preferred; `PATCH /status` `{status}` `submitted|verified|in_progress|resolved|closed|rejected`. 
- separate `listStatus` filter vs triage `status`. no `status` sharing.
- `POST /admin/incidents/{id}/documents` no body; `GET` documents; `GET /admin/documents/{id}/download`. 
- destructive actions (delete guard, revoke device, revoke QR, cancel schedule, reject incident, resolve/close? **no** resolve not destructive; delete non-destructive deactivation for FK on backend; UI still confirm destructive **revoke/delete**) require explicit confirmation + audit/rollback note. No `dispatchSync` claims. 
- `POST /setup` first supervisor one-time; `GET /setup/status`. `GET /sanctum/csrf-cookie` on `apps/server` (not `/api/v1`). `POST /api/v1/auth/session-login`. `GET /api/v1/auth/me`. `POST /api/v1/auth/logout`. 
- loading; empty; error; permission denied; read-only; validation; disabled; submitting; success; destructive confirmation; audit. keyboard; visible focus; no `outline:none`; native elements; `cursor:pointer`; labels; `alt=""`; reduced motion; no horizontal overflow; 44px. no em dash. no fake data. no numbers without source. no fabricated `reporter` if backend doesn't load it. no `name` fabricated. 
- **No `DESIGN.md`; label draft without direction.** No generated assets. No fabricated claims. no `console` secrets. 
- **not git**; no commit; test evidence. `.agent`,`.agents`,`skills-lock.json` gitignored. 
- `docs/features/web/*` read as requirements. 

## Review Focus

- **401 unauthenticated** route `/login`, no secret; `403 FORBIDDEN` permission-denied; not hide. owned Task 1/2.
- **CSRF/session failure** `GET /sanctum/csrf-cookie` + `X-XSRF-TOKEN`; no bearer localStorage. owned Task 1.
- **baseURL misconfig** `/api/v1` vs `http://localhost:8000`; current `.env.example` bug. owned Task 1.
- **Priority value mismatch** backend `low/medium/high/urgent` vs current `info/normal/important`. owned Task 8.
- **Status filter sharing** `status` model reused for filter + triage. owned Task 8.
- **Destructive action without confirmation** revoke/delete/cancel/reject; owned Task 4/5/6/7/8.
- **Fake data** current demo incident `demo`, `Asep`, `Pohon tumbang`, `INS/2026/12/001`. owned Task 3/8.
- **Dead nav** current `Patroli/Satpam/Dokumen`. owned Task 2.
- **Backend list endpoints missing** `GET /admin/duty-sessions`, `GET /admin/patrol-sessions`, `GET /admin/incidents`. owned Task 11.
- **No `reporter` loaded in list** `IncidentService::list`. owned Task 8.
- **`media_ids` / PDF / face review no fake**. owned Task 8/9.
- **Route rejected incident no accusation**; `review_status` not changed by ack; face not change patrol. owned Task 9.
- **`Pint` backend unaffected**; `npm run build` frontend. 

---

### Task 1: API client + auth foundation

**Files:**
- Create `apps/dashboard/src/api/client.ts`
- Create `apps/dashboard/src/api/auth.ts`
- Create `apps/dashboard/src/stores/auth.ts`
- Create `apps/dashboard/src/types/api.ts`
- Modify `apps/dashboard/src/main.ts`
- Modify `apps/dashboard/.env.example`
- Modify `apps/dashboard/package.json` (add `test`, `vitest`, `@vue/test-utils` if available)
- Test `apps/dashboard/tests/unit/api.spec.ts`

**Interfaces:**
- `api: AxiosInstance`
- `apiBaseUrl(): string`
- `ensureCsrfCookie(): Promise<void>`
- `sessionLogin(username: string, password: string): Promise<User>`
- `logout(): Promise<void>`
- `me(): Promise<User>`
- `setupStatus(): Promise<{requires_setup:boolean}>`
- `setupSupervisor(input): Promise<User>`
- `useAuthStore()` `{ user, loading, error, isAuthenticated, login, logout, fetchMe }`

- [ ] Step1 write failing `api.spec.ts` `apiBaseUrl` returns `/api/v1`, `.env.example` fixed. 
- [ ] Step2 run `npm test`. Expected FAIL.
- [ ] Step3 implement. `GET /sanctum/csrf-cookie` base origin not `/api/v1`. attach `X-XSRF-TOKEN` from `XSRF-TOKEN` cookie + URL-decode. 
- [ ] Step4 run `npm test`. PASS. `npm run build`.
- [ ] Step5 no commit.

### Task 2: Router + app shell + reusable states

**Files:**
- Create `apps/dashboard/src/router/index.ts`
- Create `apps/dashboard/src/layouts/AppShell.vue`
- Create `apps/dashboard/src/components/state/*.vue` (`LoadingState`,`EmptyState`,`ErrorState`,`PermissionDenied`,`ConfirmDialog`,`ReadOnlyNotice`,`ValidationSummary`,`SubmittingButton`)
- Create `apps/dashboard/src/pages/*.vue` real routes
- Modify `apps/dashboard/src/App.vue` (`<router-view>`)
- Modify `apps/dashboard/src/main.ts`
- Test `apps/dashboard/tests/unit/router.spec.ts`, `state.spec.ts`

**Interfaces:** `router`, `route.meta.title`, `meta.public`, `meta.permission`. nav only real destinations. `ConfirmDialog` `modelValue`, `title`, `message`, `confirmLabel`, `danger`, `onConfirm`, Escape. 

Routes: `/` `/setup` `/login`, `/incidents`, `/incidents/:id`, `/admin/guards`, `/admin/devices`, `/admin/buildings`, `/admin/zones`, `/admin/checkpoints`, `/admin/qr-codes`, `/admin/routes`, `/admin/shifts`, `/admin/schedules`, `/admin/assignments`, `/admin/face-verifications`, `/admin/audit-logs`, `/admin/patrol`, `/admin/duty`, `/admin/documents`. No coming-soon nav. 

- [ ] Step1 failing router + no dead nav test. 
- [ ] Step2 fails. 
- [ ] Step3 implement shell + states. 
- [ ] Step4 passes + build. 
- [ ] Step5 no commit.

### Task 3: Fix contract + remove fake data + verify dashboard build

**Files:** modify current `apps/dashboard/src/App.vue` (will be replaced by `pages/IncidentListPage.vue` in Task8) temporarily OR skip? But no fake data. Remove `demo`. 
**Decision:** rebuild incident in Task8; but **no fake data ship**. Remove `demo` now. 
- Test no `demo`, no `Asep`, no `Pohon tumbang`, no `INS/2026/12/001`. no em dash in source. 

### Task 8 incident (listed below) supersedes `App.vue`. But Task3 removes fake. 

### Task 4: Guards + devices admin

**Files:** `pages/admin/GuardAdmin.vue`, `DeviceAdmin.vue`, `api/admin.ts`. 
- `GET /admin/guards`, `POST`, `PATCH`, `DELETE`, `POST reset-password`. `GET /admin/devices`, `DELETE /admin/devices/{id}`. 
- Deactivate/reset/revoke + confirm. validation. states. no secret output. 
- test. build. 

### Task 5: Buildings + zones + checkpoints

**Files:** `BuildingAdmin.vue`, `ZoneAdmin.vue`, `CheckpointAdmin.vue`, `QrCodeAdmin.vue`. 
- `GET/POST/PATCH/DELETE`. checklist. GPS. checkpoint. `GET/POST /admin/checkpoints/{id}/qr-codes`, `POST /admin/qr-codes/{id}/revoke`, `GET /checkpoints/qr-keys`. no private key display. `validity_days`,`grace_days`. 
- non-destructive deactivation on FK backend; UI confirm. 
- test. 

### Task 6: Routes + shifts + schedules + assignments

**Files:** `RouteAdmin.vue`,`ShiftAdmin.vue`,`ScheduleAdmin.vue`,`AssignmentAdmin.vue`. 
- fixed/flexible; ordered checkpoints; version; duplicate; `POST schedules/{id}/publish`; midnight; early/late; assignment + hard overlap `422` + `reason`. 
- test. 

### Task 7: Setup + auth pages

**Files:** `SetupPage.vue`,`LoginPage.vue`. 
- `GET /setup/status`, `POST /setup`, `POST /auth/session-login`, `GET /auth/me`. 
- no `localStorage`. 
- test. 

### Task 8: Incident operations rebuild

**Files:** `IncidentListPage.vue`,`IncidentDetailPage.vue`,`IncidentTriagePanel.vue`,`IncidentPdfPanel.vue`, `api/incidents.ts`. 
- remove fake. `GET /incidents`, `GET /incidents/{id}`, `PATCH priority`, `PATCH status`, `POST assignments`, `POST actions`, `POST documents`, `GET documents`, `GET admin/documents/{id}/download`, `GET admin/audit-logs`. 
- correct `low/medium/high/urgent`, `priority_id`, `reason`, `listStatus`. 
- reporter not claimed if not loaded. 
- no ack changing incident status. 
- test. 

### Task 9: Face verification review + patrol event no biometric

**Files:** `FaceVerificationReviewPage.vue`, `api/faceVerification.ts`. 
- `GET /admin/face-verifications/review-queue`, `PATCH /admin/face-verifications/{id}/review` `{review_note}`. no embedding/template/similarity raw display. 
- test. 

### Task 10: Audit logs

**Files:** `AuditLogPage.vue`. `GET /admin/audit-logs` filters `action`,`actor_user_id`,`subject_type`,`subject_id`,`from`,`to`. no secret. test. 

### Task 11: Patrol + duty monitoring + backend list gaps

**Files:** `DutyMonitorPage.vue`,`PatrolMonitorPage.vue`; `apps/server` optional `GET /admin/duty-sessions`, `GET /admin/patrol-sessions`, `GET /admin/incidents`. 
- **Do not fabricate.** If no backend list, mark read-only **not connected** + no fake. 
- If adding `apps/server`, TDD backend + `php artisan test`. 
- test. 

### Task 12: Verification + antislop Delivery Gate

**Ran:** `npm run build`, `npm test`, backend `php artisan test`, `pint --test` if backend touched. 
**Click-through every interactive element.** No console errors. no horizontal overflow. keyboard. mobile. no em dash. no fake. no fabricated claims. no production mutation. 
**antislop Delivery Gate PASS/FAIL.** Can't PASS if skipped click-through. Report `Ran/Skipped/Planned/Manual`. 
No commit (not git). 

## Self-Review

1. **Spec coverage:** auth; baseURL; CSRF; router; admin CRUD; incident; PDF; face review; audit; patrol/duty; state coverage; antislop; no fake; no production. Gap: backend `GET /admin/duty-sessions` + `GET /admin/patrol-sessions` not verified; Task11. `DESIGN.md` missing; draft. 
2. **Step scan:** concrete file names + endpoints. No TBD. 
3. **Type consistency:** `User`,`Incident`,`Priority`,`FaceVerification`,`AuditLog`. 
4. **Review Focus:** items above; tests in owning tasks. 
5. **Proportion:** not transcript. 

**Task numbering:** Task3 then Task8 okay; Task8 supersedes temp. 
