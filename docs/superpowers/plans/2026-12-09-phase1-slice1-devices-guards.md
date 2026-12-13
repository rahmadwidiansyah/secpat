# Phase 1 Slice 1 — Devices & Guards Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close gaps 5 and 7: show `app_version`, require a reason before revoking a device, and give supervisors create/edit/deactivate flows for guards and devices.

**Architecture:** Backend rule first (device revoke validation), then shared dialog support, then two focused dashboard pages that call the existing admin endpoints. Guard deactivation already exists in `GuardController`; only its regression test and UI are missing. No migrations.

**Tech Stack:** Laravel 12 + PostgreSQL, Vue 3 + TypeScript + Vite, Vitest, Playwright, bash smoke script.

**Spec:** `docs/superpowers/specs/2026-12-09-phase1-gap-closure-design.md`

## Global Constraints

- Do not touch the working database `security_patrol`; E2E only uses `security_patrol_e2e`.
- No new migrations and no schema changes.
- All admin routes stay behind `role:supervisor`.
- No fake fallback data in the UI; show loading/empty/error states.
- Every destructive action is explicit, typed, and recorded in the audit log.
- Passwords are never returned by an API and never rendered after submit.
- Keep existing page conventions: `<main>`, `.topbar`, `.table-wrap`, `LoadingState`, `EmptyState`, `ErrorState`, `ConfirmDialog`.

## Review Focus

- Revoking with an empty, whitespace-only, or >500-character reason must fail with 422 and leave the device active.
- A revoked device must not offer a second revoke action in the UI.
- Editing a guard must never overwrite the password with an empty value.
- Deactivating a guard must revoke active tokens and devices, not just flip a label.
- Duplicate username/email/employee number responses from the server must be shown to the user, not swallowed.

---

### Task 1: Require a reason when revoking a device (backend)

**Files:**
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/DeviceController.php:36-49`
- Test: `apps/server/tests/Feature/Admin/DeviceRevokeTest.php` (create)

**Interfaces:**
- Consumes: `Tests\Feature\ApiTestCase::supervisorWithToken()`, `guardUser()`, and the existing `POST /api/v1/auth/login` device payload.
- Produces: `DELETE /api/v1/admin/devices/{device}` returns 422 with `errors.reason` when the reason is missing; 200 persists `revocation_reason` and revokes open `device_sessions`.

- [ ] **Step 1: Write the failing test**

```php
<?php

namespace Tests\Feature\Admin;

use App\Models\Device;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\ApiTestCase;

class DeviceRevokeTest extends ApiTestCase
{
    /** @return array{0: string, 1: string} */
    private function boundDevice(string $username): array
    {
        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)->postJson('/api/v1/admin/guards', [
            'name' => 'Satpam Revoke',
            'username' => $username,
            'password' => 'guard-password',
            'password_confirmation' => 'guard-password',
            'employee_number' => 'EMP-'.Str::upper(Str::random(6)),
        ])->assertCreated();

        $login = $this->postJson('/api/v1/auth/login', [
            'login' => $username,
            'password' => 'guard-password',
            'device' => [
                'device_uuid' => (string) Str::uuid(),
                'device_name' => 'Revoke Test',
                'platform' => 'android',
                'app_version' => '9.9.9',
            ],
        ])->assertOk();

        return [$supervisorToken, $login->json('device.id')];
    }

    public function test_revoke_requires_a_reason(): void
    {
        [$supervisorToken, $deviceId] = $this->boundDevice('satpam-no-reason');

        $this->withToken($supervisorToken)
            ->deleteJson("/api/v1/admin/devices/{$deviceId}")
            ->assertStatus(422)
            ->assertJsonValidationErrors('reason');

        $this->assertDatabaseHas('devices', [
            'id' => $deviceId,
            'status' => 'active',
        ]);
    }

    public function test_revoke_persists_reason_and_revokes_device_sessions(): void
    {
        [$supervisorToken, $deviceId] = $this->boundDevice('satpam-with-reason');

        DB::table('device_sessions')->insert([
            'id' => (string) Str::uuid(),
            'device_id' => $deviceId,
            'user_id' => Device::findOrFail($deviceId)->user_id,
            'lease_id' => (string) Str::uuid(),
            'issued_at' => now(),
            'expires_at' => now()->addHour(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $this->withToken($supervisorToken)
            ->deleteJson("/api/v1/admin/devices/{$deviceId}", ['reason' => 'Perangkat hilang'])
            ->assertOk();

        $this->assertDatabaseHas('devices', [
            'id' => $deviceId,
            'status' => 'revoked',
            'revocation_reason' => 'Perangkat hilang',
        ]);
        $this->assertNotNull(
            DB::table('device_sessions')->where('device_id', $deviceId)->value('revoked_at'),
        );
    }
}
```

- [ ] **Step 2: Run the test and confirm it fails**

Run: `php artisan test tests/Feature/Admin/DeviceRevokeTest.php`
Expected: `test_revoke_requires_a_reason` fails because the request returns 200.

- [ ] **Step 3: Make the reason required**

In `DeviceController::revoke`, change the rule to `'reason' => ['required', 'string', 'max:500']` and set `'revocation_reason' => $data['reason']` without a fallback.

- [ ] **Step 4: Run the test and the existing guard suite**

Run: `php artisan test tests/Feature/Admin/DeviceRevokeTest.php tests/Feature/Admin/GuardManagementTest.php`
Expected: PASS. `GuardManagementTest` already sends `reason => 'lost'`.

---

### Task 2: Allow dialog content and a disabled confirm action

**Files:**
- Modify: `apps/dashboard/src/components/state/ConfirmDialog.vue`
- Test: `apps/dashboard/tests/unit/confirm-dialog.spec.ts`

**Interfaces:**
- Produces: `ConfirmDialog` accepts an optional default slot rendered between the message and the audit notice, plus a `confirmDisabled?: boolean` prop that disables the confirm button.

- [ ] **Step 1: Extend the source-contract test**

Add assertions that the component contains `<slot />`, declares `confirmDisabled`, and binds `:disabled="confirmDisabled"` on the confirm button.

- [ ] **Step 2: Run the test and confirm it fails**

Run: `npm test -- tests/unit/confirm-dialog.spec.ts`
Expected: FAIL on the new assertions.

- [ ] **Step 3: Implement the slot and disabled prop**

Add `confirmDisabled?: boolean` to `defineProps`, render `<slot />` after `<p>{{ message }}</p>`, and add `:disabled="confirmDisabled"` on the confirm button. Keep the focus trap unchanged; disabled controls are already filtered out by `focusables()`.

- [ ] **Step 4: Run the test**

Run: `npm test -- tests/unit/confirm-dialog.spec.ts`
Expected: PASS.

---

### Task 3: Device page with `app_version` and typed revoke reason

**Files:**
- Modify: `apps/dashboard/src/api/admin.ts`
- Modify: `apps/dashboard/src/pages/admin/DeviceAdmin.vue`
- Test: `apps/dashboard/tests/unit/device-api.spec.ts` (create)
- Test: `apps/dashboard/tests/unit/device-admin.spec.ts` (create)

**Interfaces:**
- Consumes: `GET /api/v1/admin/devices?status=...` returning a paginator with `user`, `device_name`, `platform`, `app_version`, `status`, `last_seen_at`, `revoked_at`.
- Produces: `list(endpoint: string, params?: Record<string, unknown>)`, `revokeDevice(id: string, reason: string): Promise<void>`.

- [ ] **Step 1: Write the failing API test**

```ts
import { describe, expect, it, vi } from 'vitest';
import { api } from '../../src/api/client';
import { revokeDevice } from '../../src/api/admin';

describe('device admin API contract', () => {
  it('sends the revoke reason in the DELETE body', async () => {
    const request = vi.spyOn(api, 'delete').mockResolvedValue({} as never);

    await revokeDevice('device-1', 'Perangkat hilang');

    expect(request).toHaveBeenCalledWith('/admin/devices/device-1', {
      data: { reason: 'Perangkat hilang' },
    });
    request.mockRestore();
  });
});
```

- [ ] **Step 2: Run the test and confirm it fails**

Run: `npm test -- tests/unit/device-api.spec.ts`
Expected: FAIL because `revokeDevice` is not exported.

- [ ] **Step 3: Add the API helpers**

Extend `list` to accept optional query params via `api.get(endpoint, { params })`, and add:

```ts
export async function revokeDevice(id: string, reason: string): Promise<void> {
  await api.delete(`/admin/devices/${id}`, { data: { reason } });
}
```

- [ ] **Step 4: Write the failing page test**

Mount `DeviceAdmin` with `../../src/api/admin` mocked. Assert that a row shows `app_version`, that clicking **Revoke** opens a dialog with a `textarea`, that the confirm button is disabled while the textarea is empty, and that confirming calls `revokeDevice` with the trimmed reason.

- [ ] **Step 5: Run the test and confirm it fails**

Run: `npm test -- tests/unit/device-admin.spec.ts`
Expected: FAIL because the page still renders `AdminCrudPage` without a reason field.

- [ ] **Step 6: Replace the page**

Implement a custom page with:
- status filter (`all`, `active`, `pending`, `revoked`) calling `admin.list('/admin/devices', { status })`;
- columns: owner name, device name, platform, `app_version`, status badge text, `last_seen_at`, `revoked_at`;
- a **Revoke** action only for non-revoked rows;
- `ConfirmDialog` with `:confirm-disabled="!reason.trim()"`, a labelled `textarea` bound to `reason`, and `@confirm="revoke"`;
- success and error messages, loading/empty/error states, `.table-wrap`.

- [ ] **Step 7: Run both tests**

Run: `npm test -- tests/unit/device-api.spec.ts tests/unit/device-admin.spec.ts`
Expected: PASS.

---

### Task 4: Guard create/edit/deactivate flows

**Files:**
- Modify: `apps/dashboard/src/api/admin.ts`
- Modify: `apps/dashboard/src/pages/admin/GuardAdmin.vue`
- Test: `apps/dashboard/tests/unit/admin-workflows.spec.ts`
- Test: `apps/dashboard/tests/unit/guard-admin.spec.ts` (create)

**Interfaces:**
- Consumes: `POST /api/v1/admin/guards`, `PATCH /api/v1/admin/guards/{guard}`, `DELETE /api/v1/admin/guards/{guard}`, `POST /admin/guards/{guard}/reset-password`.
- Produces: `createGuard(payload)`, `updateGuard(id, payload)`, and a page whose create form includes password fields while the edit form does not.

- [ ] **Step 1: Write failing API tests**

Add to `admin-workflows.spec.ts`:
- `createGuard({ name, username, password, password_confirmation, employee_number })` posts exactly that body to `/admin/guards`.
- `updateGuard('guard-1', { status: 'inactive' })` patches `/admin/guards/guard-1` with only `{ status: 'inactive' }`.

- [ ] **Step 2: Run the tests and confirm they fail**

Run: `npm test -- tests/unit/admin-workflows.spec.ts`
Expected: FAIL because the functions are missing.

- [ ] **Step 3: Add the API helpers**

```ts
export type GuardPayload = {
  name?: string; username?: string; email?: string | null; phone?: string | null;
  password?: string; password_confirmation?: string; employee_number?: string;
  hired_at?: string | null; status?: 'active' | 'inactive' | 'suspended';
};
export function createGuard(body: GuardPayload): Promise<any> { return create('/admin/guards', body); }
export function updateGuard(id: string, body: Partial<GuardPayload>): Promise<any> { return update('/admin/guards', id, body); }
```

- [ ] **Step 4: Write the failing page source-contract test**

Assert the page source contains the create button, `employee_number`, `hired_at`, `status`, a create-only password field, and calls `createGuard`/`updateGuard`.

- [ ] **Step 5: Run the page test and confirm it fails**

Run: `npm test -- tests/unit/guard-admin.spec.ts`
Expected: FAIL on the new assertions.

- [ ] **Step 6: Extend the page**

Keep the existing list, reset-password, and delete behavior. Add:
- a **Tambah Satpam** button and an inline form card;
- create fields: `name`, `username`, `email`, `phone`, `password`, `password_confirmation`, `employee_number`, `hired_at`, `status`;
- edit fields: same without passwords; submit with `updateGuard(id, payload)`;
- client validation: required name/username/employee_number; password minimum 8 and confirmation match on create;
- a **Nonaktifkan** action calling `updateGuard(id, { status: 'inactive' })` behind `ConfirmDialog`;
- table columns for employee number and status; no password column.

- [ ] **Step 7: Run the dashboard tests**

Run: `npm test -- tests/unit/admin-workflows.spec.ts tests/unit/guard-admin.spec.ts tests/unit/confirm-dialog.spec.ts`
Expected: PASS.

---

### Task 5: Guard deactivation regression (backend)

**Files:**
- Modify: `apps/server/tests/Feature/Admin/GuardManagementTest.php`

**Interfaces:**
- Consumes: existing `PATCH /api/v1/admin/guards/{guard}` with `status = inactive`.
- Produces: proof that deactivation revokes tokens and active devices.

- [ ] **Step 1: Add the failing-or-pinning test**

Create a guard with a device through login, then `PATCH /admin/guards/{id}` with `{"status":"inactive"}`. Assert 200, `data.status = inactive`, the old guard token gets 401 on `/auth/me`, and the device row is `revoked`.

- [ ] **Step 2: Run it**

Run: `php artisan test tests/Feature/Admin/GuardManagementTest.php`
Expected: PASS (behavior already exists; this pins it against regressions).

---

### Task 6: Extend the API smoke script

**Files:**
- Modify: `apps/dashboard/tests/e2e/phase1-api-smoke.sh`

**Interfaces:**
- Consumes: `GUARD_DEVICE_ID` read from the guard login response; supervisor cookie jar and `refresh_csrf`.
- Produces: smoke coverage for `app_version`, 422 without reason, 200 with reason, and the revoked filter.

- [ ] **Step 1: Capture the device id after guard login**

Immediately after `check_status "guard token login" 200`, add `GUARD_DEVICE_ID="$(json_field '.device.id')"`.

- [ ] **Step 2: Add the checks after the PDF block and before logout**

```bash
refresh_csrf
request GET /api/v1/admin/devices
check_status "admin lists devices" 200
check_json "device app version exposed" '[.data[]? | select(.id == "'"$GUARD_DEVICE_ID"'")][0].app_version' '1.0.0-e2e'

refresh_csrf
request DELETE "/api/v1/admin/devices/$GUARD_DEVICE_ID" '{}'
check_status "device revoke requires reason" 422

refresh_csrf
request DELETE "/api/v1/admin/devices/$GUARD_DEVICE_ID" '{"reason":"Perangkat E2E hilang."}'
check_status "device revoke with reason" 200

refresh_csrf
request GET "/api/v1/admin/devices?status=revoked"
check_status "revoked devices can be filtered" 200
check_json "revoked device is listed" '[.data[]? | select(.id == "'"$GUARD_DEVICE_ID"'")] | length' 1
```

- [ ] **Step 3: Run the smoke script against the isolated database**

Run with the same setup used previously (`security_patrol_e2e`, API on port 8001):
`API_BASE=http://127.0.0.1:8001 ./tests/e2e/phase1-api-smoke.sh`
Expected: all checks pass, including the four new ones.

---

## Self-Review

- Coverage: gap 5 (Tasks 1, 3, 6) and gap 7 (Tasks 4, 5) each have backend/API, UI, and automated evidence.
- Type consistency: `revokeDevice(id, reason)`, `list(endpoint, params?)`, `createGuard(payload)`, `updateGuard(id, payload)` are used consistently by the page tasks and tests.
- Review Focus: empty reason (Task 1), revoked-row action (Task 3), password-on-edit (Task 4), deactivation effects (Task 5), duplicate server errors (Task 4 UI).
- Browser E2E for these two pages is deferred to the final integration plan, which already owns `phase1-browser.mjs`.
