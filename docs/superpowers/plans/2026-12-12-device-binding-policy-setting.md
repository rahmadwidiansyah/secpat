# Device Binding Policy Setting Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the one-active-device-per-guard rule an admin-editable server setting with three modes (`strict`, `replace`, `multi`), defaulting to `replace` so guards are no longer locked out when they change phones.

**Architecture:** A new `app_settings` key/value table stores the global policy. An `AppSetting` model exposes a typed `deviceBindingPolicy()`. A shared `DeviceBinder` service is called from both AuthController login and DeviceController register, replacing two duplicated blocks. A supervisor-only admin API and a Vue settings page manage the value.

**Tech Stack:** Laravel 12 / PHP 8, PostgreSQL, PHPUnit feature tests; Vue 3 + TypeScript + Vitest for the dashboard.

**Spec:** `docs/superpowers/specs/2026-12-12-device-binding-policy-setting-design.md`

## Global Constraints

- The partial unique index `devices_one_active_per_user` MUST be dropped: it makes `multi` impossible and duplicates the app check.
- `replace` is the default when the setting row is missing or invalid. Never fail open to `strict`.
- Tokens of replaced devices are kept (existing `Admin\DeviceController::revoke` behaviour) so the old phone receives `DEVICE_REVOKED`; revoke the device row and its open `device_sessions` instead.
- `ResolvesBoundDevice` is unchanged: mobile API calls still require a token bound to an active device.
- Only role `supervisor` can read or write settings.
- No commits. The working tree already holds unrelated in-flight changes.

## Review Focus

- A guard whose device row is revoked must not be able to use any mobile endpoint with the old token.
- Switching policy must affect the very next login; no cached value may survive a request.
- A missing or corrupted setting row must behave like `replace`, not crash login.
- Two simultaneous logins from different devices under `replace` must not leave two active devices.
- A non-supervisor must get 403 on both settings endpoints, and an invalid mode must get 422 without changing the stored value.

---

## File structure

- `apps/server/database/migrations/2026_12_12_000000_create_app_settings_table.php` — settings table.
- `apps/server/database/migrations/2026_12_12_000001_drop_devices_one_active_per_user_index.php` — drops the partial index.
- `apps/server/app/Enums/DeviceBindingPolicy.php` — string enum + `fromSetting`.
- `apps/server/app/Models/AppSetting.php` — read/write the policy.
- `apps/server/app/Services/DeviceBinder.php` + `DeviceBindingResult.php` — shared binding policy.
- `apps/server/app/Http/Controllers/Api/V1/Admin/AppSettingController.php` — admin API.
- `apps/server/app/Http/Controllers/Api/V1/Auth/AuthController.php`, `.../Device/DeviceController.php` — call the binder.
- `apps/server/routes/api.php` — settings routes.
- `apps/dashboard/src/api/settings.ts` — API calls.
- `apps/dashboard/src/pages/admin/SettingsAdmin.vue` — settings page.
- `apps/dashboard/src/router/index.ts`, `src/layouts/AppShell.vue` — route and nav.
- `apps/dashboard/src/pages/admin/SettingsAdmin.test.ts` (or the project's Vitest location) — component test.

---

### Task 1: Settings table, enum, and model

**Files:**
- Create: `apps/server/database/migrations/2026_12_12_000000_create_app_settings_table.php`
- Create: `apps/server/app/Enums/DeviceBindingPolicy.php`
- Create: `apps/server/app/Models/AppSetting.php`
- Test: `apps/server/tests/Feature/Admin/AppSettingsPersistenceTest.php`

**Interfaces:**
- Produces: `enum DeviceBindingPolicy: string { case Strict='strict'; case Replace='replace'; case Multi='multi'; public static function fromSetting(?string $value): self }`
- Produces: `AppSetting::DEVICE_BINDING_POLICY` (`'device_binding_policy'`), `AppSetting::deviceBindingPolicy(): DeviceBindingPolicy`, `AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy $policy, ?User $actor = null): void`
- Consumes: nothing.

- [ ] **Step 1: Write the failing test**

```php
public function test_missing_or_invalid_setting_defaults_to_replace(): void
{
    $this->assertSame(DeviceBindingPolicy::Replace, AppSetting::deviceBindingPolicy());
    AppSetting::query()->create(['key' => 'device_binding_policy', 'value' => 'nonsense']);
    $this->assertSame(DeviceBindingPolicy::Replace, AppSetting::deviceBindingPolicy());
}

public function test_policy_round_trips_and_records_actor(): void
{
    $supervisor = $this->supervisor();
    AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Multi, $supervisor);
    $this->assertSame(DeviceBindingPolicy::Multi, AppSetting::deviceBindingPolicy());
    $this->assertDatabaseHas('app_settings', [
        'key' => 'device_binding_policy',
        'value' => 'multi',
        'updated_by_user_id' => $supervisor->id,
    ]);
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && php artisan test --filter=AppSettingsPersistenceTest`
Expected: FAIL — class/table missing.

- [ ] **Step 3: Implement**

Migration: `$table->string('key')->primary();`, `$table->string('value');`, `$table->timestampTz('updated_at')->nullable();`, `$table->foreignUuid('updated_by_user_id')->nullable()->constrained('users')->nullOnDelete();`.

`AppSetting`: `$primaryKey = 'key'`, `$incrementing = false`, `$keyType = 'string'`, `public $timestamps = false;`, `$fillable = ['key','value','updated_at','updated_by_user_id']`. `deviceBindingPolicy()` reads one row and calls `DeviceBindingPolicy::fromSetting($row?->value)`. `setDeviceBindingPolicy()` uses `updateOrCreate`.

`fromSetting`: `return self::tryFrom($value ?? '') ?? self::Replace;`

- [ ] **Step 4: Run tests**

Run: `cd apps/server && php artisan test --filter=AppSettingsPersistenceTest`
Expected: PASS.

---

### Task 2: Shared DeviceBinder and policy enforcement

**Files:**
- Create: `apps/server/database/migrations/2026_12_12_000001_drop_devices_one_active_per_user_index.php`
- Create: `apps/server/app/Services/DeviceBindingResult.php`
- Create: `apps/server/app/Services/DeviceBinder.php`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Auth/AuthController.php:54-64,188-238`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Device/DeviceController.php:14-80`
- Test: `apps/server/tests/Feature/Auth/DeviceBindingPolicyTest.php`

**Interfaces:**
- Consumes: `AppSetting::deviceBindingPolicy()` from Task 1.
- Produces: `final class DeviceBindingResult { public function __construct(public Device $device, public array $replacedDeviceIds = []) {} }`
- Produces: `final class DeviceBinder { public function bind(User $user, array $data): DeviceBindingResult }`; throws `ApiException('DEVICE_REVOKED', 403)` and `ApiException('DEVICE_ALREADY_BOUND', 409)`.

- [ ] **Step 1: Write the failing test**

```php
public function test_strict_rejects_a_second_device(): void
{
    AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Strict);
    $guard = $this->guardUser();
    $this->activeDevice($guard, '11111111-1111-4111-8111-111111111111');

    $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '22222222-2222-4222-8222-222222222222'))
        ->assertStatus(409)->assertJsonPath('code', 'DEVICE_ALREADY_BOUND');
}

public function test_replace_revokes_the_old_device_and_lets_the_new_one_in(): void
{
    AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Replace);
    $guard = $this->guardUser();
    $old = $this->activeDevice($guard, '11111111-1111-4111-8111-111111111111');

    $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '22222222-2222-4222-8222-222222222222'))
        ->assertOk();

    $this->assertDatabaseHas('devices', ['id' => $old->id, 'status' => 'revoked']);
    $this->assertSame(1, Device::where('user_id', $guard->id)->where('status', 'active')->count());
}

public function test_multi_allows_two_active_devices(): void
{
    AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Multi);
    $guard = $this->guardUser();
    $this->activeDevice($guard, '11111111-1111-4111-8111-111111111111');

    $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '22222222-2222-4222-8222-222222222222'))
        ->assertOk();

    $this->assertSame(2, Device::where('user_id', $guard->id)->where('status', 'active')->count());
}

public function test_revoked_device_token_cannot_call_mobile_api(): void
{
    // Login on device A, replace it with device B, then call /api/v1/auth/me
    // with A's token -> 401 DEVICE_REVOKED.
}
```

Helpers in the test: `activeDevice(User $guard, string $uuid): Device`, `loginPayload(User $guard, string $uuid): array` (`login` => username, `password` => `password`, `device` => uuid/name).

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && php artisan test --filter=DeviceBindingPolicyTest`
Expected: FAIL for `replace`/`multi`; the DB unique index also rejects the second active row.

- [ ] **Step 3: Implement**

Migration `up()`: `DB::statement('DROP INDEX IF EXISTS devices_one_active_per_user');`; `down()` recreates it only when no duplicates exist (or omit and document). Since `RefreshDatabase` runs all migrations, the index is gone for tests.

`DeviceBinder::bind`:
1. `firstOrNew(['user_id','device_uuid'])`; revoked existing → throw `DEVICE_REVOKED`.
2. Other active devices query (`whereKeyNot` when exists).
3. Policy switch:
   - Strict: if any → throw `DEVICE_ALREADY_BOUND`.
   - Replace: inside the caller's transaction, revoke each (`status=revoked`, `revoked_at=now()`, `revocation_reason='Replaced by a new device login.'`) and revoke their open `device_sessions`; collect ids.
   - Multi: no-op.
4. Fill/save the device, revoke its own old sessions, audit `device.binding_replaced` when replaced ids are non-empty.

AuthController: `$result = DB::transaction(fn () => $binder->bind($user, $data['device'])); $device = $result->device;` and add `'replaced_device_ids' => $result->replacedDeviceIds` to the login response when non-empty. DeviceController::register calls the same binder and returns `meta.replaced_device_ids`.

- [ ] **Step 4: Run tests**

Run: `cd apps/server && php artisan test --filter=DeviceBindingPolicyTest`
Expected: PASS.

---

### Task 3: Admin settings API

**Files:**
- Create: `apps/server/app/Http/Controllers/Api/V1/Admin/AppSettingController.php`
- Modify: `apps/server/routes/api.php` (inside the supervisor admin group)
- Test: `apps/server/tests/Feature/Admin/SettingsApiTest.php`

**Interfaces:**
- Consumes: `AppSetting` from Task 1.
- Produces: `GET /api/v1/admin/settings` → `{"data":{"device_binding_policy":"replace"}}`; `PUT /api/v1/admin/settings/device-binding-policy` body `{"value":"strict|replace|multi"}` → `{"data":{"device_binding_policy":"..."}}`.

- [ ] **Step 1: Write the failing test**

```php
public function test_supervisor_can_read_and_update_the_policy(): void
{
    [, $token] = $this->supervisorWithToken();

    $this->withToken($token)->getJson('/api/v1/admin/settings')
        ->assertOk()->assertJsonPath('data.device_binding_policy', 'replace');

    $this->withToken($token)
        ->putJson('/api/v1/admin/settings/device-binding-policy', ['value' => 'strict'])
        ->assertOk()->assertJsonPath('data.device_binding_policy', 'strict');

    $this->assertDatabaseHas('app_settings', ['key' => 'device_binding_policy', 'value' => 'strict']);
}

public function test_guard_cannot_read_settings(): void
{
    [, $token] = $this->guardWithToken();
    $this->withToken($token)->getJson('/api/v1/admin/settings')->assertForbidden();
}

public function test_invalid_value_is_rejected_and_not_stored(): void
{
    [, $token] = $this->supervisorWithToken();
    $this->withToken($token)
        ->putJson('/api/v1/admin/settings/device-binding-policy', ['value' => 'nope'])
        ->assertStatus(422);
    $this->assertDatabaseMissing('app_settings', ['key' => 'device_binding_policy', 'value' => 'nope']);
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/server && php artisan test --filter=SettingsApiTest`
Expected: FAIL — 404.

- [ ] **Step 3: Implement**

`index(Request $request): JsonResponse` returns the policy value. `updateDeviceBindingPolicy(Request $request): JsonResponse` validates `['value' => ['required', Rule::enum(DeviceBindingPolicy::class)]]`, calls `AppSetting::setDeviceBindingPolicy(...)`, audits `setting.device_binding_policy_updated` with old/new, returns the new value.

Routes inside the existing `admin` supervisor group:
```php
Route::get('settings', [AppSettingController::class, 'index']);
Route::put('settings/device-binding-policy', [AppSettingController::class, 'updateDeviceBindingPolicy']);
```

- [ ] **Step 4: Run tests**

Run: `cd apps/server && php artisan test --filter=SettingsApiTest`
Expected: PASS.

---

### Task 4: Dashboard settings page

**Files:**
- Create: `apps/dashboard/src/api/settings.ts`
- Create: `apps/dashboard/src/pages/admin/SettingsAdmin.vue`
- Create: `apps/dashboard/src/pages/admin/SettingsAdmin.test.ts`
- Modify: `apps/dashboard/src/router/index.ts`
- Modify: `apps/dashboard/src/layouts/AppShell.vue`

**Interfaces:**
- Produces: `getSettings(): Promise<{ device_binding_policy: DeviceBindingPolicy }>`, `updateDeviceBindingPolicy(value: DeviceBindingPolicy): Promise<DeviceBindingPolicy>`.
- Produces: `type DeviceBindingPolicy = 'strict' | 'replace' | 'multi'`.

- [ ] **Step 1: Write the failing test**

```ts
import { mount } from '@vue/test-utils';
import { describe, expect, it, vi } from 'vitest';
import SettingsAdmin from './SettingsAdmin.vue';
import * as settingsApi from '../../api/settings';

vi.mock('../../api/settings');
vi.mocked(settingsApi.getSettings).mockResolvedValue({ device_binding_policy: 'replace' });
vi.mocked(settingsApi.updateDeviceBindingPolicy).mockResolvedValue('strict');

it('menampilkan tiga mode dan menyimpan pilihan', async () => {
  const wrapper = mount(SettingsAdmin);
  await flushPromises();
  expect(wrapper.text()).toContain('Ganti perangkat');
  expect(wrapper.text()).toContain('Multi-perangkat');

  await wrapper.find('input[value="strict"]').setValue(true);
  await wrapper.find('button[type="submit"]').trigger('submit');
  await flushPromises();
  expect(settingsApi.updateDeviceBindingPolicy).toHaveBeenCalledWith('strict');
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/dashboard && npx vitest run src/pages/admin/SettingsAdmin.test.ts`
Expected: FAIL — module missing.

- [ ] **Step 3: Implement**

`settings.ts`: `const { data } = await api.get('/admin/settings'); return data.data;` and `const { data } = await api.put('/admin/settings/device-binding-policy', { value }); return data.data.device_binding_policy;`

`SettingsAdmin.vue`: `onMounted` loads the value; three radio cards with the Indonesian copy from the spec; submit button disabled while saving; success and error banners; a `window.confirm` guard when choosing `strict`.

Router: `import SettingsAdmin ...; { path: 'admin/settings', component: SettingsAdmin }`.

AppShell nav: add under "Master data" or a new group:
```vue
<RouterLink class="nav-item" data-short="SET" to="/admin/settings">
  <Settings class="icon-sm" aria-hidden="true" /> Pengaturan
</RouterLink>
```
(import `Settings` from the same icon package already used).

- [ ] **Step 4: Run tests and build**

Run: `cd apps/dashboard && npx vitest run src/pages/admin/SettingsAdmin.test.ts && npm run build`
Expected: PASS and `vue-tsc` clean.

---

### Task 5: End-to-end verification

- [ ] Run `cd apps/server && php artisan test` → all pass.
- [ ] Run `cd apps/dashboard && npm run test` (or `npx vitest run`) → all pass.
- [ ] Run `cd apps/dashboard && npm run build` → succeeds.
- [ ] Run `cd apps/mobile && flutter test` → still 418 passing (no mobile change).
- [ ] If the local server is running, `curl` the admin settings endpoint with a supervisor session and toggle `replace` → `strict` → `replace`; confirm the value persists. Do not touch production.
