# Backend Phase 1 — Auth, Accounts, QR, and Scheduling

**Status:** Implemented and tested  
**Scope:** Supervisor dashboard backend (Laravel 13 + PostgreSQL + Sanctum)  
**Last update:** 2026-12-06

---

## 1. How to run locally

```bash
# PostgreSQL for this project is published on 5433 (5432 is used by another stack)
POSTGRES_PORT=5433 docker compose -f infra/docker/compose.yaml up -d postgres

cd apps/server
cp .env.example .env            # first time only
php artisan key:generate        # first time only
php artisan migrate
php artisan qr:generate-key --key-id=qr-dev-1
# put the printed QR_SIGNING_KEY_ID into .env
php artisan serve
```

Tests use a separate database (`security_patrol_test` on port 5433):

```bash
docker exec security_patrol_postgres createdb -U security_patrol security_patrol_test
cd apps/server && php artisan test
```

The one-time supervisor setup is available at `GET /api/v1/setup/status` and
`POST /api/v1/setup`. After one supervisor exists, `POST /api/v1/setup` returns
`423 SETUP_ALREADY_COMPLETED`.

---

## 2. Authentication channels

| Channel | Flow |
|---|---|
| Mobile guard | `POST /api/v1/auth/login` with `device` payload, returns Sanctum token with `role:guard` and `device:{id}` abilities |
| Dashboard supervisor | `GET /sanctum/csrf-cookie`, then `POST /api/v1/auth/session-login` with session cookie + `X-XSRF-TOKEN` |

`auth:sanctum` + `active` middleware rejects inactive accounts and revoked
devices (`401 DEVICE_REVOKED`). `/admin/*` additionally requires
`role:supervisor`.

Device binding is limited to one active device per guard by a PostgreSQL partial
unique index. Revoking a device blocks its token immediately while keeping the
token row so the client receives `DEVICE_REVOKED` instead of a generic `401`.

---

## 3. Implemented supervisor features

- **Accounts:** list/create/update/deactivate guards, direct password reset with
  token and device-session revocation, device list and revoke.
- **Locations:** buildings → zones → checkpoints, checklist items, GPS/photo
  flags, non-destructive deactivation on FK conflicts.
- **Routes:** fixed/flexible routes, ordered checkpoints, version bump on edit,
  duplicate sequence rejection.
- **QR:** Ed25519 signing, issue/rotate/revoke, public key distribution,
  configurable `validity_days` and `grace_days` per issuance, audit trail.
- **Scheduling:** shift templates, daily schedules (window derived from shift,
  midnight crossing supported), publish validation, individual assignments,
  hard overlap rejection.
- **Audit:** every admin mutation is recorded in `audit_logs`.

### QR payload (v2)

Canonical JSON (keys sorted, unescaped slashes/unicode) signed with Ed25519:

```json
{
  "v": 2,
  "site_id": "<building code>",
  "checkpoint_id": "<uuid>",
  "checkpoint_code": "<code>",
  "key_id": "<qr key id>",
  "not_after": "<ISO-8601 or absent>",
  "signature": "<base64 Ed25519 signature>"
}
```

`not_after` is signed from `grace_until`, so offline devices keep accepting a
rotated QR during the grace window. The private key only exists at
`QR_SIGNING_PRIVATE_KEY_PATH` and is never returned by the API or stored in the
database.

### Overlap rule

Assignments are checked in the application first and enforced by:

```sql
EXCLUDE USING gist (
  guard_user_id WITH =,
  tstzrange(window_start_at, window_end_at, '[)') WITH &&
) WHERE (status <> 'cancelled')
```

A cancelled assignment frees its window for reassignment.

---

## 4. Main endpoints

```
POST   /api/v1/setup
GET    /api/v1/setup/status
POST   /api/v1/auth/login
POST   /api/v1/auth/session-login
POST   /api/v1/auth/logout
GET    /api/v1/auth/me
PATCH  /api/v1/auth/password

GET    /api/v1/admin/guards
POST   /api/v1/admin/guards
PATCH  /api/v1/admin/guards/{guard}
POST   /api/v1/admin/guards/{guard}/reset-password
DELETE /api/v1/admin/guards/{guard}
GET    /api/v1/admin/devices
DELETE /api/v1/admin/devices/{device}

GET|POST|PATCH|DELETE /api/v1/admin/buildings
GET|POST|PATCH|DELETE /api/v1/admin/zones
GET|POST|PATCH|DELETE /api/v1/admin/checkpoints
GET|POST|PATCH|DELETE /api/v1/admin/routes
GET|POST|PATCH|DELETE /api/v1/admin/shifts
GET|POST|PATCH|DELETE /api/v1/admin/schedules
POST   /api/v1/admin/schedules/{schedule}/publish
GET|POST|PATCH|DELETE /api/v1/admin/assignments

GET    /api/v1/admin/checkpoints/{checkpoint}/qr-codes
POST   /api/v1/admin/checkpoints/{checkpoint}/qr-codes
POST   /api/v1/admin/qr-codes/{qrCode}/revoke

GET    /api/v1/bootstrap
GET    /api/v1/my/schedules
GET    /api/v1/checkpoints
GET    /api/v1/checkpoints/qr-keys
GET    /api/v1/routes/{route}
GET    /api/v1/admin/audit-logs
```

The full contract is in `packages/api-contracts/openapi/openapi.yaml`.

---

## 5. Tests

`php artisan test` covers 21 feature tests:

- one-time setup, token login, dashboard session login, invalid/suspended login
- guard CRUD, RBAC denial, password reset token revocation
- one-active-device rule and instant device revocation
- QR signing/verification, rotation grace, revoke, private key non-exposure
- schedule window derivation, midnight crossing, overlap rejection, cancellation
- route version bump and duplicate sequence rejection

---

## 6. Remaining backend work

- Phase 1 backend itself is implemented + tested. Later phases added mobile
  duty/patrol/sync/media/incidents (Phase 2), FCM delivery + incident PDF
  (Phase 3 placeholder/implemented: FCM queue placeholder; `GenerateIncidentPdfJob`
  + `IncidentDocumentController`), and backend biometric verification (Phase 4).
  See `MOBILE_BACKEND_PHASE2.md`, `MOBILE_BACKEND_PLAN.md`,
  `docs/superpowers/specs/2026-12-06-phase4-biometric-design.md`,
  `docs/superpowers/plans/2026-12-06-phase4-backend-biometric.md`.
- **FCM** not delivered; `DispatchUrgentIncidentPush` queue placeholder only.
- **MinIO** image pull failed on this Docker host; local private `local` disk used;
  PostgreSQL is the only service started here.
- First-run supervisor and QR key must be provisioned before using the dashboard.
- Not git; test evidence replaces commits.
