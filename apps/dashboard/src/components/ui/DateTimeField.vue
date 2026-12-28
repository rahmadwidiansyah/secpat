<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, ref } from 'vue';
import { CalendarDays } from '@lucide/vue';
import {
  addMonths,
  formatDateTimeField,
  formatTime24,
  monthGrid,
  nextTimeSegment,
  parseDateTimeInput,
  parseTimeSegment,
  popoverPosition,
} from '../../lib/datetime';

const props = withDefaults(defineProps<{
  modelValue: string;
  withTime?: boolean;
  disabled?: boolean;
  clearable?: boolean;
  defaultTime?: string;
  /** Date used when the value is empty, e.g. the schedule's duty date. */
  baseDate?: string;
  placeholder?: string;
  id?: string;
}>(), {
  withTime: true,
  disabled: false,
  clearable: true,
  defaultTime: '08:00',
  baseDate: undefined,
  placeholder: undefined,
  id: undefined,
});

const emit = defineEmits<{ 'update:modelValue': [value: string] }>();

const pad = (n: number) => String(n).padStart(2, '0');
const toDateKey = (date: Date) => `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
const todayKey = () => toDateKey(new Date());

const open = ref(false);
const triggerRef = ref<HTMLButtonElement | null>(null);
const popoverRef = ref<HTMLElement | null>(null);
const typed = ref('');
const typedError = ref<string | null>(null);
const popoverStyle = ref({ top: '0px', left: '0px' });
const focusedDate = ref(todayKey());
const hourInput = ref<HTMLInputElement | null>(null);
const minuteInput = ref<HTMLInputElement | null>(null);
const hourDraft = ref<string | null>(null);
const minuteDraft = ref<string | null>(null);

const initialDate = () => {
  const value = props.modelValue || props.baseDate;
  const base = value ? new Date(`${value.slice(0, 10)}T00:00`) : new Date();
  return { year: base.getFullYear(), month: base.getMonth() };
};
const viewMonth = ref(initialDate());

const selectedDate = computed(() => props.modelValue.slice(0, 10));
const baseDay = computed(() => selectedDate.value || props.baseDate || todayKey());
const hour = computed(() => (props.modelValue.includes('T') ? Number(props.modelValue.slice(11, 13)) : Number(props.defaultTime.split(':')[0] ?? 8)));
const minute = computed(() => (props.modelValue.includes('T') ? Number(props.modelValue.slice(14, 16)) : Number(props.defaultTime.split(':')[1] ?? 0)));
const hourText = computed(() => hourDraft.value ?? formatTime24(hour.value, minute.value).slice(0, 2));
const minuteText = computed(() => minuteDraft.value ?? formatTime24(hour.value, minute.value).slice(3, 5));
const triggerLabel = computed(() => formatDateTimeField(props.modelValue, props.withTime) || props.placeholder || (props.withTime ? 'Pilih tanggal & jam' : 'Pilih tanggal'));
const grid = computed(() => monthGrid(viewMonth.value.year, viewMonth.value.month));
const monthLabel = computed(() =>
  new Date(viewMonth.value.year, viewMonth.value.month, 1).toLocaleDateString('id-ID', { month: 'long', year: 'numeric' }),
);

function commit(value: string) {
  emit('update:modelValue', value);
}

function commitDate(date: Date) {
  const day = toDateKey(date);
  commit(props.withTime ? `${day}T${formatTime24(hour.value, minute.value)}` : day);
}

function selectDay(date: Date) {
  commitDate(date);
  focusedDate.value = toDateKey(date);
  if (date.getMonth() !== viewMonth.value.month) {
    viewMonth.value = { year: date.getFullYear(), month: date.getMonth() };
  }
}

function shiftMonth(delta: number) {
  const next = addMonths(new Date(viewMonth.value.year, viewMonth.value.month, 1), delta);
  viewMonth.value = { year: next.getFullYear(), month: next.getMonth() };
}

function setNow() {
  const now = new Date();
  const day = toDateKey(now);
  commit(props.withTime ? `${day}T${formatTime24(now.getHours(), now.getMinutes())}` : day);
  viewMonth.value = { year: now.getFullYear(), month: now.getMonth() };
  focusedDate.value = day;
}

function clearValue() {
  commit('');
  typed.value = '';
  typedError.value = null;
  hourDraft.value = null;
  minuteDraft.value = null;
}

function applyTyped() {
  const parsed = parseDateTimeInput(typed.value, { withTime: props.withTime, baseDate: props.modelValue || props.baseDate });
  if (parsed === null) {
    typedError.value = `Format tidak dikenali. Gunakan ${props.withTime ? 'dd/MM/yyyy HH:mm' : 'dd/MM/yyyy'}.`;
    return;
  }
  typedError.value = null;
  commit(parsed);
  if (parsed) {
    const date = new Date(`${parsed.slice(0, 10)}T00:00`);
    viewMonth.value = { year: date.getFullYear(), month: date.getMonth() };
    focusedDate.value = parsed.slice(0, 10);
  }
}

function stepTime(segment: 'hour' | 'minute', delta: number) {
  hourDraft.value = null;
  minuteDraft.value = null;
  const h = segment === 'hour' ? (hour.value + delta + 24) % 24 : hour.value;
  const m = segment === 'minute' ? (minute.value + delta + 60) % 60 : minute.value;
  commit(`${baseDay.value}T${formatTime24(h, m)}`);
}

function commitSegment(segment: 'hour' | 'minute', value: number) {
  const h = segment === 'hour' ? value : hour.value;
  const m = segment === 'minute' ? value : minute.value;
  commit(`${baseDay.value}T${formatTime24(h, m)}`);
}

function onSegmentFocus(event: FocusEvent) {
  (event.target as HTMLInputElement).select();
}

function onSegmentInput(segment: 'hour' | 'minute', event: Event) {
  const input = event.target as HTMLInputElement;
  const result = nextTimeSegment(input.value, segment === 'hour' ? 23 : 59);
  input.value = result.draft;
  if (segment === 'hour') hourDraft.value = result.draft;
  else minuteDraft.value = result.draft;
  if (!result.done || result.value === null) return;
  commitSegment(segment, result.value);
  if (segment === 'hour') hourDraft.value = null;
  else minuteDraft.value = null;
  nextTick(() => (segment === 'hour' ? minuteInput.value : hourInput.value)?.focus());
}

function onSegmentBlur(segment: 'hour' | 'minute') {
  const draft = segment === 'hour' ? hourDraft.value : minuteDraft.value;
  if (draft !== null) {
    const value = parseTimeSegment(draft, segment === 'hour' ? 23 : 59);
    if (value !== null) commitSegment(segment, value);
  }
  if (segment === 'hour') hourDraft.value = null;
  else minuteDraft.value = null;
}

function focusDay() {
  nextTick(() => {
    popoverRef.value?.querySelector<HTMLElement>(`[data-date="${focusedDate.value}"]`)?.focus();
  });
}

function moveFocus(date: Date) {
  focusedDate.value = toDateKey(date);
  if (date.getMonth() !== viewMonth.value.month || date.getFullYear() !== viewMonth.value.year) {
    viewMonth.value = { year: date.getFullYear(), month: date.getMonth() };
  }
  focusDay();
}

function onGridKeydown(event: KeyboardEvent) {
  const current = new Date(`${focusedDate.value}T00:00`);
  let next: Date | null = null;
  switch (event.key) {
    case 'ArrowLeft':
      next = new Date(current.getFullYear(), current.getMonth(), current.getDate() - 1);
      break;
    case 'ArrowRight':
      next = new Date(current.getFullYear(), current.getMonth(), current.getDate() + 1);
      break;
    case 'ArrowUp':
      next = new Date(current.getFullYear(), current.getMonth(), current.getDate() - 7);
      break;
    case 'ArrowDown':
      next = new Date(current.getFullYear(), current.getMonth(), current.getDate() + 7);
      break;
    case 'Home':
      next = new Date(current.getFullYear(), current.getMonth(), current.getDate() - ((current.getDay() + 6) % 7));
      break;
    case 'End':
      next = new Date(current.getFullYear(), current.getMonth(), current.getDate() + (6 - ((current.getDay() + 6) % 7)));
      break;
    case 'PageUp':
    case 'PageDown': {
      const delta = event.key === 'PageUp' ? -1 : 1;
      const moved = addMonths(new Date(viewMonth.value.year, viewMonth.value.month, 1), delta);
      const lastDay = new Date(moved.getFullYear(), moved.getMonth() + 1, 0).getDate();
      next = new Date(moved.getFullYear(), moved.getMonth(), Math.min(current.getDate(), lastDay));
      break;
    }
    default:
      return;
  }
  event.preventDefault();
  moveFocus(next);
}

function updatePosition() {
  const trigger = triggerRef.value;
  const popover = popoverRef.value;
  if (!trigger || !popover) return;
  const rect = trigger.getBoundingClientRect();
  const position = popoverPosition(
    { top: rect.top, bottom: rect.bottom, left: rect.left, width: rect.width },
    { width: popover.offsetWidth, height: popover.offsetHeight },
    { width: window.innerWidth, height: window.innerHeight },
  );
  popoverStyle.value = { top: `${position.top}px`, left: `${position.left}px` };
}

function onDocumentPointer(event: MouseEvent) {
  const target = event.target as Node;
  if (popoverRef.value?.contains(target) || triggerRef.value?.contains(target)) return;
  closePopover();
}

function onDocumentKeydown(event: KeyboardEvent) {
  if (event.key === 'Escape') closePopover();
}

async function openPopover() {
  if (props.disabled) return;
  open.value = true;
  typed.value = '';
  typedError.value = null;
  focusedDate.value = selectedDate.value || props.baseDate || todayKey();
  viewMonth.value = initialDate();
  document.addEventListener('mousedown', onDocumentPointer);
  document.addEventListener('keydown', onDocumentKeydown);
  window.addEventListener('scroll', updatePosition, true);
  window.addEventListener('resize', updatePosition);
  await nextTick();
  updatePosition();
  focusDay();
}

function closePopover() {
  open.value = false;
  document.removeEventListener('mousedown', onDocumentPointer);
  document.removeEventListener('keydown', onDocumentKeydown);
  window.removeEventListener('scroll', updatePosition, true);
  window.removeEventListener('resize', updatePosition);
  triggerRef.value?.focus();
}

function togglePopover() {
  if (open.value) closePopover();
  else void openPopover();
}

onBeforeUnmount(() => {
  document.removeEventListener('mousedown', onDocumentPointer);
  document.removeEventListener('keydown', onDocumentKeydown);
  window.removeEventListener('scroll', updatePosition, true);
  window.removeEventListener('resize', updatePosition);
});
</script>

<template>
  <div class="dt-field">
    <button
      ref="triggerRef"
      :id="id"
      type="button"
      class="dt-trigger"
      :disabled="disabled"
      aria-haspopup="dialog"
      :aria-expanded="open"
      @click="togglePopover"
    >
      <CalendarDays class="dt-icon" aria-hidden="true" />
      <span :class="['dt-label', { 'dt-placeholder': !modelValue }]">{{ triggerLabel }}</span>
    </button>
    <button
      v-if="clearable && modelValue && !disabled"
      type="button"
      class="dt-clear"
      aria-label="Kosongkan"
      @click="clearValue"
    >
      ×
    </button>

    <Teleport to="body">
      <div
        v-if="open"
        ref="popoverRef"
        class="dt-popover"
        role="dialog"
        aria-label="Pilih tanggal"
        :style="popoverStyle"
      >
        <div class="dt-head">
          <button type="button" class="dt-nav" aria-label="Bulan sebelumnya" @click="shiftMonth(-1)">‹</button>
          <span class="dt-month">{{ monthLabel }}</span>
          <button type="button" class="dt-nav" aria-label="Bulan berikutnya" @click="shiftMonth(1)">›</button>
        </div>

        <div class="dt-weekdays" aria-hidden="true">
          <span v-for="day in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']" :key="day">{{ day }}</span>
        </div>

        <div class="dt-grid" @keydown="onGridKeydown">
          <button
            v-for="cell in grid"
            :key="toDateKey(cell.date)"
            type="button"
            :data-date="toDateKey(cell.date)"
            :class="[
              'dt-day',
              {
                'dt-out': !cell.inMonth,
                'dt-selected': toDateKey(cell.date) === selectedDate,
                'dt-today': toDateKey(cell.date) === todayKey(),
              },
            ]"
            :tabindex="toDateKey(cell.date) === focusedDate ? 0 : -1"
            :aria-pressed="toDateKey(cell.date) === selectedDate"
            @click="selectDay(cell.date)"
          >
            {{ cell.date.getDate() }}
          </button>
        </div>

        <div v-if="withTime" class="dt-time">
          <label class="dt-seg-label">
            Jam
            <input
              ref="hourInput"
              class="dt-seg"
              aria-label="Jam"
              inputmode="numeric"
              maxlength="2"
              :value="hourText"
              @focus="onSegmentFocus"
              @input="onSegmentInput('hour', $event)"
              @blur="onSegmentBlur('hour')"
              @keydown.up.prevent="stepTime('hour', 1)"
              @keydown.down.prevent="stepTime('hour', -1)"
            />
          </label>
          <span class="dt-colon">:</span>
          <label class="dt-seg-label">
            Menit
            <input
              ref="minuteInput"
              class="dt-seg"
              aria-label="Menit"
              inputmode="numeric"
              maxlength="2"
              :value="minuteText"
              @focus="onSegmentFocus"
              @input="onSegmentInput('minute', $event)"
              @blur="onSegmentBlur('minute')"
              @keydown.up.prevent="stepTime('minute', 1)"
              @keydown.down.prevent="stepTime('minute', -1)"
            />
          </label>
          <button type="button" class="secondary dt-now" @click="setNow">Sekarang</button>
        </div>

        <div class="dt-typed">
          <input
            v-model="typed"
            class="dt-typed-input"
            :placeholder="withTime ? 'dd/MM/yyyy HH:mm' : 'dd/MM/yyyy'"
            :aria-invalid="!!typedError"
            aria-describedby="dt-typed-error"
            @keydown.enter.prevent="applyTyped"
          />
          <button type="button" class="secondary" @click="applyTyped">Terapkan</button>
        </div>
        <p v-if="typedError" id="dt-typed-error" class="dt-error">{{ typedError }}</p>

        <div class="dt-actions">
          <button type="button" class="secondary" @click="clearValue">Bersihkan</button>
          <button type="button" class="primary" @click="closePopover">Tutup</button>
        </div>
      </div>
    </Teleport>
  </div>
</template>

<style scoped>
.dt-field {
  display: flex;
  align-items: center;
  gap: 6px;
}

.dt-trigger {
  flex: 1;
  display: flex;
  align-items: center;
  gap: 8px;
  width: 100%;
  min-width: 0;
  min-height: 38px;
  padding: 8px 12px;
  text-align: left;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  color: var(--text-primary);
  font-size: 13px;
  font-weight: 500;
  transition: border-color var(--dur-fast) ease, background-color var(--dur-fast) ease;
}

.dt-trigger:hover:not(:disabled) {
  border-color: var(--glass-border-strong);
}

.dt-trigger:focus-visible {
  outline: 2px solid var(--accent);
  outline-offset: 2px;
  border-color: var(--accent);
}

.dt-trigger:disabled {
  cursor: not-allowed;
  opacity: 0.55;
}

.dt-icon {
  width: 15px;
  height: 15px;
  flex: none;
  opacity: 0.7;
}

.dt-label {
  flex: 1;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.dt-placeholder {
  color: var(--text-muted);
}

.dt-clear {
  min-height: 30px;
  min-width: 30px;
  padding: 0;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-xs);
  background: var(--glass-input);
  color: var(--text-secondary);
  line-height: 1;
}

.dt-clear:hover:not(:disabled) {
  border-color: var(--glass-border-strong);
  background: var(--glass-hover);
  color: var(--text-primary);
}

.dt-popover {
  position: fixed;
  z-index: 130;
  width: 320px;
  padding: 14px;
  display: grid;
  gap: 10px;
  background: var(--glass-modal);
  border: 1px solid var(--glass-border-strong);
  border-radius: var(--radius-sm);
  box-shadow: var(--glass-shadow-modal);
  color: var(--text-primary);
}

.dt-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
}

.dt-month {
  font-weight: 500;
  font-size: 13px;
  text-transform: capitalize;
}

.dt-nav {
  min-height: 28px;
  min-width: 28px;
  padding: 0;
  border-radius: var(--radius-xs);
  line-height: 1;
}

.dt-weekdays,
.dt-grid {
  display: grid;
  grid-template-columns: repeat(7, 1fr);
  gap: 2px;
}

.dt-weekdays span {
  text-align: center;
  font-size: 11px;
  font-weight: 600;
  color: var(--text-muted);
}

.dt-day {
  min-height: 30px;
  padding: 0;
  border: none;
  background: transparent;
  border-radius: var(--radius-xs);
  font-size: 12px;
  color: var(--text-primary);
  cursor: pointer;
}

.dt-day:hover {
  background: var(--glass-hover);
}

.dt-out {
  opacity: 0.35;
}

.dt-today {
  box-shadow: inset 0 0 0 1px var(--glass-border-strong);
}

.dt-selected {
  background: var(--primary-bg);
  color: var(--primary-fg);
  font-weight: 500;
}

.dt-time {
  display: flex;
  align-items: flex-end;
  gap: 6px;
}

.dt-seg-label {
  display: grid;
  gap: 4px;
  font-size: 11px;
  color: var(--text-muted);
}

.dt-seg {
  width: 48px;
  min-height: 32px;
  padding: 4px 6px;
  text-align: center;
  font-variant-numeric: tabular-nums;
}

.dt-colon {
  padding-bottom: 8px;
  color: var(--text-muted);
}

.dt-now {
  margin-left: auto;
  min-height: 32px;
}

.dt-typed {
  display: flex;
  gap: 6px;
}

.dt-typed-input {
  flex: 1;
  min-height: 32px;
}

.dt-error {
  margin: 0;
  font-size: 11.5px;
  color: var(--sem-red);
}

.dt-actions {
  display: flex;
  justify-content: space-between;
  gap: 8px;
}
</style>
