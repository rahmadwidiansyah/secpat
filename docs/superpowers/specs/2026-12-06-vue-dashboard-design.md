# Vue Supervisor Dashboard — Phase 1 Full (draft without direction)

**Status:** draft, awaiting approval
**antislop:** `active: during`, **draft without direction** (no `DESIGN.md` supplied), dial **ENERGY 1 / RHYTHM 1 / MOTION 1** (calm operational dashboard, no motion except hover/focus).

## Intent & why

Supervisor-only web app (`apps/dashboard`, Vue 3 SPA + TS + Vite) to operate Phase 1 backend + Phase 3/4 extras. Real, working admin surfaces; no dead nav; no fabricated data; no production mutations without confirmation; no secrets in UI.

## Goals

- Auth: `GET /sanctum/csrf-cookie`, `POST /api/v1/auth/session-login`, `GET /auth/me`, `POST /auth/logout`; Sanctum session + `X-XSRF-TOKEN`; no token in localStorage. One-time `GET /setup/status` + `POST /setup`. Role **supervisor** only; permission-denied state.
- Real `vue-router` routes; no dead nav.
- Admin CRUD: guards + reset-password + delete; devices + revoke; buildings; zones; checkpoints + checklist; QR issue/rotate/revoke + public keys; routes fixed/flexible + ordered checkpoints; shifts; schedules + publish; assignments + overlap; incident triage; incident PDF; **face verification review-queue**; **audit logs**.
- Incident operations screen (current `App.vue` rebuilt): list + `GET /incidents/{id}`; correct `low/medium/high/urgent`; `PATCH priority` `priority_id` + required `reason` + `priority_changed`; `PATCH status`; `POST assignments`; `POST actions`; `POST documents`; `GET documents`; download; `GET admin/audit-logs`.
- Duty/patrol monitoring if backend list endpoints exist; **do not fabricate**; currently only `GET /patrol-sessions/{id}`. Require adding `GET /admin/duty-sessions`, `GET /admin/patrol-sessions` to `apps/server`, or omit + mark.
- Full state coverage per `admin-ui-builder` + `webapp-ui-skill`: loading; empty; error; permission denied; read-only; validation; **destructive confirmation**; audit/log; success + undo when possible. Buttons `submitting`. Keyboard + focus. No horizontal overflow. Tap ≥44px. Real labels. No fake data. No em dash in text (antislop R-02).
- `.env` `VITE_API_BASE_URL` must include `/api/v1` **or** code appends; fix current `http://localhost:8000` mismatch.
- Fix current `priority` mismatch; `status` filter vs triage status separation; `saveTriage` uses `priority_id`, separate `listStatus` filter; `reporter` not claimed if not loaded.

## Non-goals

- Flutter; LiteRT; FCM; MinIO; no production admin mutations by AI; no secrets in UI; no fake metrics; no new design system requiring assets. Not `draft` silently — label `draft without direction`.

## Current state

`apps/dashboard` built Vue 3 + TS + Vite + Pinia + VueQuery + Axios + Vue Router installed; `App.vue` single incident view + demo row + `/incidents` + `/admin/incidents/...`; no router; no auth; no real admin pages; `src/pages` empty. `npm run build` passes. Backend Phase1 endpoints + incident + PDF + face review + audit exist; `GET /admin/duty-sessions` / `GET /admin/patrol-sessions` list endpoints not yet verified.

## Approaches

### A. Minimal incident only — **not chosen** (option 1 previously)
### B. Full Phase 1 dashboard — **chosen** (option 2)
Implement in slices. Vue Router + Pinia + Query. CSRF. Admin CRUD. Destructive confirm. State coverage. Backend gap list for missing list endpoints. 
### C. Full rewrite + design system assets — rejected (no direction, no assets; antislop R-23).

## Builder plan (writing-plans next, after approval)

1. Fix auth + CSRF + baseURL + no fake data.
2. Router + shell + permission + state components.
3. Incident rebuild.
4. Admin CRUD slices.
5. Incident PDF + audit + face review.
6. Patrol/duty monitor only with verified backend endpoints.
7. Verification: `npm run build`, tests, no dead controls, keyboard, responsive, no em dash, antislop Delivery Gate PASS. No fabricated claims. No production mutations.

## Blockers / asks

- No `DESIGN.md`. Proceed as **draft without direction**? Or supply visual direction.
- Verify backend `GET /admin/duty-sessions`, `GET /admin/patrol-sessions`, `GET /admin/incidents`. Add if missing? (scope `apps/server`).
- `rejected` status vs `INCIDENT...` etc. fine.
- `PATCH /admin/incidents/{id}/priority` `reason` required. `status` `in` list. `POST documents` no body.

## What's left to builder

Exact component names, order, pagination, confirm dialog, error copy. No fabricated. 

## Verification required

`npm run build`, `flutter` not relevant, backend tests unaffected. Click-through all controls. No console errors. No em dash. antislop Delivery Gate PASS. No `FAIL`.
