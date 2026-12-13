# Schedule Date/Time Picker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the native date/datetime inputs in the schedule form with a styled, 24-hour date/time field that also accepts typed values.

**Architecture:** All behavior that can be decided without a DOM (parsing, formatting, calendar grid, popover placement, segment clamping) lives in pure helpers in `src/lib/datetime.ts` and is unit-tested in the Node test environment. `DateTimeField.vue` is a thin component that renders those helpers, and `ScheduleAdmin.vue` swaps its three native inputs for it without changing the stored value format.

**Tech Stack:** Vue 3 + TypeScript, Vitest, no new dependencies.

**Spec:** `docs/superpowers/specs/2026-12-13-schedule-datetime-picker-design.md`

## Global Constraints

- No new dependencies; do not add a DOM test environment.
- Stored values keep their exact shape: `YYYY-MM-DD` for date-only, `YYYY-MM-DDTHH:mm` for date + time.
- Never use `toLocaleTimeString` or any locale-dependent hour; time is always padded `HH:mm` via `formatTime24`.
- UI copy is Indonesian.
- Do not change `save()`, `scheduleTimeError`, the API payload, or the database format.
- Do not commit: the working tree is the owner's and they have not asked for a commit. Every task ends with its tests passing instead.
- Dashboard tests in this repo are source-contract tests (`readFileSync` on the SFC) plus pure-helper tests; follow that pattern.

## Review Focus

- A typed `HH:mm` must combine with the currently selected date, not today.
- Impossible dates and times (31 Feb, 29 Feb in a non-leap year, month 13, hour 24, minute 60) must be rejected, never rolled over.
- The popover inside the modal must flip above the trigger and stay inside the viewport when space is tight.
- Clearing an optional time field must leave `''`, so `save()` never builds `Invalid Date`.
- In edit mode the date field is disabled and must not open or change.

---

### Task 1: Pure date/time helpers

**Files:**
- Modify: `apps/dashboard/src/lib/datetime.ts`
- Test: `apps/dashboard/tests/unit/datetime.spec.ts`

**Interfaces:**
- Consumes: existing `todayLocalDate()`.
- Produces:
  ```ts
  export function formatTime24(hour: number, minute: number): string; // '08:05'
  export function formatDateTimeField(value: string, withTime?: boolean): string; // '13 Des 2026 · 08:30'
  export interface ParseDateTimeOptions { withTime?: boolean; baseDate?: string }
  export function parseDateTimeInput(raw: string, options?: ParseDateTimeOptions): string | null;
  export function monthGrid(year: number, month: number): Array<{ date: Date; inMonth: boolean }>;
  export function addMonths(date: Date, delta: number): Date;
  export function parseTimeSegment(raw: string, max: number): number | null;
  export interface AnchorRect { top: number; bottom: number; left: number; width: number }
  export interface PopoverSize { width: number; height: number }
  export interface ViewportSize { width: number; height: number }
  export function popoverPosition(anchor: AnchorRect, size: PopoverSize, viewport: ViewportSize): { top: number; left: number };
  ```

- [ ] **Step 1: Write the failing tests** in `tests/unit/datetime.spec.ts` (extend the existing file):

```ts
describe('picker helpers', () => {
  it('pads hours and minutes to two digits', () => {
    expect(formatTime24(8, 5)).toBe('08:05');
    expect(formatTime24(0, 0)).toBe('00:00');
    expect(formatTime24(23, 59)).toBe('23:59');
  });

  it('renders an Indonesian date with 24-hour time', () => {
    expect(formatDateTimeField('2026-12-13T08:30', true)).toBe('13 Des 2026 · 08:30');
    expect(formatDateTimeField('2026-12-13', false)).toBe('13 Des 2026');
  });

  it('renders an empty string for empty or invalid values', () => {
    expect(formatDateTimeField('', true)).toBe('');
    expect(formatDateTimeField('bukan-tanggal', true)).toBe('');
  });

  it('accepts slash, dash, and ISO order with a time', () => {
    const baseDate = '2026-12-13T08:30';
    expect(parseDateTimeInput('13/12/2026 14:05', { baseDate })).toBe('2026-12-13T14:05');
    expect(parseDateTimeInput('13-12-2026 14:05', { baseDate })).toBe('2026-12-13T14:05');
    expect(parseDateTimeInput('2026-12-13 14:05', { baseDate })).toBe('2026-12-13T14:05');
  });

  it('combines a date-only input with the base time', () => {
    expect(parseDateTimeInput('13/12/2026', { baseDate: '2026-12-13T08:30' })).toBe('2026-12-13T08:30');
  });

  it('combines a time-only input with the selected date', () => {
    expect(parseDateTimeInput('14:05', { baseDate: '2026-12-13T08:30' })).toBe('2026-12-13T14:05');
  });

  it('rejects impossible calendar values instead of rolling them over', () => {
    const baseDate = '2026-12-13T08:30';
    expect(parseDateTimeInput('31/02/2026 10:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('29/02/2025 10:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('13/13/2026 10:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('13/12/2026 24:00', { baseDate })).toBeNull();
    expect(parseDateTimeInput('13/12/2026 10:60', { baseDate })).toBeNull();
  });

  it('accepts 29 February in a leap year', () => {
    expect(parseDateTimeInput('29/02/2024 10:00', { baseDate: '2026-12-13T08:30' })).toBe('2024-02-29T10:00');
  });

  it('returns an empty string for blank input and null for garbage', () => {
    expect(parseDateTimeInput('   ', { baseDate: '2026-12-13T08:30' })).toBe('');
    expect(parseDateTimeInput('kemarin', { baseDate: '2026-12-13T08:30' })).toBeNull();
  });

  it('parses date-only fields without a time', () => {
    expect(parseDateTimeInput('13/12/2026', { withTime: false })).toBe('2026-12-13');
    expect(parseDateTimeInput('13/12/2026 10:00', { withTime: false })).toBeNull();
  });

  it('returns six Monday-first weeks with neighbour days dimmed', () => {
    const grid = monthGrid(2026, 11); // December 2026, month is 0-based
    expect(grid).toHaveLength(42);
    expect(grid[0].date.getDay()).toBe(1); // Monday
    expect(grid[0].date.getDate()).toBe(30); // 30 Nov
    expect(grid[0].inMonth).toBe(false);
    expect(grid.filter((cell) => cell.inMonth)).toHaveLength(31);
  });

  it('moves across year boundaries without day overflow', () => {
    const next = addMonths(new Date(2026, 11, 31), 1);
    expect(next.getFullYear()).toBe(2027);
    expect(next.getMonth()).toBe(0);
    expect(next.getDate()).toBe(1);
  });

  it('clamps typed time segments to their range', () => {
    expect(parseTimeSegment('8', 23)).toBe(8);
    expect(parseTimeSegment('23', 23)).toBe(23);
    expect(parseTimeSegment('24', 23)).toBe(23);
    expect(parseTimeSegment('', 59)).toBeNull();
    expect(parseTimeSegment('ab', 59)).toBeNull();
  });

  it('flips the popover above the trigger when there is no room below', () => {
    const trigger = { top: 500, bottom: 530, left: 100, width: 200 };
    const pos = popoverPosition(trigger, { width: 320, height: 380 }, { width: 1280, height: 720 });
    expect(pos.top + 380).toBeLessThanOrEqual(trigger.top);
  });

  it('clamps the popover inside the viewport near the right edge', () => {
    const trigger = { top: 100, bottom: 130, left: 1200, width: 70 };
    const pos = popoverPosition(trigger, { width: 320, height: 380 }, { width: 1280, height: 720 });
    expect(pos.left).toBeGreaterThanOrEqual(8);
    expect(pos.left + 320).toBeLessThanOrEqual(1280 - 8);
  });
});
```

Add the new imports to the top of the file.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `cd apps/dashboard && npx vitest run tests/unit/datetime.spec.ts`
Expected: FAIL with `formatTime24 is not a function` (or a module export error).

- [ ] **Step 3: Implement the helpers in `src/lib/datetime.ts`**

Rules the tests pin:
- `formatTime24(hour, minute)` = `` `${pad(hour)}:${pad(minute)}` ``.
- `formatDateTimeField(value, withTime = true)`: `''` for empty/invalid; date part from `new Date(...).toLocaleDateString('id-ID', { day: 'numeric', month: 'short', year: 'numeric' })`; append `` ` · ${formatTime24(h, m)}` `` only when `withTime`.
- `parseDateTimeInput`: trim, `''` stays `''`. Regex-parse the accepted shapes; validate with a real-calendar check (`new Date(y, m - 1, d)` must round-trip to the same y/m/d) and `hour <= 23`, `minute <= 59`; return `null` otherwise. Date-only input borrows the time from `baseDate` (default `'00:00'`); time-only input borrows the date from `baseDate` (default `todayLocalDate()`); `withTime: false` returns `YYYY-MM-DD` and rejects any input carrying a time.
- `monthGrid(year, month)`: start at the Monday on or before the 1st and return exactly 42 `{ date, inMonth }` cells.
- `addMonths(date, delta)`: `new Date(date.getFullYear(), date.getMonth() + delta, 1)`.
- `parseTimeSegment(raw, max)`: digits only, `null` when empty or non-numeric, otherwise clamped to `max`.
- `popoverPosition`: prefer below the trigger (`anchor.bottom + 6`); flip above (`anchor.top - size.height - 6`) when it would overflow the viewport bottom; clamp `left` and `top` to `[8, viewport - size - 8]`.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `cd apps/dashboard && npx vitest run tests/unit/datetime.spec.ts`
Expected: PASS (all tests, including the pre-existing ones).

---

### Task 2: `DateTimeField` component

**Files:**
- Create: `apps/dashboard/src/components/ui/DateTimeField.vue`
- Test: `apps/dashboard/tests/unit/datetime-field.spec.ts`

**Interfaces:**
- Consumes: every helper produced by Task 1.
- Produces:
  ```ts
  props: {
    modelValue: string;      // '' | 'YYYY-MM-DD' | 'YYYY-MM-DDTHH:mm'
    withTime?: boolean;      // default true
    disabled?: boolean;      // default false
    clearable?: boolean;     // default true
    defaultTime?: string;    // 'HH:mm', default '08:00'
    placeholder?: string;
    id?: string;
  }
  emits: { 'update:modelValue': [value: string] }
  ```

- [ ] **Step 1: Write the failing source-contract test** in `tests/unit/datetime-field.spec.ts`:

```ts
import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const source = readFileSync(resolve(process.cwd(), 'src/components/ui/DateTimeField.vue'), 'utf8');

describe('DateTimeField contract', () => {
  it('is a keyboard-accessible dialog trigger', () => {
    expect(source).toContain('aria-haspopup="dialog"');
    expect(source).toContain(':aria-expanded');
    expect(source).toContain('role="dialog"');
  });

  it('always renders 24-hour time from the helper', () => {
    expect(source).toContain('formatTime24');
    expect(source).not.toContain('toLocaleTimeString');
  });

  it('teleports the popover above the modal layer', () => {
    expect(source).toContain('<Teleport to="body">');
    expect(source).toContain('z-index: 130');
  });

  it('offers typed input with validation feedback', () => {
    expect(source).toContain('parseDateTimeInput');
    expect(source).toContain('Format tidak dikenali');
  });

  it('does not open while disabled', () => {
    expect(source).toContain('if (props.disabled) return');
  });

  it('hides the time row in date-only mode', () => {
    expect(source).toContain('v-if="withTime"');
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd apps/dashboard && npx vitest run tests/unit/datetime-field.spec.ts`
Expected: FAIL with `ENOENT` (the component file does not exist yet).

- [ ] **Step 3: Create `src/components/ui/DateTimeField.vue`**

Structure (exact names the test pins):
- `script setup lang="ts"` with the props/emits above; `const open = ref(false)`, `const viewMonth = ref({ year, month })` seeded from `modelValue` or today, `const typed = ref('')`, `const typedError = ref<string | null>(null)`, `const popoverStyle = ref({ top: '0px', left: '0px' })`.
- Computeds: `selectedDate` (`'YYYY-MM-DD'` or `''`), `hour`/`minute` (from `modelValue`, else `defaultTime`), `triggerLabel` (`formatDateTimeField(props.modelValue, props.withTime) || (props.placeholder ?? 'Pilih tanggal')`), `grid` (`monthGrid(viewMonth.year, viewMonth.month)`).
- Functions: `openPopover()` (starts with `if (props.disabled) return;`), `closePopover()`, `togglePopover()`, `commit(value: string)` (emits `update:modelValue`), `selectDay(date: Date)` (commits date, keeps time), `setNow()`, `clearValue()` (commits `''`), `applyTyped()` (uses `parseDateTimeInput` with `baseDate` = current value; on `null` sets `Format tidak dikenali. Gunakan dd/MM/yyyy HH:mm.`, otherwise commits and clears the error), `stepTime(segment: 'hour' | 'minute', delta: number)`, `onSegmentInput(segment, event)` (uses `parseTimeSegment`), `onGridKeydown(event)` (arrows, Home/End, PageUp/PageDown via `addMonths`, Enter, Escape), `updatePosition()` (reads `getBoundingClientRect()` and calls `popoverPosition`).
- Template:
  - trigger `<button type="button" :aria-haspopup="'dialog'" :aria-expanded="open" :disabled="disabled" @click="togglePopover">` with `triggerLabel`, a calendar icon, and a `×` clear button rendered only when `clearable && modelValue && !disabled`.
  - `<Teleport to="body"><div v-if="open" role="dialog" aria-label="Pilih tanggal" :style="popoverStyle" class="dt-popover">` containing the month header with `‹`/`›`, the `Sen Sel Rab Kam Jum Sab Min` row, the 42-cell grid (`aria-pressed`, roving `tabindex`, `@keydown="onGridKeydown"`), `<div v-if="withTime" class="dt-time">` with `HH`/`MM` inputs (`aria-label="Jam"`/`"Menit"`, `inputmode="numeric"`), `Sekarang` and `Bersihkan` buttons, and the typed input with hint `dd/MM/yyyy HH:mm` + `Terapkan` button.
  - Click-outside listener on `document` while open; `scroll`/`resize` listeners call `updatePosition`; all removed on close/unmount.
- Scoped styles use the existing tokens (`--glass-modal`, `--glass-border-strong`, `--text-primary`, `--text-muted`, `--radius-sm`). The popover style block includes `position: fixed; z-index: 130;`.

- [ ] **Step 4: Run the test and the type check**

Run: `cd apps/dashboard && npx vitest run tests/unit/datetime-field.spec.ts && npx vue-tsc --noEmit`
Expected: PASS, and `vue-tsc` reports no errors.

---

### Task 3: Integrate into the schedule form

**Files:**
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`
- Test: `apps/dashboard/tests/unit/schedule-admin.spec.ts`

**Interfaces:**
- Consumes: `DateTimeField` from Task 2.
- Produces: no new API; the form still stores `duty_date: 'YYYY-MM-DD'`, `starts_at`/`ends_at`: `'YYYY-MM-DDTHH:mm'`.

- [ ] **Step 1: Update the failing test** in `tests/unit/schedule-admin.spec.ts`: replace `expect(page).toContain('type="date"')` with:

```ts
expect(page).toContain('<DateTimeField');
expect(page).toContain(':with-time="false"');
expect(page).toContain(':default-time="shiftStart"');
expect(page).toContain(':default-time="shiftEnd"');
expect(page).not.toContain('type="date"');
expect(page).not.toContain('type="datetime-local"');
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd apps/dashboard && npx vitest run tests/unit/schedule-admin.spec.ts`
Expected: FAIL on `expect(page).toContain('<DateTimeField')`.

- [ ] **Step 3: Modify `src/pages/admin/ScheduleAdmin.vue`**

- Add `import DateTimeField from '../../components/ui/DateTimeField.vue';`.
- Add computeds:
  ```ts
  const selectedShift = computed(() => shifts.value.find((s) => s.id === form.value.shift_id));
  const shiftStart = computed(() => String(selectedShift.value?.starts_at ?? '08:00').slice(0, 5));
  const shiftEnd = computed(() => String(selectedShift.value?.ends_at ?? '17:00').slice(0, 5));
  ```
- Replace the three inputs with:
  ```html
  <label>Tanggal<DateTimeField v-model="form.duty_date" :with-time="false" :clearable="false" :disabled="!isCreate" /></label>
  <label>Jam mulai (opsional)<DateTimeField v-model="form.starts_at" :default-time="shiftStart" /></label>
  <label>Jam selesai (opsional)<DateTimeField v-model="form.ends_at" :default-time="shiftEnd" /></label>
  ```
- Leave `save()`, `blankForm()`, `startEdit()`, and `scheduleTimeError` untouched. `save()` already validates that `duty_date` is filled when creating.

- [ ] **Step 4: Run the test and the type check**

Run: `cd apps/dashboard && npx vitest run tests/unit/schedule-admin.spec.ts && npx vue-tsc --noEmit`
Expected: PASS, no type errors.

- [ ] **Step 5: Run the whole dashboard suite**

Run: `cd apps/dashboard && npm run test && npm run build`
Expected: all tests pass and the build succeeds.
