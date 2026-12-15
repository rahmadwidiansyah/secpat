<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RouterLink } from 'vue-router';
import { ChevronDown, ChevronLeft, ChevronRight, Plus } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import { formatDateTime, scheduleTimeError, toDateTimeLocal, todayLocalDate } from '../../lib/datetime';
import {
  buildMonthGrid,
  formatDayHeading,
  groupSchedulesByDate,
  monthTitle,
  shiftMonth,
  type CalendarCell,
} from './scheduleCalendar';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import DateTimeField from '../../components/ui/DateTimeField.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type Shift = { id: string; code: string; name: string; starts_at: string; ends_at: string; is_active: boolean };
type AssignmentSummary = {
  id: string;
  guard_user_id: string;
  route_id: string;
  status: string;
  guard_user?: { id: string; name: string } | null;
  route?: { id: string; code: string; name: string } | null;
};
type Schedule = {
  id: string;
  shift_id: string;
  duty_date: string;
  starts_at: string;
  ends_at: string;
  early_start_minutes: number;
  late_grace_minutes: number;
  status: string;
  notes?: string | null;
  assignments_count?: number;
  assignments?: AssignmentSummary[];
  shift?: { id: string; code: string; name: string; starts_at: string; ends_at: string } | null;
};
type ScheduleForm = {
  shift_id: string;
  duty_date: string;
  starts_at: string;
  ends_at: string;
  early_start_minutes: number;
  late_grace_minutes: number;
  notes: string;
};

const STATUS_LABELS: Record<string, string> = {
  draft: 'Draf',
  published: 'Terbit',
  cancelled: 'Dibatalkan',
  completed: 'Selesai',
};

const ASSIGNMENT_STATUS_LABELS: Record<string, string> = {
  assigned: 'Ditugaskan',
  accepted: 'Diterima',
  cancelled: 'Dibatalkan',
  completed: 'Selesai',
};

const rows = ref<Schedule[]>([]);
const shifts = ref<Shift[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
const editor = ref<false | 'create' | Schedule>(false);
const form = ref<ScheduleForm>(blankForm());
const confirmCancel = ref<Schedule | null>(null);
const confirmPurge = ref<Schedule | null>(null);
const submitting = ref(false);

// --- kalender bulan ---
const cursor = ref({ year: new Date().getFullYear(), month: new Date().getMonth() });
const selectedDate = ref(todayLocalDate());
const grid = computed(() => buildMonthGrid(cursor.value.year, cursor.value.month, new Date()));
const schedulesByDate = computed(() => groupSchedulesByDate(rows.value));
const daySchedules = computed(() => schedulesByDate.value.get(selectedDate.value) ?? []);
const calendarTitle = computed(() => monthTitle(cursor.value.year, cursor.value.month));
const selectedHeading = computed(() => formatDayHeading(selectedDate.value));

function cellSchedules(cell: CalendarCell): Schedule[] {
  return schedulesByDate.value.get(cell.date) ?? [];
}

function shiftToMonth(delta: number) {
  cursor.value = shiftMonth(cursor.value.year, cursor.value.month, delta);
  if (!grid.value.some((c) => c.date === selectedDate.value)) {
    selectedDate.value = grid.value[0].date;
  }
  void load();
}

function goToday() {
  const now = new Date();
  cursor.value = { year: now.getFullYear(), month: now.getMonth() };
  selectedDate.value = todayLocalDate();
  void load();
}

function selectDay(cell: CalendarCell) {
  selectedDate.value = cell.date;
  if (!cell.inMonth) {
    const [y, m] = cell.date.split('-').map(Number);
    cursor.value = { year: y, month: m - 1 };
    void load();
  }
}

// --- row expand ---
const expandedId = ref<string | null>(null);
const expandedAssignments = ref<AssignmentSummary[]>([]);
const expandLoading = ref(false);

async function toggleExpand(schedule: Schedule) {
  if (expandedId.value === schedule.id) {
    expandedId.value = null;
    expandedAssignments.value = [];
    return;
  }
  expandedId.value = schedule.id;
  expandedAssignments.value = [];
  expandLoading.value = true;
  try {
    expandedAssignments.value = await admin.listScheduleAssignments(schedule.id);
  } catch {
    expandedAssignments.value = [];
  } finally {
    expandLoading.value = false;
  }
}

const isCreate = computed(() => editor.value === 'create');
const editingSchedule = computed(() => (editor.value !== false && editor.value !== 'create' ? editor.value : null));
const selectedShift = computed(() => shifts.value.find((s) => s.id === form.value.shift_id));
const shiftStart = computed(() => String(selectedShift.value?.starts_at ?? '08:00').slice(0, 5));
const shiftEnd = computed(() => String(selectedShift.value?.ends_at ?? '17:00').slice(0, 5));

function blankForm(date?: string): ScheduleForm {
  return {
    shift_id: '',
    duty_date: date ?? todayLocalDate(),
    starts_at: '',
    ends_at: '',
    early_start_minutes: 0,
    late_grace_minutes: 0,
    notes: '',
  };
}

async function load() {
  loading.value = true;
  error.value = null;
  try {
    [rows.value, shifts.value] = await Promise.all([
      admin.list('/admin/schedules', {
        from: grid.value[0].date,
        to: grid.value[grid.value.length - 1].date,
        per_page: 200,
      }),
      admin.list('/admin/shifts', { per_page: 200 }),
    ]);
  } catch {
    error.value = 'Tidak bisa memuat jadwal atau shift.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function startCreate(date?: string) {
  editor.value = 'create';
  form.value = blankForm(date);
  clearMessages();
}

function startEdit(schedule: Schedule) {
  editor.value = schedule;
  form.value = {
    shift_id: schedule.shift_id,
    duty_date: String(schedule.duty_date).slice(0, 10),
    starts_at: toDateTimeLocal(schedule.starts_at),
    ends_at: toDateTimeLocal(schedule.ends_at),
    early_start_minutes: schedule.early_start_minutes ?? 0,
    late_grace_minutes: schedule.late_grace_minutes ?? 0,
    notes: schedule.notes ?? '',
  };
  clearMessages();
}

function closeEditor() {
  editor.value = false;
  form.value = blankForm();
}

function clearMessages() {
  message.value = null;
  messageError.value = false;
}

function statusLabel(status: string) {
  return STATUS_LABELS[status] ?? status;
}

function assignmentStatusLabel(status: string) {
  return ASSIGNMENT_STATUS_LABELS[status] ?? status;
}

function shiftName(s: Schedule) {
  return s.shift?.name ?? '-';
}

/** Rentang jam saja (tanggal sudah ada di judul panel): "08.00 – 16.00". */
function timeRange(s: Schedule): string {
  const t = (v: string) => {
    const m = String(v).match(/T(\d{2}):(\d{2})/);
    return m ? `${m[1]}.${m[2]}` : formatDateTime(v);
  };
  return `${t(s.starts_at)} s.d. ${t(s.ends_at)}`;
}

async function save() {
  clearMessages();
  if (isCreate.value && (!form.value.shift_id || !form.value.duty_date)) {
    message.value = 'Shift dan tanggal wajib diisi.';
    messageError.value = true;
    return;
  }
  if (!!form.value.starts_at !== !!form.value.ends_at) {
    message.value = 'Isi jam mulai dan selesai sekaligus, atau kosongkan keduanya.';
    messageError.value = true;
    return;
  }
  const timeError = scheduleTimeError(form.value.starts_at, form.value.ends_at);
  if (timeError) {
    message.value = timeError;
    messageError.value = true;
    return;
  }
  submitting.value = true;
  try {
    const base = {
      early_start_minutes: Number(form.value.early_start_minutes) || 0,
      late_grace_minutes: Number(form.value.late_grace_minutes) || 0,
      notes: form.value.notes.trim() || null,
    };
    const times =
      form.value.starts_at && form.value.ends_at
        ? { starts_at: new Date(form.value.starts_at).toISOString(), ends_at: new Date(form.value.ends_at).toISOString() }
        : {};
    if (isCreate.value) {
      await admin.createSchedule({ shift_id: form.value.shift_id, duty_date: form.value.duty_date, ...base, ...times });
      message.value = 'Jadwal dibuat sebagai draft.';
    } else if (editingSchedule.value) {
      await admin.updateSchedule(editingSchedule.value.id, { ...base, ...times });
      message.value = 'Jadwal diperbarui.';
    }
    closeEditor();
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal menyimpan jadwal.');
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

async function publish(schedule: Schedule) {
  clearMessages();
  submitting.value = true;
  try {
    await admin.publishSchedule(schedule.id);
    message.value = 'Jadwal diterbitkan.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal menerbitkan jadwal.');
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

async function doCancel() {
  if (!confirmCancel.value) return;
  submitting.value = true;
  clearMessages();
  try {
    await admin.cancelSchedule(confirmCancel.value.id);
    message.value = 'Jadwal dibatalkan.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal membatalkan jadwal.');
    messageError.value = true;
  } finally {
    confirmCancel.value = null;
    submitting.value = false;
  }
}

async function doPurge() {
  if (!confirmPurge.value) return;
  submitting.value = true;
  clearMessages();
  try {
    await admin.purgeSchedule(confirmPurge.value.id);
    message.value = 'Jadwal dihapus permanen.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal menghapus jadwal.');
    messageError.value = true;
  } finally {
    confirmPurge.value = null;
    submitting.value = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Jadwal" subtitle="Penjadwalan shift harian dan publikasi tugas jaga">
      <template #actions>
        <button type="button" class="secondary" @click="goToday">Hari ini</button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : '']">{{ message }}</p>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <div v-else class="schedule-layout">
      <section class="calendar-card card" aria-label="Kalender jadwal bulanan">
        <div class="calendar-head">
          <button type="button" class="icon-button" title="Bulan sebelumnya" @click="shiftToMonth(-1)">
            <ChevronLeft class="icon-sm" aria-hidden="true" />
          </button>
          <h2>{{ calendarTitle }}</h2>
          <button type="button" class="icon-button" title="Bulan berikutnya" @click="shiftToMonth(1)">
            <ChevronRight class="icon-sm" aria-hidden="true" />
          </button>
        </div>
        <div class="calendar-weekdays" aria-hidden="true">
          <span v-for="d in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']" :key="d">{{ d }}</span>
        </div>
        <div class="calendar-grid">
          <button
            v-for="cell in grid"
            :key="cell.date"
            type="button"
            class="calendar-day"
            :class="{ outside: !cell.inMonth, today: cell.isToday, selected: cell.date === selectedDate }"
            :aria-pressed="cell.date === selectedDate"
            :aria-label="formatDayHeading(cell.date)"
            @click="selectDay(cell)"
          >
            <span class="day-num">{{ cell.day }}</span>
            <span v-if="cellSchedules(cell).length" class="day-dots">
              <i
                v-for="sc in cellSchedules(cell).slice(0, 3)"
                :key="sc.id"
                :class="['dot', `st-${sc.status}`]"
              />
              <small>{{ cellSchedules(cell).length }} jadwal</small>
            </span>
          </button>
        </div>
      </section>

      <aside class="day-panel card" aria-label="Jadwal pada tanggal terpilih">
        <div class="day-panel-head">
          <h2>{{ selectedHeading }}</h2>
          <button type="button" class="primary" @click="startCreate(selectedDate)">
            <Plus class="icon-xs" aria-hidden="true" /> Tambah jadwal
          </button>
        </div>
        <p v-if="!daySchedules.length" class="meta">
          Tidak ada jadwal aktif pada tanggal ini.
        </p>
        <article v-for="sc in daySchedules" :key="sc.id" class="day-schedule">
          <div class="day-schedule-main">
            <div>
              <strong><span class="mono">{{ sc.shift?.code ?? '-' }}</span> · {{ shiftName(sc) }}</strong>
              <span class="meta">
                {{ timeRange(sc) }}
              </span>
            </div>
            <span :class="['status-chip', `st-${sc.status}`]">{{ statusLabel(sc.status) }}</span>
          </div>
          <div class="day-schedule-actions">
            <button
              type="button"
              class="expand-count"
              :aria-expanded="expandedId === sc.id"
              :title="expandedId === sc.id ? 'Sembunyikan satpam' : 'Lihat satpam'"
              @click="toggleExpand(sc)"
            >
              <ChevronDown v-if="expandedId === sc.id" class="icon-xs" aria-hidden="true" />
              <ChevronRight v-else class="icon-xs" aria-hidden="true" />
              {{ sc.assignments_count ?? sc.assignments?.length ?? 0 }} satpam
            </button>
            <div class="day-action-buttons">
            <button type="button" class="secondary" @click="startEdit(sc)">Edit</button>
            <button v-if="sc.status === 'draft'" type="button" class="primary" :disabled="submitting" @click="publish(sc)">
              Terbitkan
            </button>
            <RouterLink class="secondary" :to="{ path: '/admin/assignments', query: { schedule_id: sc.id } }">
              Atur penugasan
            </RouterLink>
            <button
              v-if="sc.status === 'draft' || sc.status === 'published'"
              type="button"
              class="danger"
              :disabled="submitting"
              @click="confirmCancel = sc"
            >
              Batalkan
            </button>
            <button
              v-else-if="sc.status === 'cancelled'"
              type="button"
              class="danger"
              :disabled="submitting"
              @click="confirmPurge = sc"
            >
              Hapus
            </button>
            </div>
          </div>
          <div v-if="expandedId === sc.id" class="expand-body">
            <span v-if="expandLoading" class="meta">Memuat…</span>
            <span v-else-if="!expandedAssignments.length" class="meta">Belum ada penugasan.</span>
            <table v-else class="inner-table">
              <thead>
                <tr>
                  <th>Satpam</th>
                  <th>Rute</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="a in expandedAssignments" :key="a.id">
                  <td>{{ a.guard_user?.name ?? a.guard_user_id }}</td>
                  <td>
                    <span v-if="a.route" class="mono">{{ a.route.code }}</span>
                    {{ a.route?.name ?? a.route_id }}
                  </td>
                  <td>
                    <span :class="['status-chip', `st-${a.status}`]">{{ assignmentStatusLabel(a.status) }}</span>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </article>
      </aside>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="isCreate ? `Tambah jadwal · ${formatDayHeading(form.duty_date)}` : 'Edit jadwal'"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form schedule-form" @submit.prevent="save">
        <div class="form-section">
          <h3>Shift &amp; tanggal</h3>
          <label class="form-field">
            Shift
            <select v-model="form.shift_id" :disabled="!isCreate" required>
              <option value="">Pilih shift</option>
              <option v-for="shift in shifts" :key="shift.id" :value="shift.id">
                {{ shift.code }} · {{ shift.name }} ({{ String(shift.starts_at).slice(0, 5) }} s.d. {{ String(shift.ends_at).slice(0, 5) }})
              </option>
            </select>
          </label>
          <label class="form-field">Tanggal<DateTimeField v-model="form.duty_date" :with-time="false" :clearable="false" :disabled="!isCreate" /></label>
        </div>
        <div class="form-section">
          <h3>Jam &amp; toleransi</h3>
          <div class="form-grid-2">
            <label class="form-field">Jam mulai (opsional)<DateTimeField v-model="form.starts_at" :base-date="form.duty_date" :default-time="shiftStart" /></label>
            <label class="form-field">Jam selesai (opsional)<DateTimeField v-model="form.ends_at" :base-date="form.duty_date" :default-time="shiftEnd" /></label>
            <label class="form-field">Toleransi datang awal (menit)<input v-model.number="form.early_start_minutes" type="number" min="0" max="1440" /></label>
            <label class="form-field">Toleransi terlambat (menit)<input v-model.number="form.late_grace_minutes" type="number" min="0" max="1440" /></label>
          </div>
          <p class="field-help">
            Kosongkan jam mulai dan selesai untuk mengikuti jam shift. Shift dan tanggal tidak bisa diubah saat edit; batalkan lalu buat jadwal baru bila perlu.
          </p>
        </div>
        <div class="form-section">
          <h3>Catatan</h3>
          <label class="form-field">Catatan<textarea v-model="form.notes" rows="3" /></label>
        </div>
        <div class="actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">
            {{ submitting ? 'Menyimpan...' : 'Simpan' }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <ConfirmDialog
      :open="!!confirmCancel"
      title="Batalkan jadwal"
      message="Jadwal dibatalkan dan tidak bisa diterbitkan lagi. Tercatat audit."
      danger
      confirm-label="Batalkan"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (confirmCancel = null)"
      @confirm="doCancel"
    />
    <ConfirmDialog
      :open="!!confirmPurge"
      title="Hapus permanen jadwal"
      message="Jadwal dan penugasan yang sudah dibatalkan dihapus dari database. Audit log tetap tersimpan."
      danger
      confirm-label="Hapus permanen"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (confirmPurge = null)"
      @confirm="doPurge"
    />
  </main>
</template>

<style scoped>
.expand-count {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  background: none;
  border: none;
  cursor: pointer;
  font: inherit;
  color: var(--link, #2563eb);
  padding: 2px 4px;
  border-radius: 4px;
}

.expand-count:hover {
  background: var(--surface-hover, rgba(37, 99, 235, 0.08));
}

.expand-row td {
  padding: 0;
  background: var(--surface-alt, #f8fafc);
}

.expand-body {
  padding: 10px 16px 14px;
}

.inner-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 0.85rem;
}

.inner-table th,
.inner-table td {
  padding: 4px 8px;
  text-align: left;
  border-bottom: 1px solid var(--border, #e2e8f0);
}

.inner-table thead th {
  font-weight: 600;
  color: var(--text-muted, #64748b);
}

.schedule-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(300px, 360px);
  gap: 12px;
  align-items: start;
}
.calendar-card {
  padding: 12px;
}
.calendar-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 8px;
}
.calendar-head h2 {
  margin: 0;
  font-size: 16px;
}
.icon-button {
  display: grid;
  place-items: center;
  width: 30px;
  height: 30px;
  border-radius: 8px;
  border: 1px solid transparent;
  background: transparent;
  color: var(--text-secondary);
  cursor: pointer;
}
.icon-button:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
  border-color: var(--glass-border-color);
}
.calendar-weekdays,
.calendar-grid {
  display: grid;
  grid-template-columns: repeat(7, 1fr);
  gap: 4px;
}
.calendar-weekdays span {
  text-align: center;
  font-size: 11px;
  font-weight: 600;
  color: var(--text-muted);
  padding: 4px 0;
}
.calendar-day {
  min-height: 74px;
  padding: 6px;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 4px;
  border-radius: 10px;
  border: 1px solid var(--glass-border-color);
  background: transparent;
  color: var(--text-primary);
  cursor: pointer;
  font: inherit;
  text-align: left;
}
.calendar-day:hover {
  background: var(--glass-hover);
}
.calendar-day.outside {
  opacity: 0.45;
}
.calendar-day.today {
  box-shadow: inset 0 0 0 2px var(--sem-blue);
}
.calendar-day.selected {
  background: var(--sem-blue-bg);
  border-color: var(--sem-blue-border);
}
.day-num {
  font-size: 13px;
  font-weight: 600;
}
.day-dots {
  display: flex;
  align-items: center;
  gap: 3px;
  flex-wrap: wrap;
}
.day-dots .dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--text-muted);
}
.day-dots .dot.st-draft { background: var(--sem-amber); }
.day-dots .dot.st-published { background: var(--sem-green); }
.day-dots .dot.st-cancelled { background: var(--sem-red); }
.day-dots .dot.st-completed { background: var(--sem-blue); }
.day-dots small {
  font-size: 9.5px;
  color: var(--text-muted);
}
.day-panel {
  padding: 12px;
  display: grid;
  gap: 10px;
}
.day-panel-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8px;
}
.day-panel-head h2 {
  margin: 0;
  font-size: 15px;
}
.day-schedule {
  border-top: 1px solid var(--divider-color);
  padding-top: 10px;
  display: grid;
  gap: 8px;
}
.day-schedule-main {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8px;
}
.day-schedule-main strong {
  display: block;
  font-size: 13px;
}
@media (max-width: 960px) {
  .schedule-layout {
    grid-template-columns: 1fr;
  }
  .calendar-day {
    min-height: 56px;
  }
}

.schedule-layout > * {
  min-width: 0;
}
.day-panel-head {
  flex-wrap: wrap;
}
.day-panel-head h2 {
  flex: 1 1 160px;
  min-width: 0;
}
.day-schedule-main > div {
  min-width: 0;
}
.day-schedule-main .status-chip {
  flex-shrink: 0;
}
.day-panel .row-actions {
  flex-wrap: wrap;
}
.day-panel .row-actions .primary,
.day-panel .row-actions .secondary,
.day-panel .row-actions .danger {
  font-size: 12px;
  padding: 5px 10px;
}
.expand-count {
  white-space: nowrap;
}
.schedule-form {
  display: grid;
  grid-template-columns: 1fr;
  gap: 18px;
}
.schedule-form .form-section,
.schedule-form .form-field,
.form-grid-2 > * {
  min-width: 0;
}
.schedule-form input,
.schedule-form select,
.schedule-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
.form-section {
  display: grid;
  gap: 10px;
}
.form-section h3 {
  margin: 0;
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.07em;
  text-transform: uppercase;
  color: var(--text-muted);
}
.form-field {
  display: grid;
  gap: 6px;
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
}
.form-grid-2 {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}
@media (max-width: 560px) {
  .form-grid-2 {
    grid-template-columns: 1fr;
  }
}

.day-schedule-actions {
  display: grid;
  gap: 8px;
}
.day-action-buttons {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}
.day-action-buttons .secondary,
.day-action-buttons .primary,
.day-action-buttons .danger {
  font-size: 12px;
  padding: 6px 10px;
}
</style>
