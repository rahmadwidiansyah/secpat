<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { useRoute } from 'vue-router';
import { Plus, Users } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import { formatDateTime } from '../../lib/datetime';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type Guard = { id: string; name: string; username: string; status: string };
type Route = { id: string; code: string; name: string; is_active: boolean };
type Shift = { id: string; code: string; name: string };
type Schedule = {
  id: string;
  duty_date: string;
  starts_at: string;
  ends_at: string;
  status: string;
  assignments_count?: number;
  shift?: Shift | null;
};
type Assignment = {
  id: string;
  schedule_id: string;
  guard_user_id: string;
  route_id: string;
  window_start_at: string;
  window_end_at: string;
  status: string;
  expected_patrol_count: number;
  schedule?: Schedule | null;
  guard_user?: { id: string; name: string; username: string } | null;
  route?: { id: string; code: string; name: string } | null;
};
type AssignmentForm = { schedule_id: string; guard_user_id: string; route_id: string; expected_patrol_count: number };
type BulkForm = { schedule_id: string; guard_user_ids: string[]; route_id: string; expected_patrol_count: number };

const STATUS_LABELS: Record<string, string> = {
  assigned: 'Ditugaskan',
  accepted: 'Diterima',
  completed: 'Selesai',
  cancelled: 'Dibatalkan',
};

const route = useRoute();
const rows = ref<Assignment[]>([]);
const schedules = ref<Schedule[]>([]);
const guards = ref<Guard[]>([]);
const routes = ref<Route[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
const submitting = ref(false);
const editing = ref<Assignment | null>(null);
const creating = ref(false);
const bulkCreating = ref(false);
const confirmCancel = ref<Assignment | null>(null);
const confirmPurge = ref<Assignment | null>(null);
const form = ref<AssignmentForm>(blankForm());
const bulkForm = ref<BulkForm>(blankBulkForm());
const filters = ref({ schedule_id: '', status: '' });

// Sudah ditugaskan ke jadwal yang dipilih di bulk form
const alreadyAssignedGuardIds = computed(() =>
  bulkForm.value.schedule_id
    ? rows.value
        .filter(r => r.schedule_id === bulkForm.value.schedule_id && r.status !== 'cancelled')
        .map(r => r.guard_user_id)
    : [],
);

function blankForm(): AssignmentForm {
  return { schedule_id: '', guard_user_id: '', route_id: '', expected_patrol_count: 1 };
}

function blankBulkForm(): BulkForm {
  return { schedule_id: '', guard_user_ids: [], route_id: '', expected_patrol_count: 1 };
}

function statusLabel(status: string) {
  return STATUS_LABELS[status] ?? status;
}

function scheduleLabel(s: Schedule) {
  const date = String(s.duty_date).slice(0, 10);
  const shift = s.shift ? `${s.shift.code} — ${s.shift.name}` : '';
  return shift ? `${date} · ${shift}` : date;
}

async function load() {
  loading.value = true;
  error.value = null;
  const params: Record<string, unknown> = { per_page: 100 };
  if (filters.value.schedule_id) params.schedule_id = filters.value.schedule_id;
  if (filters.value.status) params.status = filters.value.status;
  try {
    [rows.value, schedules.value, guards.value, routes.value] = await Promise.all([
      admin.list('/admin/assignments', params),
      admin.list('/admin/schedules', { per_page: 200 }),
      admin.list('/admin/guards', { per_page: 100 }),
      admin.list('/admin/routes', { per_page: 200 }),
    ]);
  } catch {
    error.value = 'Tidak bisa memuat penugasan atau data pendukung.';
  } finally {
    loading.value = false;
  }
}

onMounted(async () => {
  await load();
  const prefill = typeof route.query.schedule_id === 'string' ? route.query.schedule_id : '';
  if (prefill && schedules.value.some(s => s.id === prefill)) {
    form.value.schedule_id = prefill;
    creating.value = true;
  }
});

function clearMessages() {
  message.value = null;
  messageError.value = false;
}

const activeSchedules = computed(() => schedules.value.filter(s => s.status !== 'cancelled'));

const scheduleOptions = computed(() => {
  if (editing.value?.schedule?.status === 'cancelled') {
    return [...activeSchedules.value, editing.value.schedule];
  }
  return activeSchedules.value;
});

const selectedSchedule = computed(() => {
  if (editing.value) {
    return editing.value.schedule ?? schedules.value.find(s => s.id === editing.value?.schedule_id) ?? null;
  }
  return schedules.value.find(s => s.id === form.value.schedule_id) ?? null;
});

const selectedBulkSchedule = computed(() =>
  schedules.value.find(s => s.id === bulkForm.value.schedule_id) ?? null,
);

const guardOptions = computed(() =>
  guards.value.filter(g => g.status === 'active' || g.id === form.value.guard_user_id),
);

// Untuk bulk: semua aktif, tandai yang sudah ditugaskan
const bulkGuardOptions = computed(() =>
  guards.value.filter(g => g.status === 'active'),
);

const routeOptions = computed(() =>
  routes.value.filter(r => r.is_active || r.id === form.value.route_id),
);
const bulkRouteOptions = computed(() =>
  routes.value.filter(r => r.is_active || r.id === bulkForm.value.route_id),
);

function toggleBulkGuard(id: string) {
  const idx = bulkForm.value.guard_user_ids.indexOf(id);
  if (idx === -1) {
    bulkForm.value.guard_user_ids.push(id);
  } else {
    bulkForm.value.guard_user_ids.splice(idx, 1);
  }
}

function selectAllGuards() {
  bulkForm.value.guard_user_ids = bulkGuardOptions.value
    .filter(g => !alreadyAssignedGuardIds.value.includes(g.id))
    .map(g => g.id);
}

function clearGuardSelection() {
  bulkForm.value.guard_user_ids = [];
}

function startCreate() {
  creating.value = true;
  bulkCreating.value = false;
  editing.value = null;
  form.value = blankForm();
  if (filters.value.schedule_id) form.value.schedule_id = filters.value.schedule_id;
  clearMessages();
}

function startBulkCreate() {
  bulkCreating.value = true;
  creating.value = false;
  editing.value = null;
  bulkForm.value = blankBulkForm();
  if (filters.value.schedule_id) bulkForm.value.schedule_id = filters.value.schedule_id;
  clearMessages();
}

function startEdit(assignment: Assignment) {
  creating.value = false;
  bulkCreating.value = false;
  editing.value = assignment;
  form.value = {
    schedule_id: assignment.schedule_id,
    guard_user_id: assignment.guard_user_id,
    route_id: assignment.route_id,
    expected_patrol_count: assignment.expected_patrol_count ?? 1,
  };
  clearMessages();
}

function closeForm() {
  creating.value = false;
  bulkCreating.value = false;
  editing.value = null;
  form.value = blankForm();
  bulkForm.value = blankBulkForm();
}

async function save() {
  clearMessages();
  if (!form.value.schedule_id || !form.value.guard_user_id || !form.value.route_id) {
    message.value = 'Jadwal, satpam, dan rute wajib dipilih.';
    messageError.value = true;
    return;
  }
  submitting.value = true;
  try {
    if (editing.value) {
      await admin.updateAssignment(editing.value.id, {
        route_id: form.value.route_id,
        expected_patrol_count: Number(form.value.expected_patrol_count) || 1,
      });
      message.value = 'Penugasan diperbarui.';
    } else {
      await admin.createAssignment({
        schedule_id: form.value.schedule_id,
        guard_user_id: form.value.guard_user_id,
        route_id: form.value.route_id,
        expected_patrol_count: Number(form.value.expected_patrol_count) || 1,
      });
      message.value = 'Penugasan ditambahkan.';
    }
    closeForm();
    await load();
  } catch (cause: unknown) {
    message.value = errorMessage(cause, 'Gagal memproses penugasan.');
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

async function saveBulk() {
  clearMessages();
  if (!bulkForm.value.schedule_id || !bulkForm.value.route_id) {
    message.value = 'Jadwal dan rute wajib dipilih.';
    messageError.value = true;
    return;
  }
  if (!bulkForm.value.guard_user_ids.length) {
    message.value = 'Pilih minimal satu satpam.';
    messageError.value = true;
    return;
  }
  submitting.value = true;
  try {
    const result = await admin.bulkCreateAssignments(
      bulkForm.value.schedule_id,
      bulkForm.value.guard_user_ids,
      bulkForm.value.route_id,
      Number(bulkForm.value.expected_patrol_count) || 1,
    );
    if (result.failed.length === 0) {
      message.value = `${result.succeeded.length} penugasan berhasil dibuat.`;
    } else {
      const failedNames = result.failed
        .map(f => guards.value.find(g => g.id === f.guard_user_id)?.name ?? f.guard_user_id)
        .join(', ');
      message.value = `${result.succeeded.length} berhasil. Gagal: ${failedNames}.`;
      messageError.value = true;
    }
    closeForm();
    await load();
  } catch (cause: unknown) {
    message.value = errorMessage(cause, 'Gagal membuat penugasan massal.');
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
    await admin.cancelAssignment(confirmCancel.value.id);
    message.value = 'Penugasan dibatalkan.';
    await load();
  } catch (cause: unknown) {
    message.value = errorMessage(cause, 'Gagal membatalkan penugasan.');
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
    await admin.purgeAssignment(confirmPurge.value.id);
    message.value = 'Penugasan dihapus permanen.';
    await load();
  } catch (cause: unknown) {
    message.value = errorMessage(cause, 'Gagal menghapus penugasan.');
    messageError.value = true;
  } finally {
    confirmPurge.value = null;
    submitting.value = false;
  }
}

function applyFilters() {
  load();
}
</script>

<template>
  <main>
    <PageTopbar title="Penugasan" subtitle="Alokasi satpam dan rute pada setiap jadwal shift">
      <template #actions>
        <button type="button" class="secondary" @click="startBulkCreate">
          <Users class="icon-xs" aria-hidden="true" /> Tugaskan massal
        </button>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah satu
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : '']">{{ message }}</p>

    <div class="filters">
      <label>
        Jadwal
        <select v-model="filters.schedule_id" @change="applyFilters">
          <option value="">Semua jadwal</option>
          <option v-for="s in schedules" :key="s.id" :value="s.id">{{ scheduleLabel(s) }}</option>
        </select>
      </label>
      <label>
        Status
        <select v-model="filters.status" @change="applyFilters">
          <option value="">Semua status</option>
          <option value="assigned">Ditugaskan</option>
          <option value="accepted">Diterima</option>
          <option value="completed">Selesai</option>
          <option value="cancelled">Dibatalkan</option>
        </select>
      </label>
    </div>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada penugasan." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Jadwal</th>
            <th>Satpam</th>
            <th>Rute</th>
            <th>Jendela</th>
            <th>Status</th>
            <th>Aksi</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="a in rows" :key="a.id">
            <td>
              <strong class="mono">{{ a.schedule ? String(a.schedule.duty_date).slice(0, 10) : '-' }}</strong>
              <small class="field-help" style="display:block;">{{ a.schedule?.shift?.name ?? '-' }}</small>
            </td>
            <td><strong>{{ a.guard_user?.name ?? a.guard_user_id }}</strong></td>
            <td>
              <span class="mono">{{ a.route?.code ?? '-' }}</span> — {{ a.route?.name ?? a.route_id }}
            </td>
            <td class="mono">
              {{ formatDateTime(a.window_start_at) }} <small class="field-help">s.d.</small> {{ formatDateTime(a.window_end_at) }}
            </td>
            <td>
              <span :class="['status-chip', `st-${a.status}`]">{{ statusLabel(a.status) }}</span>
            </td>
            <td>
              <div class="row-actions">
                <button type="button" class="secondary" @click="startEdit(a)">Edit</button>
                <button
                  v-if="a.status !== 'cancelled'"
                  type="button"
                  class="danger"
                  :disabled="submitting"
                  @click="confirmCancel = a"
                >
                  Batalkan
                </button>
                <button
                  v-else-if="a.status === 'cancelled'"
                  type="button"
                  class="danger"
                  :disabled="submitting"
                  @click="confirmPurge = a"
                >
                  Hapus
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Modal: tambah satu penugasan -->
    <ModalDialog
      :open="creating || !!editing"
      :title="editing ? 'Edit penugasan' : 'Tambah penugasan'"
      @update:open="(open: boolean) => !open && closeForm()"
    >
      <form v-if="creating || editing" class="modal-form" @submit.prevent="save">
        <label class="form-span">
          Jadwal
          <select v-model="form.schedule_id" :disabled="!!editing" required>
            <option value="">Pilih jadwal</option>
            <option v-for="s in scheduleOptions" :key="s.id" :value="s.id">
              {{ scheduleLabel(s) }}
            </option>
          </select>
        </label>
        <label>
          Satpam
          <select v-model="form.guard_user_id" :disabled="!!editing" required>
            <option value="">Pilih satpam</option>
            <option v-for="g in guardOptions" :key="g.id" :value="g.id">
              {{ g.name }}{{ g.status === 'active' ? '' : ' (nonaktif)' }}
            </option>
          </select>
        </label>
        <label>
          Rute
          <select v-model="form.route_id" required>
            <option value="">Pilih rute</option>
            <option v-for="r in routeOptions" :key="r.id" :value="r.id">
              {{ r.code }} — {{ r.name }}{{ r.is_active ? '' : ' (nonaktif)' }}
            </option>
          </select>
        </label>
        <label class="form-span">
          Jumlah patroli
          <input v-model.number="form.expected_patrol_count" type="number" min="1" max="50" />
        </label>
        <p v-if="selectedSchedule" class="field-help form-span">
          Jendela tugas mengikuti jadwal: {{ formatDateTime(selectedSchedule.starts_at) }} s.d. {{ formatDateTime(selectedSchedule.ends_at) }}.
          <template v-if="editing">
            Jendela tersimpan: {{ formatDateTime(editing?.window_start_at) }} s.d. {{ formatDateTime(editing?.window_end_at) }}.
          </template>
        </p>
        <p v-if="editing" class="field-help form-span">
          Jadwal dan satpam tidak bisa diubah saat edit. Batalkan penugasan lalu buat yang baru bila perlu.
        </p>
        <div class="actions">
          <button type="button" class="secondary" @click="closeForm">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">
            {{ submitting ? 'Menyimpan...' : 'Simpan' }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <!-- Modal: tugaskan massal -->
    <ModalDialog
      :open="bulkCreating"
      title="Tugaskan massal ke jadwal"
      size="lg"
      @update:open="(open: boolean) => !open && closeForm()"
    >
      <form v-if="bulkCreating" class="modal-form" @submit.prevent="saveBulk">
        <label class="form-span">
          Jadwal
          <select v-model="bulkForm.schedule_id" required>
            <option value="">Pilih jadwal</option>
            <option v-for="s in activeSchedules" :key="s.id" :value="s.id">
              {{ scheduleLabel(s) }}
            </option>
          </select>
        </label>
        <label>
          Rute
          <select v-model="bulkForm.route_id" required>
            <option value="">Pilih rute</option>
            <option v-for="r in bulkRouteOptions" :key="r.id" :value="r.id">
              {{ r.code }} — {{ r.name }}{{ r.is_active ? '' : ' (nonaktif)' }}
            </option>
          </select>
        </label>
        <label>
          Jumlah patroli per satpam
          <input v-model.number="bulkForm.expected_patrol_count" type="number" min="1" max="50" />
        </label>

        <div class="form-span">
          <div class="bulk-guard-header">
            <span>Satpam (pilih yang akan ditugaskan)</span>
            <div class="bulk-guard-actions">
              <button type="button" class="secondary" @click="selectAllGuards">Pilih semua</button>
              <button type="button" class="secondary" @click="clearGuardSelection">Hapus pilihan</button>
            </div>
          </div>
          <p v-if="!bulkGuardOptions.length" class="field-help">Tidak ada satpam aktif.</p>
          <div v-else class="guard-checklist">
            <label
              v-for="g in bulkGuardOptions"
              :key="g.id"
              class="guard-check-item"
              :class="{ 'already-assigned': alreadyAssignedGuardIds.includes(g.id) }"
            >
              <input
                type="checkbox"
                :value="g.id"
                :checked="bulkForm.guard_user_ids.includes(g.id)"
                :disabled="alreadyAssignedGuardIds.includes(g.id)"
                @change="toggleBulkGuard(g.id)"
              />
              {{ g.name }}
              <span v-if="alreadyAssignedGuardIds.includes(g.id)" class="field-help">(sudah ditugaskan)</span>
            </label>
          </div>
          <p class="field-help" style="margin-top: 6px;">
            {{ bulkForm.guard_user_ids.length }} satpam dipilih.
          </p>
        </div>

        <p v-if="selectedBulkSchedule" class="field-help form-span">
          Jendela tugas mengikuti jadwal: {{ formatDateTime(selectedBulkSchedule.starts_at) }} s.d. {{ formatDateTime(selectedBulkSchedule.ends_at) }}.
        </p>
        <div class="actions">
          <button type="button" class="secondary" @click="closeForm">Batal</button>
          <button type="submit" class="primary" :disabled="submitting || !bulkForm.guard_user_ids.length">
            {{ submitting ? 'Menyimpan...' : `Tugaskan ${bulkForm.guard_user_ids.length} satpam` }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <ConfirmDialog
      :open="!!confirmCancel"
      title="Batalkan penugasan"
      message="Penugasan ditandai cancelled dan tidak dihapus permanen. Tercatat di audit log."
      danger
      confirm-label="Batalkan"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (confirmCancel = null)"
      @confirm="doCancel"
    />
    <ConfirmDialog
      :open="!!confirmPurge"
      title="Hapus permanen penugasan"
      message="Data penugasan dihapus dari database dan tidak bisa dikembalikan. Audit log tetap menyimpan riwayat tindakan."
      danger
      confirm-label="Hapus permanen"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (confirmPurge = null)"
      @confirm="doPurge"
    />
  </main>
</template>

<style scoped>
.bulk-guard-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 8px;
  gap: 8px;
  flex-wrap: wrap;
}

.bulk-guard-actions {
  display: flex;
  gap: 6px;
}

.guard-checklist {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(180px, 1fr));
  gap: 6px;
  max-height: 260px;
  overflow-y: auto;
  border: 1px solid var(--border, #e2e8f0);
  border-radius: 6px;
  padding: 10px;
}

.guard-check-item {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 0.875rem;
  cursor: pointer;
  padding: 4px 6px;
  border-radius: 4px;
}

.guard-check-item:hover {
  background: var(--surface-hover, rgba(0,0,0,0.04));
}

.guard-check-item.already-assigned {
  opacity: 0.5;
  cursor: not-allowed;
}
</style>
