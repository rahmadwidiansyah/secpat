<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RouterLink } from 'vue-router';
import { ChevronDown, ChevronRight, Plus } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import { formatDateTime, scheduleTimeError, toDateTimeLocal, todayLocalDate } from '../../lib/datetime';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import DateTimeField from '../../components/ui/DateTimeField.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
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
  draft: 'Draft',
  published: 'Published',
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

function blankForm(): ScheduleForm {
  return {
    shift_id: '',
    duty_date: todayLocalDate(),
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
      admin.list('/admin/schedules', { per_page: 200 }),
      admin.list('/admin/shifts', { per_page: 200 }),
    ]);
  } catch {
    error.value = 'Tidak bisa memuat jadwal atau shift.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function startCreate() {
  editor.value = 'create';
  form.value = blankForm();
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

function shiftName(s: Schedule) {
  return s.shift?.name ?? '-';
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
    message.value = 'Jadwal dipublish.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal publish jadwal.');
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
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah jadwal
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : '']">{{ message }}</p>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada jadwal." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Tanggal</th>
            <th>Shift</th>
            <th>Jam</th>
            <th>Penugasan</th>
            <th>Status</th>
            <th>Aksi</th>
          </tr>
        </thead>
        <tbody>
          <template v-for="s in rows" :key="s.id">
          <tr>
            <td class="mono">{{ String(s.duty_date).slice(0, 10) }}</td>
            <td>
              <span class="mono">{{ s.shift?.code ?? '-' }}</span> — {{ shiftName(s) }}
            </td>
            <td class="mono">
              {{ formatDateTime(s.starts_at) }} <small class="field-help">s.d.</small> {{ formatDateTime(s.ends_at) }}
            </td>
            <td>
              <button
                type="button"
                class="expand-count"
                :aria-expanded="expandedId === s.id"
                :title="expandedId === s.id ? 'Sembunyikan satpam' : 'Lihat satpam'"
                @click="toggleExpand(s)"
              >
                <ChevronDown v-if="expandedId === s.id" class="icon-xs" aria-hidden="true" />
                <ChevronRight v-else class="icon-xs" aria-hidden="true" />
                {{ s.assignments_count ?? s.assignments?.length ?? 0 }} satpam
              </button>
            </td>
            <td>
              <span :class="['status-chip', `st-${s.status}`]">{{ statusLabel(s.status) }}</span>
            </td>
            <td>
              <div class="row-actions">
                <button type="button" class="secondary" @click="startEdit(s)">Edit</button>
                <button v-if="s.status === 'draft'" type="button" class="primary" :disabled="submitting" @click="publish(s)">
                  Publish
                </button>
                <RouterLink class="secondary" :to="{ path: '/admin/assignments', query: { schedule_id: s.id } }">
                  Atur penugasan
                </RouterLink>
                <button
                  v-if="s.status === 'draft' || s.status === 'published'"
                  type="button"
                  class="danger"
                  :disabled="submitting"
                  @click="confirmCancel = s"
                >
                  Batalkan
                </button>
                <button
                  v-else-if="s.status === 'cancelled'"
                  type="button"
                  class="danger"
                  :disabled="submitting"
                  @click="confirmPurge = s"
                >
                  Hapus
                </button>
              </div>
            </td>
          </tr>
          <!-- Expanded row: daftar satpam -->
          <tr v-if="expandedId === s.id" class="expand-row">
            <td colspan="6">
              <div class="expand-body">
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
                        <span :class="['status-chip', `st-${a.status}`]">{{ a.status }}</span>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </td>
          </tr>
          </template>
        </tbody>
      </table>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="isCreate ? 'Tambah jadwal' : 'Edit jadwal'"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form" @submit.prevent="save">
        <label>
          Shift
          <select v-model="form.shift_id" :disabled="!isCreate" required>
            <option value="">Pilih shift</option>
            <option v-for="shift in shifts" :key="shift.id" :value="shift.id">
              {{ shift.code }} — {{ shift.name }} ({{ String(shift.starts_at).slice(0, 5) }}–{{ String(shift.ends_at).slice(0, 5) }})
            </option>
          </select>
        </label>
        <label>Tanggal<DateTimeField v-model="form.duty_date" :with-time="false" :clearable="false" :disabled="!isCreate" /></label>
        <label>Jam mulai (opsional)<DateTimeField v-model="form.starts_at" :base-date="form.duty_date" :default-time="shiftStart" /></label>
        <label>Jam selesai (opsional)<DateTimeField v-model="form.ends_at" :base-date="form.duty_date" :default-time="shiftEnd" /></label>
        <label>Toleransi datang awal (menit)<input v-model.number="form.early_start_minutes" type="number" min="0" max="1440" /></label>
        <label>Toleransi terlambat (menit)<input v-model.number="form.late_grace_minutes" type="number" min="0" max="1440" /></label>
        <label class="form-span">Catatan<textarea v-model="form.notes" rows="3" /></label>
        <p class="field-help form-span">
          Kosongkan jam mulai dan selesai untuk mengikuti jam shift. Shift dan tanggal tidak bisa diubah saat edit; batalkan lalu buat jadwal baru bila perlu.
        </p>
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
      message="Jadwal ditandai cancelled dan tidak bisa dipublish lagi. Tercatat audit."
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
</style>
