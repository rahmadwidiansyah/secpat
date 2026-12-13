# Dashboard Functional Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the supervisor dashboard operable end-to-end: every data relation is chosen from a dropdown, master data and schedules can be created/edited, and assignments can be created, edited, published, and cancelled without typing UUIDs.

**Architecture:** Keep the existing Vue 3 SPA and Laravel API. Add shared API/error/datetime helpers, harden the reusable `AdminCrudPage`, then replace the assignment/schedule UUID forms with relation-first pages. No new backend endpoints and no new npm dependencies.

**Tech Stack:** Vue 3 `<script setup>` + TypeScript, Vue Router, Axios, Vitest + `@vue/test-utils`, Playwright for browser verification, existing Laravel admin API.

**Spec:** `docs/implementation/DASHBOARD_FUNCTIONAL_REDESIGN_DESIGN.md`

## Global Constraints

- Work only under `apps/dashboard` for frontend changes; no new backend endpoints.
- Do **not** add npm dependencies.
- Do **not** commit: the working tree already contains user-owned uncommitted work. Every task ends with tests/build verification and leaves changes unstaged.
- All UI copy is Indonesian and uses the existing visual classes/tokens.
- Never require the supervisor to type a UUID. IDs may only travel inside payloads.
- Cancelling an assignment must use `DELETE /admin/assignments/{id}` (server marks it `cancelled`). Cancelling a schedule uses `PATCH /admin/schedules/{id}` with `{status:"cancelled"}`.
- Preserve test-contract strings in `src/styles.css`: `.nav-item.router-link-active`, `min-height: 44px`, `.table-wrap`, `overflow-x: auto`, `.status-chip.warn`, `.evidence-thumb`, `.filters`.
- Supervisor account management is out of scope.
- Browser verification uses only prefixed `UJI-` records and cleans them up.

## Review Focus

- **Boolean prop regression:** `AdminCrudPage` must render `Tambah` and `Edit` when the caller omits the Boolean props; a mount test must pin this.
- **Hidden server conflicts:** 422 responses such as `GUARD_SCHEDULE_OVERLAP` and `RESOURCE_IN_USE` must appear in the UI, never fail silently; `errorMessage` and the CRUD delete path must be tested.
- **Inactive relations during edit:** an existing assignment/zone using an inactive relation must still show its label in the dropdown; tests must assert inactive options are rendered and labelled.
- **Schedule time round-trip:** editing a schedule must convert ISO timestamps to local `datetime-local` values and back without shifting the clock; `toDateTimeLocal` gets a round-trip test.
- **Mobile overflow:** new filter/form/action rows must not create horizontal overflow at 390px; CSS contract plus Playwright viewport check must cover it.

---

### Task 1: Shared error, datetime, and workflow API helpers

**Files:**
- Create: `apps/dashboard/src/api/errors.ts`
- Create: `apps/dashboard/src/lib/datetime.ts`
- Modify: `apps/dashboard/src/api/admin.ts`
- Test: `apps/dashboard/tests/unit/api-errors.spec.ts`
- Test: `apps/dashboard/tests/unit/datetime.spec.ts`
- Test: `apps/dashboard/tests/unit/admin-workflows.spec.ts`

**Interfaces:**
- Consumes: existing `api` Axios instance and generic `create`/`update`/`remove` helpers in `src/api/admin.ts`.
- Produces:
  - `errorMessage(cause: unknown, fallback: string): string`
  - `toDateTimeLocal(value: string | Date | null | undefined): string`
  - `formatDateTime(value: string | Date | null | undefined, fallback = '-'): string`
  - `todayLocalDate(today?: Date): string`
  - `createSchedule(body: SchedulePayload): Promise<any>`
  - `updateSchedule(id: string, body: ScheduleUpdatePayload): Promise<any>`
  - `cancelSchedule(id: string): Promise<any>`
  - `createAssignment(body: AssignmentPayload): Promise<any>`
  - `updateAssignment(id: string, body: AssignmentUpdatePayload): Promise<any>`
  - `cancelAssignment(id: string): Promise<void>`

- [ ] **Step 1: Write the failing error-mapping test**

Create `apps/dashboard/tests/unit/api-errors.spec.ts`:

```ts
import { describe, expect, it } from 'vitest';
import { errorMessage } from '../../src/api/errors';

describe('errorMessage', () => {
  it('joins Laravel validation errors', () => {
    const cause = { response: { data: { errors: { code: ['Kode sudah dipakai.'], name: ['Nama wajib diisi.'] } } } };
    expect(errorMessage(cause, 'Gagal.')).toBe('Kode sudah dipakai. Nama wajib diisi.');
  });

  it('maps known conflict codes to Indonesian copy', () => {
    const cause = { response: { data: { code: 'GUARD_SCHEDULE_OVERLAP', message: 'overlap' } } };
    expect(errorMessage(cause, 'Gagal.')).toBe('Satpam sudah punya penugasan pada jam tersebut.');
  });

  it('falls back to the server message and then the fallback', () => {
    expect(errorMessage({ response: { data: { message: 'Server menolak.' } } }, 'Gagal.')).toBe('Server menolak.');
    expect(errorMessage(new Error('network'), 'Gagal.')).toBe('Gagal.');
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx vitest run tests/unit/api-errors.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL because `src/api/errors.ts` does not exist.

- [ ] **Step 3: Implement `errorMessage`**

Create `apps/dashboard/src/api/errors.ts`:

```ts
const CONFLICT_MESSAGES: Record<string, string> = {
  GUARD_SCHEDULE_OVERLAP: 'Satpam sudah punya penugasan pada jam tersebut.',
  INVALID_GUARD: 'Pilih satpam yang aktif.',
  ROUTE_INACTIVE: 'Rute tersebut tidak aktif.',
  SCHEDULE_CANCELLED: 'Jadwal tersebut sudah dibatalkan.',
  SCHEDULE_EMPTY: 'Tambahkan minimal satu penugasan sebelum publish.',
  RESOURCE_IN_USE: 'Data masih dipakai. Nonaktifkan saja daripada menghapus.',
};

export function errorMessage(cause: unknown, fallback: string): string {
  const data = (cause as { response?: { data?: Record<string, unknown> } })?.response?.data;
  const errors = data?.errors;
  if (errors && typeof errors === 'object') {
    const text = Object.values(errors as Record<string, unknown>).flat().filter(Boolean).join(' ');
    if (text) return text;
  }
  const code = data?.code;
  if (typeof code === 'string' && CONFLICT_MESSAGES[code]) return CONFLICT_MESSAGES[code];
  const message = data?.message;
  return typeof message === 'string' && message ? message : fallback;
}
```

- [ ] **Step 4: Write the failing datetime round-trip test**

Create `apps/dashboard/tests/unit/datetime.spec.ts`:

```ts
import { describe, expect, it } from 'vitest';
import { formatDateTime, toDateTimeLocal, todayLocalDate } from '../../src/lib/datetime';

describe('datetime helpers', () => {
  it('round-trips a local wall clock through datetime-local', () => {
    const local = new Date(2026, 11, 10, 14, 30);
    expect(toDateTimeLocal(local.toISOString())).toBe('2026-12-10T14:30');
  });

  it('returns today as a local YYYY-MM-DD date', () => {
    expect(todayLocalDate(new Date(2026, 11, 10, 23, 59))).toBe('2026-12-10');
  });

  it('formats invalid or missing values with a fallback', () => {
    expect(formatDateTime(null)).toBe('-');
    expect(formatDateTime('bukan-tanggal')).toBe('-');
  });
});
```

- [ ] **Step 5: Run the test to verify it fails**

Run: `npx vitest run tests/unit/datetime.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL because `src/lib/datetime.ts` does not exist.

- [ ] **Step 6: Implement the datetime helpers**

Create `apps/dashboard/src/lib/datetime.ts`:

```ts
export function toDateTimeLocal(value: string | Date | null | undefined): string {
  if (!value) return '';
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

export function formatDateTime(value: string | Date | null | undefined, fallback = '-'): string {
  if (!value) return fallback;
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return fallback;
  return date.toLocaleString('id-ID', { dateStyle: 'medium', timeStyle: 'short' });
}

export function todayLocalDate(today = new Date()): string {
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${today.getFullYear()}-${pad(today.getMonth() + 1)}-${pad(today.getDate())}`;
}
```

- [ ] **Step 7: Add failing API-helper assertions to `admin-workflows.spec.ts`**

Append a new `describe` block:

```ts
import { createSchedule, updateSchedule, cancelSchedule, createAssignment, updateAssignment, cancelAssignment } from '../../src/api/admin';

describe('schedule and assignment API helpers', () => {
  it('creates and patches a schedule', async () => {
    const post = vi.spyOn(api, 'post').mockResolvedValue({ data: { data: { id: 's1' } } } as never);
    const patch = vi.spyOn(api, 'patch').mockResolvedValue({ data: { data: { id: 's1' } } } as never);

    await createSchedule({ shift_id: 'sh1', duty_date: '2030-01-01' });
    await updateSchedule('s1', { notes: 'ubah' });
    await cancelSchedule('s1');

    expect(post).toHaveBeenCalledWith('/admin/schedules', { shift_id: 'sh1', duty_date: '2030-01-01' });
    expect(patch).toHaveBeenCalledWith('/admin/schedules/s1', { notes: 'ubah' });
    expect(patch).toHaveBeenCalledWith('/admin/schedules/s1', { status: 'cancelled' });
    post.mockRestore(); patch.mockRestore();
  });

  it('creates, patches, and cancels an assignment', async () => {
    const post = vi.spyOn(api, 'post').mockResolvedValue({ data: { data: { id: 'a1' } } } as never);
    const patch = vi.spyOn(api, 'patch').mockResolvedValue({ data: { data: { id: 'a1' } } } as never);
    const del = vi.spyOn(api, 'delete').mockResolvedValue({ data: {} } as never);

    await createAssignment({ schedule_id: 's1', guard_user_id: 'g1', route_id: 'r1', expected_patrol_count: 1 });
    await updateAssignment('a1', { route_id: 'r2' });
    await cancelAssignment('a1');

    expect(post).toHaveBeenCalledWith('/admin/assignments', { schedule_id: 's1', guard_user_id: 'g1', route_id: 'r1', expected_patrol_count: 1 });
    expect(patch).toHaveBeenCalledWith('/admin/assignments/a1', { route_id: 'r2' });
    expect(del).toHaveBeenCalledWith('/admin/assignments/a1');
    post.mockRestore(); patch.mockRestore(); del.mockRestore();
  });
});
```

- [ ] **Step 8: Run the tests to verify the API assertions fail**

Run: `npx vitest run tests/unit/admin-workflows.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL because the helper exports do not exist.

- [ ] **Step 9: Implement the API helpers in `src/api/admin.ts`**

Append exact types and functions:

```ts
export type SchedulePayload = {
  shift_id: string; duty_date: string;
  starts_at?: string | null; ends_at?: string | null;
  early_start_minutes?: number; late_grace_minutes?: number;
  notes?: string | null; status?: 'draft' | 'published';
};
export type ScheduleUpdatePayload = {
  starts_at?: string; ends_at?: string;
  early_start_minutes?: number; late_grace_minutes?: number;
  notes?: string | null; status?: 'draft' | 'published' | 'cancelled';
};
export type AssignmentPayload = {
  schedule_id: string; guard_user_id: string; route_id: string; expected_patrol_count?: number;
};
export type AssignmentUpdatePayload = {
  route_id?: string; expected_patrol_count?: number;
  status?: 'assigned' | 'accepted' | 'cancelled' | 'completed';
};

export async function createSchedule(body: SchedulePayload): Promise<any> { return create('/admin/schedules', body); }
export async function updateSchedule(id: string, body: ScheduleUpdatePayload): Promise<any> { return update('/admin/schedules', id, body); }
export async function cancelSchedule(id: string): Promise<any> { return update('/admin/schedules', id, { status: 'cancelled' }); }
export async function createAssignment(body: AssignmentPayload): Promise<any> { return create('/admin/assignments', body); }
export async function updateAssignment(id: string, body: AssignmentUpdatePayload): Promise<any> { return update('/admin/assignments', id, body); }
export async function cancelAssignment(id: string): Promise<void> { await remove('/admin/assignments', id); }
```

- [ ] **Step 10: Run all three tests**

Run: `npx vitest run tests/unit/api-errors.spec.ts tests/unit/datetime.spec.ts tests/unit/admin-workflows.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS (all three files).

- [ ] **Step 11: Do not commit**

Leave the new files and edits in the working tree. Continue to Task 2.

---

### Task 2: Harden `AdminCrudPage` (Boolean defaults, configurable fields, safe payload, visible errors)

**Files:**
- Create: `apps/dashboard/src/types/admin.ts`
- Modify: `apps/dashboard/src/components/admin/AdminCrudPage.vue`
- Test: `apps/dashboard/tests/unit/admin-crud-page.spec.ts`

**Interfaces:**
- Consumes: `errorMessage(cause, fallback)` from Task 1 and `admin.list/create/update/remove`.
- Produces:
  - `AdminFieldOption = { value: string | number | boolean; label: string; disabled?: boolean }`
  - `AdminField = { key: string; label: string; type?: 'text' | 'textarea' | 'number' | 'date' | 'time' | 'checkbox' | 'select'; required?: boolean; options?: AdminFieldOption[]; defaultValue?: string | number | boolean | null; placeholder?: string; help?: string; min?: number; max?: number; step?: number }`
  - `AdminColumn = string | { key: string; label?: string; format?: (row: Record<string, any>) => string }`
  - Props: `{ endpoint: string; title: string; fields: AdminField[]; columns: AdminColumn[]; allowDelete?: boolean; allowCreate?: boolean; allowUpdate?: boolean }` with defaults `allowDelete: false`, `allowCreate: true`, `allowUpdate: true`.

- [ ] **Step 1: Write the failing mount/regression test**

Create `apps/dashboard/tests/unit/admin-crud-page.spec.ts`:

```ts
import { flushPromises, mount } from '@vue/test-utils';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import * as admin from '../../src/api/admin';
import AdminCrudPage from '../../src/components/admin/AdminCrudPage.vue';

vi.mock('../../src/api/admin', () => ({
  list: vi.fn(),
  create: vi.fn(),
  update: vi.fn(),
  remove: vi.fn(),
}));

const baseProps = {
  endpoint: '/admin/buildings',
  title: 'Gedung',
  fields: [
    { key: 'code', label: 'Kode', required: true },
    { key: 'name', label: 'Nama', required: true },
    { key: 'is_active', label: 'Aktif', type: 'checkbox' as const, defaultValue: true },
  ],
  columns: ['code', 'name'],
};

describe('AdminCrudPage', () => {
  beforeEach(() => {
    vi.mocked(admin.list).mockResolvedValue([{ id: 'b1', building_id: 'b1', building_name: 'Gedung Utama', code: 'BLD', name: 'Gedung', is_active: true }]);
    vi.mocked(admin.create).mockResolvedValue({});
    vi.mocked(admin.update).mockResolvedValue({});
    vi.mocked(admin.remove).mockResolvedValue(undefined);
  });

  it('renders Tambah and Edit when Boolean props are omitted', async () => {
    const wrapper = mount(AdminCrudPage, { props: baseProps });
    await flushPromises();
    const labels = wrapper.findAll('button').map(button => button.text());
    expect(labels).toContain('Tambah');
    expect(labels).toContain('Edit');
  });

  it('honours explicit allowCreate/allowUpdate/allowDelete flags', async () => {
    const wrapper = mount(AdminCrudPage, { props: { ...baseProps, allowCreate: false, allowUpdate: false, allowDelete: true } });
    await flushPromises();
    const labels = wrapper.findAll('button').map(button => button.text());
    expect(labels).not.toContain('Tambah');
    expect(labels).not.toContain('Edit');
    expect(labels).toContain('Hapus');
  });

  it('sends only configured field keys and applies create defaults', async () => {
    const wrapper = mount(AdminCrudPage, { props: baseProps });
    await flushPromises();
    await wrapper.findAll('button').find(button => button.text() === 'Tambah')!.trigger('click');
    const inputs = wrapper.findAll('input');
    await inputs[0].setValue('UJI-01');
    await inputs[1].setValue('Gedung Uji');
    await wrapper.find('form').trigger('submit');
    await flushPromises();
    expect(admin.create).toHaveBeenCalledWith('/admin/buildings', { code: 'UJI-01', name: 'Gedung Uji', is_active: true });
  });

  it('shows server validation errors instead of failing silently', async () => {
    vi.mocked(admin.create).mockRejectedValue({ response: { data: { errors: { code: ['Kode sudah dipakai.'] } } } });
    const wrapper = mount(AdminCrudPage, { props: baseProps });
    await flushPromises();
    await wrapper.findAll('button').find(button => button.text() === 'Tambah')!.trigger('click');
    await wrapper.findAll('input')[0].setValue('BLD');
    await wrapper.findAll('input')[1].setValue('Gedung');
    await wrapper.find('form').trigger('submit');
    await flushPromises();
    expect(wrapper.text()).toContain('Kode sudah dipakai.');
  });

  it('renders column formatters for related labels', async () => {
    const wrapper = mount(AdminCrudPage, {
      props: {
        ...baseProps,
        columns: [{ key: 'building_id', label: 'Gedung', format: (row: any) => row.building_name ?? row.building_id }],
      },
    });
    await flushPromises();
    expect(wrapper.text()).toContain('Gedung Utama');
  });

  it('shows a delete conflict instead of failing silently', async () => {
    vi.mocked(admin.remove).mockRejectedValue({ response: { data: { code: 'RESOURCE_IN_USE' } } });
    const wrapper = mount(AdminCrudPage, { props: { ...baseProps, allowDelete: true } });
    await flushPromises();
    await wrapper.findAll('button').find(button => button.text() === 'Hapus')!.trigger('click');
    await wrapper.find('.dialog button.danger').trigger('click');
    await flushPromises();
    expect(wrapper.text()).toContain('Nonaktifkan saja');
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx vitest run tests/unit/admin-crud-page.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL on the first test because `Tambah`/`Edit` are not rendered.

- [ ] **Step 3: Create shared admin field/column types**

Create `apps/dashboard/src/types/admin.ts` with the `AdminFieldOption`, `AdminField`, and `AdminColumn` types exactly as listed in Interfaces.

- [ ] **Step 4: Implement the component changes**

In `AdminCrudPage.vue`:
- Import `withDefaults` from `vue`, `errorMessage` from `../../api/errors`, and the three types from `../../types/admin`.
- Replace the local `Field` type with `AdminField`/`AdminColumn`.
- Wrap `defineProps` in `withDefaults(..., { allowDelete: false, allowCreate: true, allowUpdate: true })`.
- `startCreate()` builds `form.value` from each field's `defaultValue`; checkbox defaults to `false` when unspecified.
- `save()` builds payload by iterating `props.fields` and including only `field.key`; checkbox values are cast with `Boolean`.
- Catch save/delete errors with `errorMessage(cause, 'Gagal menyimpan. Periksa isian dan izin.')` and store the text in `validation`/a `notice` ref.
- Render fields by type: `select` with options, `textarea`, checkbox with label, otherwise `<input :type="field.type || 'text'">` plus `min`/`max`/`step`/`placeholder`.
- Resolve columns with `columnLabel` and `columnValue`; if a column is an object with `format`, call it.
- Keep the existing `ConfirmDialog`, `.table-wrap`, empty/error/loading states.

- [ ] **Step 5: Run the component test until it passes**

Run: `npx vitest run tests/unit/admin-crud-page.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS (6 tests).

- [ ] **Step 6: Run the existing dashboard suite for regressions**

Run: `npm test -- --run`
Workdir: `apps/dashboard`
Expected: PASS (all prior 20 files plus the new files).

- [ ] **Step 7: Do not commit**

Leave changes in the working tree.

---

### Task 3: Building, Zone, and Shift pages use the hardened CRUD component

**Files:**
- Modify: `apps/dashboard/src/pages/admin/BuildingAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/ZoneAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/ShiftAdmin.vue`
- Test: `apps/dashboard/tests/unit/master-data-admin.spec.ts`

**Interfaces:**
- Consumes: `AdminCrudPage`, `AdminField`, `AdminColumn` from Tasks 2; `admin.list('/admin/buildings', { per_page: 200 })`.
- Produces: three pages with full create/edit/delete contracts and relation labels.

- [ ] **Step 1: Write the failing page contracts**

Create `apps/dashboard/tests/unit/master-data-admin.spec.ts`:

```ts
import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const read = (file: string) => readFileSync(resolve(process.cwd(), 'src/pages/admin', file), 'utf8');
const building = read('BuildingAdmin.vue');
const zone = read('ZoneAdmin.vue');
const shift = read('ShiftAdmin.vue');

describe('master data admin pages', () => {
  it('buildings expose description and active state', () => {
    for (const token of ["key: 'description'", "key: 'is_active'", "type: 'textarea'", "type: 'checkbox'"]) {
      expect(building).toContain(token);
    }
  });

  it('zones choose a building by dropdown and show its label', () => {
    expect(zone).toContain("key: 'building_id'");
    expect(zone).toContain("type: 'select'");
    expect(zone).toContain("admin.list('/admin/buildings'");
    expect(zone).toContain('floor_label');
    expect(zone).toContain('building?.name');
    expect(zone).not.toContain('Building ID');
  });

  it('shifts use time inputs and expose midnight crossing', () => {
    expect(shift).toContain("type: 'time'");
    expect(shift).toContain('crosses_midnight');
    expect(shift).toContain('is_active');
    expect(shift).not.toContain('Starts At');
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx vitest run tests/unit/master-data-admin.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL because the pages still use the old one-line configs.

- [ ] **Step 3: Implement `BuildingAdmin.vue`**

Use `<script setup>` with `AdminCrudPage`; import `type AdminField`/`AdminColumn` and declare `const fields: AdminField[] = [...]` so the `type` literals stay narrow. Fields: `code` (required), `name` (required), `description` (textarea), `is_active` (checkbox, `defaultValue: true`). Columns: `code`, `name`, `{ key: 'zones_count', label: 'Zona' }`, `{ key: 'is_active', label: 'Status', format: row => row.is_active ? 'Aktif' : 'Nonaktif' }`. Keep `allow-delete`.

- [ ] **Step 4: Implement `ZoneAdmin.vue`**

Use `<script setup>` with `ref`, `computed`, `onMounted`, `admin`, `AdminCrudPage`. Load buildings with `admin.list('/admin/buildings', { per_page: 200 })` into a `buildings` ref. Define typed `AdminField[]`:
- `building_id` select (required) with options `${code} — ${name}`, disabled when `is_active === false` and labelled `(nonaktif)`.
- `code`, `name` required.
- `floor_label`, `description` textarea.
- `is_active` checkbox default true.
Columns: building name via `row.building?.name ?? buildingOptions.find(...)?.label`, `code`, `name`, `floor_label`, active status. Keep `allow-delete`.

- [ ] **Step 5: Implement `ShiftAdmin.vue`**

Fields: `code`, `name`, `starts_at` (`time`, required), `ends_at` (`time`, required), `crosses_midnight` checkbox, `is_active` checkbox default true. Declare `const fields: AdminField[] = [...]`. Columns: `code`, `name`, `{ key: 'starts_at', format: v => String(v).slice(0,5) }`, matching ends, active status. Keep `allow-delete`.

- [ ] **Step 6: Run the contract test**

Run: `npx vitest run tests/unit/master-data-admin.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS (3 tests).

- [ ] **Step 7: Do not commit**

---

### Task 4: Schedule page supports create, edit, publish, cancel, and handoff to assignments

**Files:**
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`
- Test: `apps/dashboard/tests/unit/schedule-admin.spec.ts`

**Interfaces:**
- Consumes: `createSchedule`, `updateSchedule`, `cancelSchedule`, `publishSchedule` from `src/api/admin`; `toDateTimeLocal`, `formatDateTime`, `todayLocalDate` from `src/lib/datetime`; `errorMessage`.
- Produces: a page whose create form exposes `shift_id` (select), `duty_date` (date), optional `starts_at`/`ends_at`, grace minutes, and notes; edit form keeps shift/date read-only; each row links to `/admin/assignments?schedule_id=<id>`.

- [ ] **Step 1: Write the failing page contract**

Create `apps/dashboard/tests/unit/schedule-admin.spec.ts`:

```ts
import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/ScheduleAdmin.vue'), 'utf8');
const api = readFileSync(resolve(process.cwd(), 'src/api/admin.ts'), 'utf8');

describe('ScheduleAdmin contract', () => {
  it('offers the full schedule workflow', () => {
    for (const token of ['Tambah jadwal', 'createSchedule', 'updateSchedule', 'cancelSchedule', 'publishSchedule', 'Atur penugasan', 'Batalkan']) {
      expect(page).toContain(token);
    }
  });

  it('chooses a shift instead of typing an id', () => {
    expect(page).toContain('v-model="form.shift_id"');
    expect(page).toContain("type: 'date'");
    expect(page).not.toContain('Schedule ID');
  });

  it('shows relation labels, counts, and status chips', () => {
    expect(page).toContain('s.shift?.name');
    expect(page).toContain('assignments_count');
    expect(page).toContain('status-chip');
  });

  it('links a schedule to the assignment page', () => {
    expect(page).toContain('query: { schedule_id');
    expect(api).toContain("update('/admin/schedules', id, { status: 'cancelled' })");
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx vitest run tests/unit/schedule-admin.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL.

- [ ] **Step 3: Implement the page state and loading**

Use `rows`, `shifts`, `loading`, `error`, `message`, `editor` (`false | 'create' | row`), `form`, `confirmCancel`, `submitting`. Load schedules and shifts in parallel with `per_page: 200`. Form shape:

```ts
{ shift_id: '', duty_date: todayLocalDate(), starts_at: '', ends_at: '', early_start_minutes: 0, late_grace_minutes: 0, notes: '' }
```

`startCreate()` resets with `todayLocalDate()`. `startEdit(row)` copies `shift_id`, `duty_date` from `row.duty_date.slice(0,10)`, `toDateTimeLocal(row.starts_at/ends_at)`, grace values, notes.

- [ ] **Step 4: Implement save, publish, and cancel**

- `save()` validates `shift_id` and `duty_date`; for create calls `createSchedule` with `shift_id`, `duty_date`, grace, notes, and includes `starts_at`/`ends_at` as `new Date(value).toISOString()` only when both are filled. For edit calls `updateSchedule` with only time/grace/notes keys.
- `publish(row)` calls `publishSchedule`; on 422 `errorMessage` shows the message.
- `cancel(row)` after `ConfirmDialog` calls `cancelSchedule`.
- Any error goes through `errorMessage(cause, 'Gagal memproses jadwal.')`.

- [ ] **Step 5: Implement the template**

- Topbar: `Jadwal` + `Tambah jadwal`.
- Table columns: Tanggal (`duty_date` date only), Shift (`s.shift?.code — s.shift?.name`), Jam (`formatDateTime(starts_at)`–`formatDateTime(ends_at)`), Penugasan (`s.assignments_count ?? s.assignments?.length ?? 0`), Status (`<span :class="['status-chip', 'st-'+s.status]">`), Aksi.
- Actions: `Edit`; `Publish` only when `status === 'draft'`; `<RouterLink :to="{ path: '/admin/assignments', query: { schedule_id: s.id } }">Atur penugasan</RouterLink>`; `Batalkan` when status is `draft` or `published`.
- Editor card: shift select (disabled when editing), date input (disabled when editing), optional datetime-local fields with help text "Kosongkan untuk mengikuti jam shift", grace numbers, notes textarea, Batal/Simpan.
- Confirm dialog for cancellation.

- [ ] **Step 6: Run the contract test**

Run: `npx vitest run tests/unit/schedule-admin.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS (4 tests).

- [ ] **Step 7: Do not commit**

---

### Task 5: Assignment page uses schedule/guard/route dropdowns with edit and cancel

**Files:**
- Modify: `apps/dashboard/src/pages/admin/AssignmentAdmin.vue`
- Test: `apps/dashboard/tests/unit/assignment-admin.spec.ts`

**Interfaces:**
- Consumes: `createAssignment`, `updateAssignment`, `cancelAssignment`; `errorMessage`; `formatDateTime`; `admin.list`; `useRoute`.
- Produces: create form with `form.schedule_id`, `form.guard_user_id`, `form.route_id` selects and a read-only window preview; edit form for route/count; table showing `guard_user`, `route`, `schedule.shift`, status, actions; query prefill from `?schedule_id=`.

- [ ] **Step 1: Write the failing page contract**

Create `apps/dashboard/tests/unit/assignment-admin.spec.ts`:

```ts
import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/AssignmentAdmin.vue'), 'utf8');

describe('AssignmentAdmin contract', () => {
  it('uses dropdowns for all relations', () => {
    for (const model of ['form.schedule_id', 'form.guard_user_id', 'form.route_id']) {
      expect(page).toContain(`v-model="${model}"`);
    }
    expect(page).toContain('admin.list(\'/admin/schedules\'');
    expect(page).toContain('admin.list(\'/admin/guards\'');
    expect(page).toContain('admin.list(\'/admin/routes\'');
    expect(page).not.toContain('Guard user ID');
    expect(page).not.toContain('Route ID');
  });

  it('prefills the schedule from the query string', () => {
    expect(page).toContain('route.query.schedule_id');
  });

  it('shows human-readable relations and supports edit/cancel', () => {
    for (const token of ['a.guard_user?.name', 'a.route?.code', 'a.schedule?.shift?.name', 'updateAssignment', 'cancelAssignment', 'Batalkan']) {
      expect(page).toContain(token);
    }
  });

  it('shows the schedule window read-only instead of manual times', () => {
    expect(page).toContain('window_start_at');
    expect(page).toContain('window_end_at');
    expect(page).not.toContain('v-model="form.window_start_at"');
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx vitest run tests/unit/assignment-admin.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL.

- [ ] **Step 3: Implement loading and query prefill**

Load in parallel:
- `/admin/assignments` with `per_page: 100` plus current filter params
- `/admin/schedules` with `per_page: 200`
- `/admin/guards` with `per_page: 100`
- `/admin/routes` with `per_page: 200`

Read `route.query.schedule_id` and prefill `form.schedule_id` when it matches a schedule.

- [ ] **Step 4: Implement form state and derived options**

State: `form = { schedule_id, guard_user_id, route_id, expected_patrol_count: 1 }`, `editing` (`null` for create or the assignment row), `confirmCancel`, `filters = { schedule_id: '', status: '' }`.

Derived:
- `selectedSchedule` finds by `form.schedule_id`.
- `scheduleOptions` excludes `cancelled` schedules for new assignments but always includes the schedule currently being edited/displayed.
- Guard options include all guards but label inactive ones `(nonaktif)` and disable them for new picks.
- Route options include all routes but label inactive ones `(nonaktif)` and disable them for new picks.

- [ ] **Step 5: Implement save, edit, cancel, and filters**

- Create: validate three IDs; call `createAssignment` with `schedule_id`, `guard_user_id`, `route_id`, `expected_patrol_count`.
- Edit: only `route_id` and `expected_patrol_count` are editable; call `updateAssignment`.
- Cancel: `ConfirmDialog` → `cancelAssignment`; server marks cancelled.
- Filters call `load()` with `{ schedule_id, status }` omitting empty strings.
- All errors use `errorMessage(cause, 'Gagal memproses penugasan.')`.

- [ ] **Step 6: Implement the template**

- Topbar: `Penugasan` + `Tambah penugasan`.
- Filter row (`.filters`): schedule select (all schedules, labelled date + shift), status select (Semua/assigned/accepted/completed/cancelled).
- Table: Jadwal (`a.schedule?.duty_date` + shift), Satpam (`a.guard_user?.name`), Rute (`a.route?.code — a.route?.name`), Jendela (`formatDateTime(window_start_at)`–`formatDateTime(window_end_at)`), Status chip, Aksi (`Edit`, `Batalkan` when not cancelled).
- Form card: schedule select (disabled when editing), guard select (disabled when editing), route select, expected count, read-only window preview `formatDateTime(selectedSchedule.starts_at)`–`ends_at`, Batal/Simpan.
- Confirm dialog for cancel.

- [ ] **Step 7: Run the contract test**

Run: `npx vitest run tests/unit/assignment-admin.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS (4 tests).

- [ ] **Step 8: Do not commit**

---

### Task 6: Report filters use building/route/guard dropdowns

**Files:**
- Modify: `apps/dashboard/src/pages/admin/ReportsPage.vue`
- Test: `apps/dashboard/tests/unit/reports.spec.ts`

**Interfaces:**
- Consumes: `admin.list('/admin/buildings' | '/admin/routes' | '/admin/guards', { per_page: 200 })`.
- Produces: `buildings`, `routes`, `guards` refs; selects bound to `filters.building_id`, `filters.route_id`, `filters.guard_user_id` with a "Semua" empty option.

- [ ] **Step 1: Extend the failing report contract**

Append to `reports.spec.ts`:

```ts
it('uses relational dropdowns instead of UUID text inputs', () => {
  expect(page).toContain("admin.list('/admin/buildings'");
  expect(page).toContain("admin.list('/admin/routes'");
  expect(page).toContain("admin.list('/admin/guards'");
  expect(page).toContain('v-model="filters.building_id"');
  expect(page).toContain('v-model="filters.route_id"');
  expect(page).toContain('v-model="filters.guard_user_id"');
  expect(page).not.toContain('placeholder="UUID gedung"');
  expect(page).not.toContain('placeholder="UUID rute"');
  expect(page).not.toContain('placeholder="UUID satpam"');
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx vitest run tests/unit/reports.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL.

- [ ] **Step 3: Implement option loading**

Import `onMounted` and `* as admin`. Add `buildings`, `routes`, `guards` refs. On mount, call `Promise.allSettled` for the three lists with `{ per_page: 200 }`; use an empty array for a failed request. For guards add `status: 'active'`.

- [ ] **Step 4: Replace the three inputs with selects**

- `Gedung` select: `<option value="">Semua gedung</option>` then `${code} — ${name}`.
- `Rute` select: `<option value="">Semua rute</option>` then `${code} — ${name}`.
- `Satpam` select: `<option value="">Semua satpam</option>` then `${name} (${username})`.
- Keep `building_id`, `route_id`, `guard_user_id` in the filter object and `activeFilters()`.

- [ ] **Step 5: Run the report test**

Run: `npx vitest run tests/unit/reports.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS (5 tests).

- [ ] **Step 6: Do not commit**

---

### Task 7: Incident assignment uses an active-guard dropdown

**Files:**
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue`
- Test: `apps/dashboard/tests/unit/incident-detail.spec.ts`

**Interfaces:**
- Consumes: `list as listAdmin` from `src/api/admin`; `Incident.assignments` with `assigned_to_user_id`.
- Produces: `guards` ref, `availableGuards` computed (excludes already assigned), `guardName(id)` helper, select bound to `assigned`.

- [ ] **Step 1: Extend the failing incident contract**

Append to `incident-detail.spec.ts`:

```ts
it('assigns an incident through an active-guard dropdown', () => {
  expect(page).toContain("listAdmin('/admin/guards'");
  expect(page).toContain('status: \'active\'');
  expect(page).toContain('Pilih satpam');
  expect(page).toContain('availableGuards');
  expect(page).toContain('v-model="assigned"');
  expect(page).not.toContain('User ID satpam');
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx vitest run tests/unit/incident-detail.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL.

- [ ] **Step 3: Implement guard loading and assignment**

- Change the admin import to `import { uploadMedia, list as listAdmin } from '../api/admin';`.
- Add `guards = ref<Array<{ id: string; name: string; status: string }>>([])`.
- In `onMounted`, after loading incident/priorities, call `listAdmin('/admin/guards', { status: 'active', per_page: 100 })` and store the result.
- Add `availableGuards = computed(() => guards.value.filter(guard => !inc.value?.assignments?.some(item => item.assigned_to_user_id === guard.id)))`.
- `doAssign()` requires `assigned.value` and calls `assign(inc.value.id, assigned.value)`.

- [ ] **Step 4: Replace the assignment section in the template**

```html
<section>
  <h2>Penugasan</h2>
  <p v-if="!guards.length">Belum ada satpam aktif. Tambahkan satpam terlebih dahulu.</p>
  <div v-else class="inline-form">
    <label>Satpam
      <select v-model="assigned">
        <option value="">Pilih satpam</option>
        <option v-for="guard in availableGuards" :key="guard.id" :value="guard.id">{{ guard.name }}</option>
      </select>
    </label>
    <button type="button" class="secondary" :disabled="!assigned || submitting" @click="doAssign">Tambah penugasan</button>
  </div>
  <ul v-if="inc.assignments?.length">
    <li v-for="item in inc.assignments" :key="item.id">{{ guardName(item.assigned_to_user_id) }} — {{ item.status }}</li>
  </ul>
</section>
```

`guardName(id)` returns the matching guard name or `id`.

- [ ] **Step 5: Run the incident test and the existing suite**

Run: `npx vitest run tests/unit/incident-detail.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS.

- [ ] **Step 6: Do not commit**

---

### Task 8: Supporting styles and whole-suite verification

**Files:**
- Modify: `apps/dashboard/src/styles.css`
- Test: `apps/dashboard/tests/unit/responsive-contract.spec.ts`
- Test: all dashboard tests + production build.

**Interfaces:**
- Consumes: the markup from Tasks 3–7.
- Produces: reusable `.row-actions`, `.inline-form`, `.field-help`, `.form-span`, and status chip variants `.st-draft`, `.st-published`, `.st-cancelled`, `.st-completed`, `.st-assigned`, `.st-accepted`.

- [ ] **Step 1: Add failing style contracts**

Append to `responsive-contract.spec.ts`:

```ts
it('styles relational forms, row actions, and schedule status chips', () => {
  for (const token of ['.row-actions', '.inline-form', '.field-help', '.st-published', '.st-cancelled']) {
    expect(styles).toContain(token);
  }
});
```

- [ ] **Step 2: Run it to verify it fails**

Run: `npx vitest run tests/unit/responsive-contract.spec.ts`
Workdir: `apps/dashboard`
Expected: FAIL.

- [ ] **Step 3: Implement the styles**

Add near the existing table/form rules:
- `.row-actions { display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }`
- `.row-actions a { display: inline-flex; align-items: center; min-height: 36px; }`
- `.inline-form { display: flex; flex-wrap: wrap; gap: 10px; align-items: end; }`
- `.inline-form label { flex: 1 1 240px; }`
- `.field-help { color: var(--sp-text-muted); font-size: 11.5px; font-weight: 500; }`
- `.form-span { grid-column: 1 / -1; }`
- Status variants using existing chips: draft slate, published blue, cancelled red, completed green, assigned blue, accepted green. Keep `.status-chip.warn` untouched.
- At `max-width: 700px`, ensure `.row-actions` and `.inline-form` wrap and actions stretch: `.inline-form > button, .row-actions > button { flex: 1 1 auto; }`.

- [ ] **Step 4: Run the style test**

Run: `npx vitest run tests/unit/responsive-contract.spec.ts`
Workdir: `apps/dashboard`
Expected: PASS.

- [ ] **Step 5: Run the full test suite**

Run: `npm test -- --run`
Workdir: `apps/dashboard`
Expected: PASS, including the new `api-errors`, `datetime`, `admin-crud-page`, `master-data-admin`, `schedule-admin`, and `assignment-admin` files.

- [ ] **Step 6: Run the production build**

Run: `npm run build`
Workdir: `apps/dashboard`
Expected: `vue-tsc --noEmit` and `vite build` succeed with exit code 0.

- [ ] **Step 7: Do not commit**

---

### Task 9: Browser acceptance, cleanup, and documentation

**Files:**
- Create: `apps/dashboard/tests/e2e/functional-redesign.mjs`
- Modify: `docs/implementation/DASHBOARD_FUNCTIONAL_REDESIGN_DESIGN.md` (append verification results)
- Evidence: `/tmp/opencode/secpat-functional-redesign/*.png`

**Interfaces:**
- Consumes: running dashboard/API (default `http://127.0.0.1:5175`), supervisor credentials, Playwright.
- Produces: a repeatable acceptance script with prefixed `UJI-` data and a cleanup SQL block documented in the design doc.

- [ ] **Step 1: Write the acceptance script**

Create `apps/dashboard/tests/e2e/functional-redesign.mjs` modeled on `tests/e2e/phase1-browser.mjs`:
- Env: `BASE_URL` (default `http://127.0.0.1:5175`), `SUPERVISOR_USERNAME` (default `supervisor`), `SUPERVISOR_PASSWORD` (default `Supervisor#123`), `ARTIFACTS`.
- Helper `step(name, fn)` logs PASS/FAIL and accumulates exit code.
- Login, then:

1. **Gedung:** open `/admin/buildings`, click `Tambah`, create `UJI-GEDUNG` / `Gedung UJI`, assert row; click `Edit`, rename to `Gedung UJI Edit`, save, assert; keep the building for the zone step.
2. **Zona:** open `/admin/zones`, create `UJI-ZONE` in `UJI-GEDUNG` using the building select, assert the table shows `Gedung UJI Edit` (not a UUID); delete the zone and confirm.
3. **Shift:** open `/admin/shifts`, create `UJI-SHIFT` 23:00–23:30, assert; edit end to 23:45, assert; keep for the schedule step.
4. **Jadwal & penugasan:** open `/admin/schedules`, create a draft on `2030-01-01` with `UJI-SHIFT` and notes `UJI-REDESIGN`; assert row; click `Atur penugasan`; assert the assignment form is prefilled; select the first active guard and first route; submit; assert the assignment row shows a name, not a UUID; go back to `/admin/schedules`, click `Publish`, assert status `published`; click `Batalkan` and confirm, assert `cancelled`.
5. **Laporan:** open `/admin/reports`, assert the building/route/guard selects exist, choose the first non-empty option of each, click `Terapkan`, assert no error notice.
6. **Insiden:** open `/incidents`, open the first incident, assert the assignment select with `Pilih satpam` exists and contains at least one active guard.
7. **Overflow:** for `/overview`, `/admin/buildings`, `/admin/assignments`, `/admin/schedules`, `/admin/reports`, assert `document.documentElement.scrollWidth <= window.innerWidth + 1` at 1440×900 and at 390×844.
8. Screenshot each key page under `ARTIFACTS`.

- [ ] **Step 2: Rebuild and restart the dashboard container**

Run:
```bash
set -a; . apps/server/.env; set +a
API_PORT=8000 DASHBOARD_PORT=5175 MINIO_ROOT_USER=secpat-minio MINIO_ROOT_PASSWORD=secpat-minio-pass \
  docker compose -f infra/docker/compose.production.yaml up -d --build dashboard
```
Expected: container `security-patrol-dashboard-1` starts; `curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:5175/` prints `200`.

- [ ] **Step 3: Run the acceptance script**

Run: `node tests/e2e/functional-redesign.mjs`
Workdir: `apps/dashboard`
Expected: every `PASS` line; exit code 0. If a step fails, fix the page and rerun from Step 2.

- [ ] **Step 4: Verify the public tunnel**

Use a Playwright login to `https://secpat.widify.cyou` and assert it reaches `/overview`; capture one screenshot. This proves the same-origin API proxy still works.

- [ ] **Step 5: Clean up the test data**

Run the documented SQL (adjust the container/user if the environment differs):
```sql
DELETE FROM schedule_assignments WHERE schedule_id IN (SELECT id FROM patrol_schedules WHERE notes = 'UJI-REDESIGN');
DELETE FROM patrol_schedules WHERE notes = 'UJI-REDESIGN';
DELETE FROM zones WHERE code = 'UJI-ZONE';
DELETE FROM buildings WHERE code = 'UJI-GEDUNG';
DELETE FROM shifts WHERE code = 'UJI-SHIFT';
```
Expected: only `UJI-` rows are removed; demo data remains. Reopen `/admin/buildings`, `/admin/zones`, `/admin/shifts` and confirm no `UJI-` rows remain.

- [ ] **Step 6: Append the verification report to the design doc**

Add a "Hasil verifikasi" section with:
- test counts from `npm test`,
- build result,
- each acceptance step result,
- tunnel result,
- screenshot directory,
- cleanup confirmation and any residual risk.

- [ ] **Step 7: Do not commit**

---

## Self-Review Notes

- **Spec coverage:** Every design section maps to a task: shared helpers (Task 1), CRUD bug/fields (Task 2), Gedung/Zona/Shift (Task 3), Jadwal (Task 4), Penugasan (Task 5), Laporan (Task 6), Insiden (Task 7), styles/build (Task 8), browser/tunnel/cleanup/docs (Task 9).
- **Type consistency:** `AdminField`/`AdminColumn` are defined once in Task 2 and used by ZoneAdmin; `errorMessage`, datetime helpers, and schedule/assignment helpers are defined in Task 1 before any page consumes them; API relation keys use the verified `guard_user`, `route`, `schedule`, `shift` names.
- **Review Focus coverage:** Boolean regression → Task 2 mount test; hidden conflicts → Task 1 error test and Task 2 delete/save error rendering; inactive relations → Task 3 and Task 5 option labelling; time round-trip → Task 1 datetime test; mobile overflow → Task 8 CSS contract and Task 9 Playwright viewport check.
- **No commits:** the plan deliberately omits `git commit` steps because the user has not approved committing the existing working tree.
