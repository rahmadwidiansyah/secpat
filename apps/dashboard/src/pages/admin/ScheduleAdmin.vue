<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import { RouterLink, useRoute, useRouter } from 'vue-router';
import { ChevronDown, ChevronLeft, ChevronRight, Plus, RefreshCw } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import { formatDateTime, isoToWallClock, scheduleTimeError, todayLocalDate, wallClockToIso } from '../../lib/datetime';
import { watchMessageToast } from '../../composables/useToast';
import { executionStatusBadgeClass, executionStatusLabel, routeProgressLabel } from '../../lib/assignmentStatus';
import { normalizeRouteRows, templateRows, validateRouteRows, type RouteTargetRow } from '../../lib/scheduleRoutes';
import { formatStatusLabel } from '../../lib/status';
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
import ValidationSummary from '../../components/state/ValidationSummary.vue';

type ShiftRoute = {
  route_id: string;
  route_code?: string | null;
  route_name?: string | null;
  expected_patrol_count: number;
  sort_order?: number;
};
type Shift = {
  id: string;
  code: string;
  name: string;
  starts_at: string;
  ends_at: string;
  is_active: boolean;
  routes?: ShiftRoute[];
};
type Guard = { id: string; name: string; username: string; status: string; role?: string };
type RouteOption = { id: string; code: string; name: string; is_active?: boolean };
type PatrolSessionBrief = {
  id: string;
  run_number: number;
  status: string;
  started_at_server?: string | null;
  completed_at_server?: string | null;
};
type AssignmentRoute = {
  id?: string;
  route_id: string;
  route_code?: string | null;
  route_name?: string | null;
  target?: number;
  expected_patrol_count?: number;
  sort_order?: number;
  completed_runs?: number;
  in_progress?: boolean;
  patrol_sessions?: PatrolSessionBrief[];
};
type DutySessionBrief = {
  id: string;
  status: string;
  check_in_server_at?: string | null;
  check_out_server_at?: string | null;
};
type AssignmentSummary = {
  id: string;
  schedule_id?: string;
  guard_user_id: string;
  status: string;
  execution_status?: string;
  execution_label?: string;
  outside_window?: boolean;
  target_met?: boolean;
  total_target?: number;
  total_completed?: number;
  started_at?: string | null;
  completed_at?: string | null;
  duty_session?: DutySessionBrief | null;
  guard_user?: { id: string; name: string; username?: string } | null;
  routes?: AssignmentRoute[];
};
type AssignmentCounts = {
  total: number;
  completed: number;
  in_progress: number;
  not_started: number;
  incomplete: number;
  cancelled: number;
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
  assignment_summary?: AssignmentCounts;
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
  guard_user_ids: string[];
};
type AssignmentModalState = {
  mode: 'create' | 'edit';
  schedule: Schedule;
  assignment?: AssignmentSummary;
};
type AssignmentForm = {
  guard_user_ids: string[];
  routes: RouteTargetRow[];
};

const STATUS_LABELS: Record<string, string> = {
  draft: 'Draf',
  published: 'Terbit',
  cancelled: 'Dibatalkan',
  completed: 'Selesai',
};

const rows = ref<Schedule[]>([]);
const shifts = ref<Shift[]>([]);
const guards = ref<Guard[]>([]);
const routes = ref<RouteOption[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);
const editor = ref<false | 'create' | Schedule>(false);
const form = ref<ScheduleForm>(blankForm());
const confirmCancel = ref<Schedule | null>(null);
const confirmPurge = ref<Schedule | null>(null);
const confirmCancelAssignment = ref<AssignmentSummary | null>(null);
const submitting = ref(false);
const assignmentModal = ref<AssignmentModalState | null>(null);
const assignmentForm = ref<AssignmentForm>({ guard_user_ids: [], routes: [] });
const assignmentError = ref<string | null>(null);
const confirmPublish = ref<Schedule | null>(null);

const route = useRoute();
const router = useRouter();
const executionFilter = ref(
  typeof route.query.status === 'string' ? route.query.status : 'all',
);
const executionFilterOptions = [
  { value: 'all', label: 'Semua' },
  { value: 'not_started', label: 'Belum mulai' },
  { value: 'on_duty', label: 'Sedang bertugas' },
  { value: 'patrolling', label: 'Sedang patroli' },
  { value: 'completed', label: 'Selesai' },
  { value: 'incomplete', label: 'Tidak lengkap' },
  { value: 'not_patrolled', label: 'Tidak dikerjakan' },
  { value: 'missed', label: 'Terlewat' },
  { value: 'cancelled', label: 'Dibatalkan' },
];

watch(executionFilter, (value) => {
  const current = typeof route.query.status === 'string' ? route.query.status : 'all';
  if (current === value) return;
  const query = { ...route.query };
  if (value === 'all') delete query.status;
  else query.status = value;
  void router.replace({ query });
});

watch(
  () => route.query.status,
  (value) => {
    const next = typeof value === 'string' ? value : 'all';
    if (next !== executionFilter.value) executionFilter.value = next;
  },
);

watch(
  () => route.query.date,
  (value) => {
    if (typeof value === 'string' && value !== selectedDate.value) {
      selectedDate.value = value;
    }
  },
);

// --- kalender bulan ---
const cursor = ref({ year: new Date().getFullYear(), month: new Date().getMonth() });
const selectedDate = ref(
  typeof route.query.date === 'string' ? route.query.date : todayLocalDate(),
);
const grid = computed(() => buildMonthGrid(cursor.value.year, cursor.value.month, new Date()));
const schedulesByDate = computed(() => groupSchedulesByDate(rows.value));
const daySchedules = computed(() => {
  const base = schedulesByDate.value.get(selectedDate.value) ?? [];
  if (executionFilter.value === 'all') return base;
  return base.filter((schedule) =>
    (schedule.assignments ?? []).some(
      (assignment) => assignment.execution_status === executionFilter.value,
    ),
  );
});
const calendarTitle = computed(() => monthTitle(cursor.value.year, cursor.value.month));
const selectedHeading = computed(() => formatDayHeading(selectedDate.value));
const matchingAssignmentCount = computed(() => {
  if (executionFilter.value === 'all') return null;
  return daySchedules.value
    .flatMap((schedule) => schedule.assignments ?? [])
    .filter((assignment) => assignment.execution_status === executionFilter.value).length;
});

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
  void router.replace({ query: { ...route.query, date: selectedDate.value } });
  void load();
}

function selectDay(cell: CalendarCell) {
  selectedDate.value = cell.date;
  void router.replace({ query: { ...route.query, date: cell.date } });
  if (!cell.inMonth) {
    const [y, m] = cell.date.split('-').map(Number);
    cursor.value = { year: y, month: m - 1 };
    void load();
  }
}

// --- daftar penugasan inline di kartu jadwal ---
const expandedId = ref<string | null>(null);

function toggleExpand(schedule: Schedule) {
  expandedId.value = expandedId.value === schedule.id ? null : schedule.id;
}

const isCreate = computed(() => editor.value === 'create');
const editingSchedule = computed(() => (editor.value !== false && editor.value !== 'create' ? editor.value : null));
const selectedShift = computed(() => shifts.value.find((s) => s.id === form.value.shift_id));
const shiftStart = computed(() => String(selectedShift.value?.starts_at ?? '08:00').slice(0, 5));
const shiftEnd = computed(() => String(selectedShift.value?.ends_at ?? '17:00').slice(0, 5));
const activeGuards = computed(() => guards.value.filter((g) => g.status === 'active' && g.role === 'guard'));

const editableRoutes = computed(() => {
  const selectedIds = new Set(assignmentForm.value.routes.map((r) => r.route_id));
  return routes.value.filter((r) => r.is_active !== false || selectedIds.has(r.id));
});

/** Reset pilihan satpam saat shift tanpa rute default dipilih saat membuat jadwal. */
watch(selectedShift, (shift) => {
  if (shift && !(shift.routes?.length)) {
    form.value.guard_user_ids = [];
  }
});

function blankForm(date?: string): ScheduleForm {
  return {
    shift_id: '',
    duty_date: date ?? todayLocalDate(),
    starts_at: '',
    ends_at: '',
    early_start_minutes: 0,
    late_grace_minutes: 0,
    notes: '',
    guard_user_ids: [],
  };
}

async function load() {
  loading.value = true;
  error.value = null;
  try {
    [rows.value, shifts.value, guards.value, routes.value] = await Promise.all([
      admin.list('/admin/schedules', {
        from: grid.value[0].date,
        to: grid.value[grid.value.length - 1].date,
        per_page: 200,
      }),
      admin.list('/admin/shifts', { per_page: 200 }),
      admin.list('/admin/guards', { per_page: 100 }),
      admin.list('/admin/routes', { per_page: 200 }),
    ]);
    if (expandedId.value && !rows.value.some((s) => s.id === expandedId.value)) {
      expandedId.value = null;
    }
  } catch {
    error.value = 'Tidak bisa memuat jadwal atau data pendukung.';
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
    starts_at: isoToWallClock(schedule.starts_at),
    ends_at: isoToWallClock(schedule.ends_at),
    early_start_minutes: schedule.early_start_minutes ?? 0,
    late_grace_minutes: schedule.late_grace_minutes ?? 0,
    notes: schedule.notes ?? '',
    guard_user_ids: [],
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

function shiftName(s: Schedule) {
  return s.shift?.name ?? '-';
}

/** Rentang jam saja (tanggal sudah ada di judul panel): "08.00 s.d. 16.00". */
function timeRange(s: Schedule): string {
  const t = (v: string) => {
    const m = String(v).match(/T(\d{2}):(\d{2})/);
    return m ? `${m[1]}.${m[2]}` : formatDateTime(v);
  };
  return `${t(s.starts_at)} s.d. ${t(s.ends_at)}`;
}

function toggleFormGuard(id: string) {
  const index = form.value.guard_user_ids.indexOf(id);
  if (index === -1) {
    form.value.guard_user_ids.push(id);
  } else {
    form.value.guard_user_ids.splice(index, 1);
  }
}

/** Salin jam shift ke jam mulai/selesai; jam selesai masuk ke hari berikutnya bila shift malam. */
function followShift() {
  const day = form.value.duty_date;
  if (!selectedShift.value || !day) return;
  form.value.starts_at = `${day}T${shiftStart.value}`;
  let endDay = day;
  if (shiftEnd.value <= shiftStart.value) {
    const next = new Date(`${day}T00:00`);
    next.setDate(next.getDate() + 1);
    const pad = (n: number) => String(n).padStart(2, '0');
    endDay = `${next.getFullYear()}-${pad(next.getMonth() + 1)}-${pad(next.getDate())}`;
  }
  form.value.ends_at = `${endDay}T${shiftEnd.value}`;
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
        ? { starts_at: wallClockToIso(form.value.starts_at), ends_at: wallClockToIso(form.value.ends_at) }
        : {};
    if (isCreate.value) {
      const guardIds = form.value.guard_user_ids;
      await admin.createSchedule({
        shift_id: form.value.shift_id,
        duty_date: form.value.duty_date,
        guard_user_ids: guardIds,
        ...base,
        ...times,
      });
      message.value = guardIds.length
        ? `Jadwal dibuat sebagai draft dan ${guardIds.length} petugas ditugaskan.`
        : 'Jadwal dibuat sebagai draft.';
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

async function doPublish() {
  if (!confirmPublish.value) return;
  const schedule = confirmPublish.value;
  confirmPublish.value = null;
  await publish(schedule);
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

// --- penugasan inline ---
function assignmentSummaryText(sc: Schedule): string {
  const summary = sc.assignment_summary;
  if (!summary || summary.total === 0) return 'Belum ada penugasan.';
  const parts: string[] = [];
  if (summary.completed) parts.push(`${summary.completed} selesai`);
  if (summary.in_progress) parts.push(`${summary.in_progress} berjalan`);
  if (summary.not_started) parts.push(`${summary.not_started} belum mulai`);
  if (summary.incomplete) parts.push(`${summary.incomplete} tidak lengkap`);
  if (summary.cancelled) parts.push(`${summary.cancelled} dibatalkan`);
  return parts.join(' · ');
}

function executionLabel(assignment: AssignmentSummary): string {
  return assignment.execution_label || executionStatusLabel(assignment.execution_status);
}

function routeTarget(route: AssignmentRoute): number {
  return Number(route.target ?? route.expected_patrol_count ?? 1) || 1;
}

function assignmentEditLocked(assignment: AssignmentSummary): boolean {
  return Boolean(assignment.duty_session);
}

function routeLabel(route: AssignmentRoute): string {
  return `${route.route_code ?? '-'} · ${route.route_name ?? 'Rute'}`;
}

function routeOptionLabel(route: RouteOption): string {
  return `${route.code} · ${route.name}${route.is_active === false ? ' (nonaktif)' : ''}`;
}

function patrolStatusLabel(status: string): string {
  if (status === 'in_progress') return 'Berjalan';
  return formatStatusLabel(status);
}

function allPatrolSessions(assignment: AssignmentSummary): PatrolSessionBrief[] {
  return (assignment.routes ?? []).flatMap((route) => route.patrol_sessions ?? []);
}

function latestPatrolSession(assignment: AssignmentSummary): PatrolSessionBrief | null {
  const sessions = allPatrolSessions(assignment);
  const running = sessions.find((session) => session.status === 'in_progress');
  if (running) return running;
  if (!sessions.length) return null;
  return [...sessions].sort((a, b) => {
    const aTime = new Date(a.started_at_server ?? 0).getTime();
    const bTime = new Date(b.started_at_server ?? 0).getTime();
    return bTime - aTime;
  })[0];
}

function scheduleShift(schedule: Schedule): Shift | undefined {
  return shifts.value.find((s) => s.id === schedule.shift_id);
}

function activeAssignedGuardIds(schedule: Schedule): string[] {
  return (schedule.assignments ?? [])
    .filter((assignment) => assignment.status !== 'cancelled')
    .map((assignment) => assignment.guard_user_id);
}

function guardChoicesFor(schedule: Schedule): Guard[] {
  const assigned = new Set(activeAssignedGuardIds(schedule));
  return activeGuards.value.filter((guard) => !assigned.has(guard.id));
}

function toggleAssignmentGuard(id: string) {
  const index = assignmentForm.value.guard_user_ids.indexOf(id);
  if (index === -1) {
    assignmentForm.value.guard_user_ids.push(id);
  } else {
    assignmentForm.value.guard_user_ids.splice(index, 1);
  }
}

function addAssignmentRoute() {
  assignmentForm.value.routes.push({ route_id: '', expected_patrol_count: 1 });
}

function removeAssignmentRoute(index: number) {
  assignmentForm.value.routes.splice(index, 1);
}

function openAddAssignment(schedule: Schedule) {
  const shift = scheduleShift(schedule);
  const template = templateRows(shift?.routes ?? []);
  assignmentForm.value = {
    guard_user_ids: [],
    routes: template,
  };
  assignmentError.value = null;
  assignmentModal.value = { mode: 'create', schedule };
}

function openEditAssignment(schedule: Schedule, assignment: AssignmentSummary) {
  assignmentForm.value = {
    guard_user_ids: [assignment.guard_user_id],
    routes: (assignment.routes ?? []).map((route) => ({
      route_id: route.route_id,
      expected_patrol_count: routeTarget(route),
    })),
  };
  assignmentError.value = null;
  assignmentModal.value = { mode: 'edit', schedule, assignment };
}

function closeAssignmentModal() {
  assignmentModal.value = null;
  assignmentForm.value = { guard_user_ids: [], routes: [] };
  assignmentError.value = null;
}

async function saveAssignment() {
  const modal = assignmentModal.value;
  if (!modal) return;
  assignmentError.value = null;
  if (modal.mode === 'create' && !assignmentForm.value.guard_user_ids.length) {
    assignmentError.value = 'Pilih minimal satu satpam.';
    return;
  }
  const routeError = validateRouteRows(assignmentForm.value.routes);
  if (routeError) {
    assignmentError.value = routeError;
    return;
  }

  const routePayload = normalizeRouteRows(assignmentForm.value.routes).map((route) => ({
    route_id: route.route_id,
    expected_patrol_count: Number(route.expected_patrol_count),
    sort_order: (route as RouteTargetRow & { sort_order?: number }).sort_order ?? 0,
  }));

  submitting.value = true;
  clearMessages();
  try {
    if (modal.mode === 'create') {
      const guardIds = [...assignmentForm.value.guard_user_ids];
      const result = await admin.bulkCreateAssignments(modal.schedule.id, guardIds, routePayload);
      const created = result.filter((item) => item.outcome === 'created');
      const exists = result.filter((item) => item.outcome === 'exists');
      const failed = result.filter((item) => item.outcome === 'failed');

      if (created.length || exists.length) {
        await load();
      }

      if (failed.length) {
        assignmentForm.value.guard_user_ids = failed.map((item) => item.guard_user_id);
        const failedDetail = failed
          .map((failure) => {
            const name = guards.value.find((guard) => guard.id === failure.guard_user_id)?.name ?? 'Satpam';
            return `${name}: ${failure.message ?? 'Gagal.'}`;
          })
          .join('; ');
        assignmentError.value =
          `Gagal menambah petugas. ${created.length} dibuat · ${exists.length} sudah ada · ${failed.length} gagal. ${failedDetail}`;
      } else {
        message.value =
          `${created.length} petugas ditambahkan${exists.length ? ` · ${exists.length} sudah ada` : ''}.`;
        closeAssignmentModal();
      }
    } else if (modal.assignment) {
      await admin.updateAssignment(modal.assignment.id, { routes: routePayload });
      message.value = 'Rute penugasan diperbarui.';
      closeAssignmentModal();
      await load();
    }
  } catch (cause: any) {
    assignmentError.value = errorMessage(cause, 'Gagal menyimpan penugasan.');
  } finally {
    submitting.value = false;
  }
}

async function doCancelAssignment() {
  if (!confirmCancelAssignment.value) return;
  submitting.value = true;
  clearMessages();
  try {
    await admin.cancelAssignment(confirmCancelAssignment.value.id);
    message.value = 'Penugasan dibatalkan.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal membatalkan penugasan.');
    messageError.value = true;
  } finally {
    confirmCancelAssignment.value = null;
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

    <LoadingState v-if="loading && !rows.length" />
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
        <div class="filter-chips" role="group" aria-label="Filter status eksekusi">
          <button
            v-for="option in executionFilterOptions"
            :key="option.value"
            type="button"
            :class="{ active: executionFilter === option.value }"
            @click="executionFilter = option.value"
          >
            {{ option.label }}
          </button>
        </div>
        <p v-if="matchingAssignmentCount !== null" class="meta">
          {{ matchingAssignmentCount }} penugasan cocok dengan filter ini.
        </p>
        <p v-if="!daySchedules.length" class="meta">
          Tidak ada jadwal pada tanggal ini.
          <template v-if="executionFilter !== 'all'">
            Hapus filter <button type="button" class="link-button" @click="executionFilter = 'all'">{{ executionFilterOptions.find(o => o.value === executionFilter)?.label }}</button> untuk melihat semua.
          </template>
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
              :title="expandedId === sc.id ? 'Sembunyikan penugasan' : 'Lihat penugasan'"
              @click="toggleExpand(sc)"
            >
              <ChevronDown v-if="expandedId === sc.id" class="icon-xs" aria-hidden="true" />
              <ChevronRight v-else class="icon-xs" aria-hidden="true" />
              {{ sc.assignments_count ?? sc.assignments?.length ?? 0 }} satpam
            </button>
            <div class="day-action-buttons">
              <button type="button" class="secondary" @click="startEdit(sc)">Edit</button>
              <button v-if="sc.status === 'draft'" type="button" class="primary" :disabled="submitting" @click="confirmPublish = sc">
                Terbitkan
              </button>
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
            <div class="assignment-list-head">
              <span class="meta">{{ assignmentSummaryText(sc) }}</span>
              <button
                v-if="sc.status !== 'cancelled'"
                type="button"
                class="secondary"
                :disabled="submitting"
                @click="openAddAssignment(sc)"
              >
                <Plus class="icon-xs" aria-hidden="true" /> Tambah petugas
              </button>
            </div>
            <p v-if="!(sc.assignments?.length)" class="meta">Belum ada penugasan.</p>
            <div v-else class="assignment-list">
              <article v-for="a in sc.assignments" :key="a.id" class="assignment-card">
                <div class="assignment-head">
                  <div class="assignment-guard">
                    <strong>{{ a.guard_user?.name ?? 'Satpam' }}</strong>
                    <span v-if="a.guard_user?.username" class="meta">{{ a.guard_user.username }}</span>
                  </div>
                  <div class="assignment-badges">
                    <span :class="['badge', executionStatusBadgeClass(a.execution_status)]">
                      {{ executionLabel(a) }}
                    </span>
                    <span v-if="a.outside_window" class="badge badge-amber">Di luar jam shift</span>
                  </div>
                </div>
                <div v-if="!(a.routes?.length)" class="field-help">Belum ada rute pada penugasan ini.</div>
                <div v-else class="assignment-routes">
                  <div v-for="route in a.routes" :key="`${a.id}-${route.route_id}`" class="assignment-route">
                    <div class="assignment-route-head">
                      <span class="mono route-name">{{ routeLabel(route) }}</span>
                      <span
                        :class="['route-progress', { 'target-met': (route.completed_runs ?? 0) >= routeTarget(route) }]"
                      >
                        {{ routeProgressLabel(route.completed_runs ?? 0, routeTarget(route)) }}
                      </span>
                    </div>
                    <span v-if="(route.completed_runs ?? 0) >= routeTarget(route)" class="route-mark">
                      Target tercapai
                    </span>
                    <span v-if="route.in_progress" class="route-mark route-mark-active">Patroli berjalan</span>
                    <span v-if="route.patrol_sessions?.length" class="patrol-links">
                      <RouterLink
                        v-for="session in route.patrol_sessions"
                        :key="session.id"
                        class="patrol-link"
                        :to="`/admin/patrol/${session.id}`"
                      >
                        Putaran {{ session.run_number }} · {{ patrolStatusLabel(session.status) }}
                      </RouterLink>
                    </span>
                  </div>
                </div>
                <p v-if="a.started_at || a.completed_at" class="field-help assignment-times">
                  <template v-if="a.started_at">Mulai {{ formatDateTime(a.started_at) }}</template>
                  <template v-if="a.started_at && a.completed_at"> · </template>
                  <template v-if="a.completed_at">Berakhir {{ formatDateTime(a.completed_at) }}</template>
                </p>
                <div class="assignment-actions">
                  <RouterLink
                    v-if="latestPatrolSession(a)"
                    class="secondary"
                    :to="`/admin/patrol/${latestPatrolSession(a)?.id}`"
                  >
                    Lihat patroli
                  </RouterLink>
                  <button
                    v-if="a.status !== 'cancelled' && !assignmentEditLocked(a)"
                    type="button"
                    class="secondary"
                    :disabled="submitting"
                    @click="openEditAssignment(sc, a)"
                  >
                    Edit rute
                  </button>
                  <span
                    v-if="a.status !== 'cancelled' && assignmentEditLocked(a)"
                    class="status-chip warn"
                  >
                    Terkunci
                  </span>
                  <span v-if="a.status !== 'cancelled' && assignmentEditLocked(a)" class="field-help">
                    Rute dan target dikunci karena tugas sudah dimulai.
                  </span>
                  <button
                    v-if="a.status !== 'cancelled' && a.execution_status !== 'completed'"
                    type="button"
                    class="danger"
                    :disabled="submitting"
                    @click="confirmCancelAssignment = a"
                  >
                    Batalkan
                  </button>
                </div>
              </article>
            </div>
          </div>
        </article>
      </aside>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="isCreate ? `Tambah jadwal · ${formatDayHeading(form.duty_date)}` : 'Edit jadwal'"
      :subtitle="isCreate
        ? 'Tentukan shift, tanggal, petugas, dan jam kerja jadwal baru.'
        : 'Perbarui jam kerja dan catatan jadwal.'"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form schedule-form" @submit.prevent="save">
        <section class="form-section" aria-labelledby="schedule-section-date">
          <div class="form-section-head">
            <h3 id="schedule-section-date">Shift &amp; tanggal</h3>
            <p class="form-section-help">Pilih shift dan tanggal tugas; keduanya tidak bisa diubah saat mengedit jadwal.</p>
          </div>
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
        </section>
        <section v-if="isCreate" class="form-section" aria-labelledby="schedule-section-guards">
          <div class="form-section-head">
            <h3 id="schedule-section-guards">Satpam (opsional)</h3>
            <p class="form-section-help">Pilih petugas yang langsung ditugaskan saat jadwal dibuat.</p>
          </div>
          <div v-if="selectedShift && !(selectedShift.routes?.length)" class="form-empty">
            <strong>Shift belum punya rute default</strong>
            <span class="field-help">Buat jadwal dulu, lalu tambah petugas dan pilih rute secara manual.</span>
          </div>
          <template v-else>
            <div v-if="!selectedShift" class="form-empty">
              <strong>Pilih shift terlebih dahulu</strong>
              <span class="field-help">Daftar satpam aktif tampil setelah shift yang memiliki rute default dipilih.</span>
            </div>
            <div v-else-if="!activeGuards.length" class="form-empty">
              <strong>Tidak ada satpam aktif</strong>
              <span class="field-help">Aktifkan akun petugas terlebih dahulu sebelum membuat jadwal.</span>
            </div>
            <div v-else class="guard-checklist">
              <label
                v-for="g in activeGuards"
                :key="g.id"
                class="guard-check-item choice-card"
                :class="{ selected: form.guard_user_ids.includes(g.id), checked: form.guard_user_ids.includes(g.id) }"
              >
                <input
                  type="checkbox"
                  :checked="form.guard_user_ids.includes(g.id)"
                  @change="toggleFormGuard(g.id)"
                />
                <span class="choice-card-copy">
                  <span class="choice-card-title">{{ g.name }}</span>
                  <span class="choice-card-help">{{ g.username }}</span>
                </span>
              </label>
            </div>
            <p class="field-help">
              {{ form.guard_user_ids.length }} satpam dipilih. Rute default shift disalin ke tiap penugasan dan targetnya bisa diubah setelah jadwal dibuat.
            </p>
          </template>
        </section>
        <section class="form-section" aria-labelledby="schedule-section-time">
          <div class="form-section-head">
            <h3 id="schedule-section-time">Jam &amp; toleransi</h3>
            <p class="form-section-help">Kosongkan jam mulai dan selesai untuk mengikuti jam shift. Shift dan tanggal tidak bisa diubah saat edit; batalkan lalu buat jadwal baru bila perlu.</p>
          </div>
          <div class="form-grid-2">
            <label class="form-field">Jam mulai (opsional)<DateTimeField v-model="form.starts_at" :base-date="form.duty_date" :default-time="shiftStart" /></label>
            <label class="form-field">Jam selesai (opsional)<DateTimeField v-model="form.ends_at" :base-date="form.duty_date" :default-time="shiftEnd" /></label>
            <label class="form-field">Toleransi datang awal (menit)<input v-model.number="form.early_start_minutes" type="number" min="0" max="1440" /></label>
            <label class="form-field">Toleransi terlambat (menit)<input v-model.number="form.late_grace_minutes" type="number" min="0" max="1440" /></label>
          </div>
          <div class="time-sync-row">
            <button type="button" class="secondary" :disabled="!selectedShift || !form.duty_date" @click="followShift">
              <RefreshCw class="icon-xs" aria-hidden="true" /> Ikuti jam shift
            </button>
            <span v-if="selectedShift" class="field-help mono">
              Shift {{ shiftStart }}–{{ shiftEnd }}
            </span>
          </div>
        </section>
        <section class="form-section" aria-labelledby="schedule-section-notes">
          <div class="form-section-head">
            <h3 id="schedule-section-notes">Catatan</h3>
            <p class="form-section-help">Instruksi tambahan untuk petugas yang ditugaskan pada jadwal ini (opsional).</p>
          </div>
          <label class="form-field">Catatan<textarea v-model="form.notes" rows="3" placeholder="Contoh: Koordinasi apel pagi di pos utama" /></label>
        </section>
        <div class="actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">
            {{ submitting ? 'Menyimpan...' : 'Simpan' }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <ModalDialog
      :open="!!assignmentModal"
      :title="assignmentModal?.mode === 'edit' ? 'Edit rute penugasan' : 'Tambah petugas'"
      :subtitle="assignmentModal?.mode === 'edit'
        ? 'Perbarui rute dan target putaran petugas.'
        : 'Pilih petugas dan atur rute yang dikerjakan.'"
      size="lg"
      @update:open="(open: boolean) => !open && closeAssignmentModal()"
    >
      <form v-if="assignmentModal" class="modal-form schedule-form" @submit.prevent="saveAssignment">
        <ValidationSummary :errors="assignmentError ? [assignmentError] : []" />
        <p v-if="assignmentError" class="notice error" role="alert">{{ assignmentError }}</p>
        <section class="form-section" aria-labelledby="assignment-section-guards">
          <div class="form-section-head">
            <h3 id="assignment-section-guards">Jadwal &amp; petugas</h3>
            <p class="form-section-help">Petugas yang dipilih akan menerima jadwal ini saat disinkronkan.</p>
          </div>
          <p class="assignment-context">
            <strong>{{ formatDayHeading(String(assignmentModal.schedule.duty_date).slice(0, 10)) }}</strong>
            <span>{{ shiftName(assignmentModal.schedule) }}</span>
          </p>
          <template v-if="assignmentModal.mode === 'create'">
            <div v-if="!(scheduleShift(assignmentModal.schedule)?.routes?.length)" class="form-empty">
              <strong>Shift belum punya rute default</strong>
              <span class="field-help">Pilih minimal satu rute secara manual di bagian Rute &amp; target putaran.</span>
            </div>
            <div v-if="!guardChoicesFor(assignmentModal.schedule).length" class="form-empty">
              <strong>Tidak ada satpam aktif yang bisa ditugaskan</strong>
              <span class="field-help">Aktifkan atau tambahkan akun petugas terlebih dahulu.</span>
            </div>
            <div v-else class="guard-checklist">
              <label
                v-for="g in guardChoicesFor(assignmentModal.schedule)"
                :key="g.id"
                class="guard-check-item choice-card"
                :class="{ selected: assignmentForm.guard_user_ids.includes(g.id), checked: assignmentForm.guard_user_ids.includes(g.id) }"
              >
                <input
                  type="checkbox"
                  :checked="assignmentForm.guard_user_ids.includes(g.id)"
                  @change="toggleAssignmentGuard(g.id)"
                />
                <span class="choice-card-copy">
                  <span class="choice-card-title">{{ g.name }}</span>
                  <span class="choice-card-help">{{ g.username }}</span>
                </span>
              </label>
            </div>
          </template>
          <p v-else class="assignment-context">
            <span>Satpam</span>
            <strong>{{ assignmentModal.assignment?.guard_user?.name ?? 'Satpam' }}</strong>
          </p>
        </section>
        <section class="form-section" aria-labelledby="assignment-section-routes">
          <div class="section-head">
            <div class="form-section-head">
              <h3 id="assignment-section-routes">Rute &amp; target putaran</h3>
              <p class="form-section-help">Template rute shift disalin sebagai nilai awal; rute dan target masih bisa diubah.</p>
            </div>
            <button type="button" class="secondary route-add" @click="addAssignmentRoute">
              <Plus class="icon-xs" aria-hidden="true" /> Tambah rute
            </button>
          </div>
          <div v-if="!assignmentForm.routes.length" class="form-empty">
            <strong>Belum ada rute</strong>
            <span class="field-help">Pilih minimal satu rute. Tambahkan rute dengan tombol Tambah rute.</span>
          </div>
          <div v-for="(routeRow, index) in assignmentForm.routes" :key="index" class="route-row">
            <label class="form-field">
              Rute
              <select v-model="routeRow.route_id" required>
                <option value="">Pilih rute</option>
                <option v-for="route in editableRoutes" :key="route.id" :value="route.id">
                  {{ routeOptionLabel(route) }}
                </option>
              </select>
            </label>
            <label class="form-field route-target">
              Target putaran
              <input v-model.number="routeRow.expected_patrol_count" type="number" min="1" max="50" required />
            </label>
            <button type="button" class="danger route-remove" @click="removeAssignmentRoute(index)">Hapus</button>
          </div>
        </section>
        <div class="actions">
          <button type="button" class="secondary" @click="closeAssignmentModal">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">
            {{ submitting ? 'Menyimpan...' : 'Simpan' }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <ConfirmDialog
      :open="!!confirmPublish"
      title="Terbitkan jadwal"
      :message="`Terbitkan jadwal ini? ${confirmPublish?.assignments_count ?? confirmPublish?.assignments?.length ?? 0} petugas akan menerima jadwal saat sinkronisasi.`"
      confirm-label="Terbitkan"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (confirmPublish = null)"
      @confirm="doPublish"
    />
    <ConfirmDialog
      :open="!!confirmCancel"
      title="Batalkan jadwal"
      message="Jadwal dibatalkan dan semua penugasan aktif di dalamnya ikut dibatalkan. Tercatat audit."
      danger
      confirm-label="Batalkan"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (confirmCancel = null)"
      @confirm="doCancel"
    />
    <ConfirmDialog
      :open="!!confirmCancelAssignment"
      title="Batalkan penugasan"
      message="Penugasan dibatalkan dan tidak dihapus permanen. Riwayat patroli tetap tersimpan."
      danger
      confirm-label="Batalkan"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (confirmCancelAssignment = null)"
      @confirm="doCancelAssignment"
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
.time-sync-row {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
}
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

.expand-body {
  padding: 10px 0 4px;
  display: grid;
  gap: 8px;
}

.assignment-list-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  flex-wrap: wrap;
}

.assignment-list {
  display: grid;
  gap: 8px;
}

.assignment-card {
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
  padding: 9px;
  display: grid;
  gap: 7px;
  background: var(--glass-input, transparent);
}

.assignment-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8px;
}

.assignment-guard {
  display: grid;
  min-width: 0;
  gap: 1px;
}

.assignment-routes {
  display: grid;
  gap: 6px;
}

.assignment-route {
  display: grid;
  gap: 2px;
  border-top: 1px dashed var(--divider-color);
  padding-top: 5px;
}

.assignment-route:first-child {
  border-top: none;
  padding-top: 0;
}

.assignment-route-head {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 8px;
}

.route-name {
  min-width: 0;
  overflow-wrap: anywhere;
  font-size: 12px;
}

.route-progress {
  flex-shrink: 0;
  font-size: 12px;
  font-weight: 600;
  color: var(--text-secondary);
}

.route-progress.target-met {
  color: var(--sem-green);
}

.route-mark {
  font-size: 11px;
  color: var(--sem-green);
}

.route-mark-active {
  color: var(--sem-amber);
}

.patrol-links {
  display: flex;
  flex-wrap: wrap;
  gap: 4px 8px;
}

.patrol-link {
  font-size: 11px;
  color: var(--link, #2563eb);
  text-decoration: underline;
}

.assignment-times {
  margin: 0;
}

.assignment-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px;
}

.assignment-actions .secondary,
.assignment-actions .danger,
.assignment-list-head .secondary,
.route-add,
.route-remove {
  font-size: 12px;
  padding: 5px 10px;
}

.schedule-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(300px, 390px);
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
  gap: 16px;
}
.schedule-form input:not([type='checkbox']):not([type='radio']),
.schedule-form select,
.schedule-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
.section-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}
.section-head .form-section-head {
  flex: 1 1 260px;
}
.section-head > button {
  flex-shrink: 0;
}
.guard-checklist {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  gap: 10px;
  max-height: 260px;
  overflow-y: auto;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  padding: 12px;
  background: var(--glass-input);
}
.assignment-context {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 6px;
  margin: 0;
  padding: 10px 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
  font-size: 12.5px;
  color: var(--text-secondary);
}
.assignment-context strong {
  font-weight: 600;
  color: var(--text-primary);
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
@media (max-width: 760px) {
  .section-head > button {
    width: 100%;
    justify-content: center;
  }
}
.filter-chips {
  display: flex;
  flex-wrap: wrap;
  gap: 5px;
  margin-bottom: 8px;
}
.filter-chips button {
  border: 1px solid var(--glass-border-color);
  background: transparent;
  color: var(--text-secondary);
  border-radius: 6px;
  padding: 4px 9px;
  font-size: 11.5px;
  cursor: pointer;
}
.filter-chips button.active {
  background: var(--sem-blue-bg);
  border-color: var(--sem-blue-border);
  color: var(--text-primary);
}
.link-button {
  border: 0;
  background: none;
  color: var(--link, #2563eb);
  cursor: pointer;
  font: inherit;
  padding: 0;
  text-decoration: underline;
}
</style>
