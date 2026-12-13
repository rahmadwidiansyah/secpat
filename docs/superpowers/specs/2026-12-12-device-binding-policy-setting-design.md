# Device Binding Policy Setting

**Date:** 2026-12-12
**Status:** Proposed
**Scope:** `apps/server`, `apps/dashboard`. Mobile is unchanged.

## Intent

Today a guard account can only ever have one active bound device: registering
a second device fails with `DEVICE_ALREADY_BOUND`, so a guard who changes or
loses a phone is locked out until a supervisor revokes the old device. The
owner wants that strict rule switchable from the admin dashboard, and wants it
off for now.

"Strict device login" here means *one active device per guard account* at
device registration. It does **not** mean that mobile API calls may come from
an unbound device: `ResolvesBoundDevice` still requires a token bound to an
active device, because duty, patrol, and sync rows are recorded against a
device id. If the owner meant something broader, this document needs revision.

## Goals

- A global, admin-editable policy with three modes:
  - `strict` — current behaviour: a second active device is rejected (409).
  - `replace` — a newly registered device revokes the account's older active
    devices; only the newest device stays active.
  - `multi` — several active devices may coexist.
- The policy is persisted server-side and survives restarts.
- `replace` is the default, which turns strict binding off now.
- The dashboard has a settings page to change it; changes are audited.

## Non-goals

- Per-guard or per-account overrides.
- Changing `ResolvesBoundDevice`, device approval, or the device admin page.
- Changing mobile code. The app already handles a successful registration and
  a 409; in `replace` mode it simply succeeds.
- Push notifications to a revoked device.

## Approaches considered

1. **Config file / env flag.** Cheap, but not editable from the dashboard and
   needs a deploy per change. Rejected.
2. **Setting row in a new `app_settings` table + admin API + dashboard page.**
   Persisted, auditable, and extends to future settings. Chosen.
3. **Reuse a guard/device column.** Would tie a global policy to one account and
   spread checks across controllers. Rejected.

## Design

### Server data

New table `app_settings`:

| column | type | notes |
| --- | --- | --- |
| `key` | string, PK | e.g. `device_binding_policy` |
| `value` | string | `strict`, `replace`, or `multi` |
| `updated_at` | timestamp | |
| `updated_by_user_id` | uuid, nullable, FK users | who last changed it |

The same migration drops the partial unique index
`devices_one_active_per_user`. It is incompatible with the `multi` mode, so the
application (not the database) becomes the single place that enforces the
policy. This is the most important schema consequence of the feature.

`DeviceBindingPolicy` is a string-backed PHP enum with
`fromSetting(?string $value)` returning `replace` when the row or value is
missing or invalid (fail-open to the owner's requested default, never fail to
`strict`).

`AppSetting` model exposes `AppSetting::deviceBindingPolicy(): DeviceBindingPolicy`
and `AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy, ?User)`.

### Device registration

`DeviceController::register` resolves the policy and then:

- `strict`: keep today's `anotherActive` check → 409 `DEVICE_ALREADY_BOUND`.
- `replace`: for every other active device of the user, set status `revoked`,
  `revoked_at = now()`, set `revocation_reason`, and revoke its open
  `device_sessions`. Then bind the new device. The response includes
  `meta.replaced_device_ids` (array of revoked ids).
- `multi`: skip the check.

Tokens are deliberately kept, matching `Admin\DeviceController::revoke`: the
old phone then gets `DEVICE_REVOKED` from `boundDevice` instead of a generic
401, and is unusable either way.

Audit log: `device.binding_replaced` with the revoked ids, and
`setting.device_binding_policy_updated` with old/new values.

### Admin API

Under the existing `admin` + `role:supervisor` group:

- `GET /api/v1/admin/settings` → `{data: {device_binding_policy: "replace"}}`
- `PUT /api/v1/admin/settings/device-binding-policy`
  body `{value: "strict|replace|multi"}` → updated value.

Invalid values return 422. Non-supervisors get the existing 403 behaviour.

### Dashboard

- `src/api/settings.ts` with `getSettings()` / `updateDeviceBindingPolicy(value)`.
- `src/pages/admin/SettingsAdmin.vue`: three labelled radio cards describing
  the modes, current value loaded on mount, save button with pending/success/
  error states, and a confirmation before switching to `strict`.
- Router entry `admin/settings` and a nav item "Pengaturan" in `AppShell`.

Copy (Indonesian):
- Ketat: "Hanya satu perangkat aktif. Perangkat baru ditolak sampai yang lama dicabut."
- Ganti perangkat: "Perangkat baru otomatis mencabut perangkat lama. Disarankan."
- Multi-perangkat: "Beberapa perangkat boleh aktif bersamaan."

## Testing

Server (PHPUnit, PostgreSQL test database):
- A setting row round-trips; a missing/invalid value resolves to `replace`.
- `strict`: second registration → 409 and the old device stays active.
- `replace`: second registration → 201, old device revoked, old token gone.
- `multi`: second registration → 201, both devices active.
- Admin settings GET/PUT: supervisor only, 422 on invalid value, audit entry.

Dashboard:
- API module test for the two endpoints (existing Vitest/MSW setup if any).
- Component test: renders the three modes, saving calls the API, error state
  keeps the previous selection.

Mobile: no changes, no new tests.

## Risks

- `replace` gives a shared-account phone the ability to kick another phone off
  without a supervisor. That is the point of turning strict off, and the
  audit log records each replacement.
- Dropping `devices_one_active_per_user` removes a database-level guarantee.
  A bug in the policy check could now create two active devices; tests cover
  all three modes, and `strict` keeps the old behaviour at the application
  layer.
- A stale cached policy could delay a change; the policy is read per request
  (no long-lived cache) so the dashboard takes effect immediately.
