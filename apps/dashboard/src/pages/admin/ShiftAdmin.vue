<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import { Plus, RefreshCw, Search } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import {
  buildFieldPayload,
  createFormDefaults,
  editFormValues,
  validateRequiredFields,
} from '../../lib/admin-crud';
import { shiftCode } from '../../lib/codegen';
import { watchErrorsToast, watchMessageToast } from '../../composables/useToast';
import type { AdminField } from '../../types/admin';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import { normalizeRouteRows, templateRows, validateRouteRows, type RouteTargetRow } from '../../lib/scheduleRoutes';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import ValidationSummary from '../../components/state/ValidationSummary.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

const fields: AdminField[] = [
  { key: 'code', label: 'Kode', required: true, placeholder: 'SH-PAGI' },
  { key: 'name', label: 'Nama', required: true, placeholder: 'Shift Pagi' },
  { key: 'starts_at', label: 'Jam mulai', type: 'time', required: true },
  { key: 'ends_at', label: 'Jam selesai', type: 'time', required: true },
  { key: 'crosses_midnight', label: 'Melewati tengah malam', type: 'checkbox', help: 'Centang bila shift berakhir pada hari berikutnya.' },
  { key: 'is_active', label: 'Aktif', type: 'checkbox', defaultValue: true },
];

type ShiftRoute = {
  route_id: string;
  route_code?: string | null;
  route_name?: string | null;
  expected_patrol_count: number;
  sort_order?: number;
};

type ShiftRow = {
  id: string;
  code: string;
  name: string;
  starts_at: string;
  ends_at: string;
  crosses_midnight: boolean;
  is_active: boolean;
  routes?: ShiftRoute[];
};

type RouteOption = { id: string; code: string; name: string; is_active?: boolean };

const rows = ref<ShiftRow[]>([]);
const availableRoutes = ref<RouteOption[]>([]);
const routeRows = ref<RouteTargetRow[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);
const editor = ref<false | 'create' | ShiftRow>(false);
const form = ref<Record<string, any>>({});
const confirmDelete = ref<ShiftRow | null>(null);
const submitting = ref(false);
const validation = ref<string[]>([]);
watchMessageToast(message, messageError);
watchErrorsToast(validation);
const query = ref('');
const statusFilter = ref('');
const codeTouched = ref(false);

const isCreate = computed(() => editor.value === 'create');
const editingRow = computed(() =>
  editor.value !== false && editor.value !== 'create' ? editor.value : null,
);
const existingCodes = computed(() =>
  rows.value.filter((row) => row.id !== editingRow.value?.id).map((row) => row.code),
);

const activeCount = computed(() => rows.value.filter((r) => r.is_active).length);
const inactiveCount = computed(() => rows.value.filter((r) => !r.is_active).length);
const midnightCount = computed(() => rows.value.filter((r) => r.crosses_midnight).length);

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter((r) => {
    if (statusFilter.value === 'active' && !r.is_active) return false;
    if (statusFilter.value === 'inactive' && r.is_active) return false;
    if (!q) return true;
    return r.code.toLowerCase().includes(q) || r.name.toLowerCase().includes(q);
  });
});

async function load() {
  loading.value = true;
  error.value = null;
  try {
    [rows.value, availableRoutes.value] = await Promise.all([
      admin.list('/admin/shifts', { per_page: 200 }),
      admin.list('/admin/routes', { per_page: 200 }),
    ]);
  } catch {
    error.value = 'Tidak bisa memuat shift atau rute.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function clearMessages() {
  message.value = null;
  messageError.value = false;
}

function generatedCode(): string {
  const name = String(form.value.name ?? '').trim();
  return name ? shiftCode(name, existingCodes.value, 30) : '';
}

function regenerateCode() {
  codeTouched.value = false;
  form.value.code = generatedCode();
}

function ensureCode() {
  if (!String(form.value.code ?? '').trim()) form.value.code = generatedCode();
}

watch(
  () => form.value.name,
  () => {
    if (!isCreate.value || codeTouched.value) return;
    form.value.code = generatedCode();
  },
);

function startCreate() {
  editor.value = 'create';
  codeTouched.value = false;
  form.value = createFormDefaults(fields);
  routeRows.value = [];
  validation.value = [];
  clearMessages();
}

function startEdit(row: ShiftRow) {
  editor.value = row;
  codeTouched.value = true;
  form.value = editFormValues(fields, row);
  routeRows.value = templateRows(row.routes ?? []);
  validation.value = [];
  clearMessages();
}

function cancel() {
  editor.value = false;
  form.value = {};
  routeRows.value = [];
  validation.value = [];
}

function addRouteRow() {
  routeRows.value.push({ route_id: '', expected_patrol_count: 1 });
}

function removeRouteRow(index: number) {
  routeRows.value.splice(index, 1);
}

function routeSummary(row: ShiftRow): string {
  const routes = row.routes ?? [];
  if (!routes.length) return 'Belum ada rute default';
  return routes
    .map((r) => `${r.route_code ?? '-'} · ${r.route_name ?? 'Rute'} (${Number(r.expected_patrol_count) || 0} putaran)`)
    .join(' · ');
}

function routeOptionLabel(route: RouteOption): string {
  return `${route.code} · ${route.name}${route.is_active === false ? ' (nonaktif)' : ''}`;
}

function clearFilters() {
  statusFilter.value = '';
  query.value = '';
}

const shortTime = (value: unknown) => String(value ?? '').slice(0, 5) || '-';

async function save() {
  validation.value = [];
  clearMessages();
  ensureCode();
  const missing = validateRequiredFields(fields, form.value);
  if (missing.length) {
    validation.value = missing;
    return;
  }
  const routeError = routeRows.value.length ? validateRouteRows(routeRows.value) : null;
  if (routeError) {
    validation.value = [routeError];
    return;
  }
  submitting.value = true;
  try {
    const body = {
      ...buildFieldPayload(fields, form.value),
      routes: normalizeRouteRows(routeRows.value),
    };
    if (editingRow.value) {
      await admin.update('/admin/shifts', editingRow.value.id, body);
      message.value = 'Shift diperbarui.';
    } else {
      await admin.create('/admin/shifts', body);
      message.value = 'Shift ditambahkan.';
    }
    cancel();
    await load();
  } catch (cause: any) {
    validation.value = [errorMessage(cause, 'Gagal menyimpan shift. Periksa isian dan izin.')];
  } finally {
    submitting.value = false;
  }
}

async function doDelete() {
  if (!confirmDelete.value) return;
  clearMessages();
  submitting.value = true;
  try {
    await admin.remove('/admin/shifts', confirmDelete.value.id);
    message.value = 'Shift dihapus.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal menghapus shift.');
    messageError.value = true;
  } finally {
    submitting.value = false;
    confirmDelete.value = null;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Shift" subtitle="Jam kerja dan template waktu jaga">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah shift
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>

    <section class="shift-stats" aria-label="Ringkasan shift">
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total shift</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ activeCount }}</span>
        <span class="stat-label">Aktif</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ inactiveCount }}</span>
        <span class="stat-label">Nonaktif</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ midnightCount }}</span>
        <span class="stat-label">Lewat tengah malam</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status shift
        <select v-model="statusFilter" class="status-select" aria-label="Filter status shift">
          <option value="">Semua status ({{ rows.length }})</option>
          <option value="active">Aktif ({{ activeCount }})</option>
          <option value="inactive">Nonaktif ({{ inactiveCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari shift
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Kode atau nama shift…" aria-label="Cari shift" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || statusFilter ? 'Tidak ada shift yang cocok dengan filter ini.' : 'Belum ada shift. Tambahkan shift pertama.'"
    />
    <div v-else class="shift-list card">
      <div v-for="row in filteredRows" :key="row.id" class="triage-item shift-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ important: row.crosses_midnight, urgent: !row.is_active }" />
          <div class="shift-body">
            <span class="mono shift-code">{{ row.code }}</span>
            <strong class="triage-title">{{ row.name }}</strong>
            <span class="meta mono">
              {{ shortTime(row.starts_at) }} s.d. {{ shortTime(row.ends_at) }}
              <span
                v-if="row.crosses_midnight"
                class="status-chip warn shift-midnight"
              >
                Lewat tengah malam
              </span>
            </span>
            <span class="shift-routes">{{ routeSummary(row) }}</span>
          </div>
        </div>
        <div class="shift-side">
          <span class="badge" :class="statusBadgeClass(row.is_active ? 'active' : 'inactive')">
            {{ formatStatusLabel(row.is_active ? 'active' : 'inactive') }}
          </span>
          <div class="row-actions">
            <button type="button" class="secondary" @click="startEdit(row)">Edit</button>
            <button type="button" class="danger" @click="confirmDelete = row">Hapus</button>
          </div>
        </div>
      </div>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="isCreate ? 'Tambah shift' : `Edit shift · ${editingRow?.code ?? ''}`"
      :subtitle="isCreate
        ? 'Atur jam kerja, rute default, dan opsi shift baru.'
        : 'Perbarui jam kerja, rute default, dan opsi shift.'"
      size="lg"
      @update:open="(open: boolean) => { if (!open) cancel(); }"
    >
      <ValidationSummary :errors="validation" />
      <form class="modal-form shift-modal-form" @submit.prevent="save">
        <section class="form-section" aria-labelledby="shift-section-identity">
          <div class="form-section-head">
            <h3 id="shift-section-identity">Kode &amp; nama</h3>
            <p class="form-section-help">Identitas shift yang tampil di jadwal dan penugasan petugas.</p>
          </div>
          <div class="form-grid-2">
            <div class="form-field">
              <label for="shift-code">Kode</label>
              <div class="code-input-row">
                <input
                  id="shift-code"
                  v-model="form.code"
                  type="text"
                  maxlength="30"
                  placeholder="SH-PAGI"
                  @input="codeTouched = true"
                />
                <button
                  type="button"
                  class="secondary code-regen"
                  title="Buat ulang kode"
                  aria-label="Buat ulang kode"
                  @click="regenerateCode"
                >
                  <RefreshCw class="icon-xs" aria-hidden="true" />
                </button>
              </div>
              <span class="field-help">Terisi otomatis dari nama shift; bisa diubah manual</span>
            </div>
            <label class="form-field">
              Nama
              <input v-model="form.name" type="text" required placeholder="Shift Pagi" />
            </label>
          </div>
        </section>
        <section class="form-section" aria-labelledby="shift-section-hours">
          <div class="form-section-head">
            <h3 id="shift-section-hours">Jam kerja</h3>
            <p class="form-section-help">Batas jam masuk dan selesai yang dipakai sebagai acuan jadwal patroli.</p>
          </div>
          <div class="form-grid-2">
            <label class="form-field">
              Jam mulai
              <input v-model="form.starts_at" type="time" required />
            </label>
            <label class="form-field">
              Jam selesai
              <input v-model="form.ends_at" type="time" required />
            </label>
          </div>
        </section>
        <section class="form-section" aria-labelledby="shift-section-routes">
          <div class="section-head">
            <div class="form-section-head">
              <h3 id="shift-section-routes">Rute default &amp; target putaran</h3>
              <p class="form-section-help">Rute dan jumlah putaran awal untuk setiap petugas yang ditugaskan pada shift ini.</p>
            </div>
            <button type="button" class="secondary route-add" @click="addRouteRow">
              <Plus class="icon-xs" aria-hidden="true" /> Tambah rute
            </button>
          </div>
          <div v-if="!routeRows.length" class="form-empty">
            <strong>Belum ada rute default</strong>
            <span class="field-help">Shift boleh tanpa rute default; saat menambah petugas nanti, penugasan wajib memilih minimal satu rute.</span>
          </div>
          <div v-for="(routeRow, index) in routeRows" :key="index" class="route-row">
            <label class="form-field">
              Rute
              <select v-model="routeRow.route_id" required>
                <option value="">Pilih rute</option>
                <option v-for="route in availableRoutes" :key="route.id" :value="route.id">
                  {{ routeOptionLabel(route) }}
                </option>
              </select>
            </label>
            <label class="form-field route-target">
              Target putaran
              <input v-model.number="routeRow.expected_patrol_count" type="number" min="1" max="50" required />
            </label>
            <button type="button" class="danger route-remove" @click="removeRouteRow(index)">Hapus</button>
          </div>
          <p v-if="routeRows.length" class="field-help">
            Target putaran berlaku untuk setiap satpam yang ditugaskan pada shift ini. Nilai ini hanya template awal dan masih bisa diubah per penugasan.
          </p>
        </section>
        <section class="form-section" aria-labelledby="shift-section-options">
          <div class="form-section-head">
            <h3 id="shift-section-options">Opsi shift</h3>
            <p class="form-section-help">Atur perilaku lintas hari dan ketersediaan shift untuk penjadwalan baru.</p>
          </div>
          <div class="choice-grid">
            <label class="choice-card" :class="{ checked: form.crosses_midnight }">
              <input v-model="form.crosses_midnight" type="checkbox" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Melewati tengah malam</span>
                <span class="choice-card-help">Aktifkan bila jam selesai shift jatuh pada hari berikutnya</span>
              </span>
            </label>
            <label class="choice-card" :class="{ checked: form.is_active }">
              <input v-model="form.is_active" type="checkbox" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Shift aktif</span>
                <span class="choice-card-help">Jika nonaktif, shift tetap tersimpan tetapi tidak bisa dipilih untuk jadwal baru</span>
              </span>
            </label>
          </div>
        </section>
        <div class="actions">
          <button type="button" class="secondary" @click="cancel">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">
            {{ submitting ? 'Menyimpan...' : 'Simpan' }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <ConfirmDialog
      :open="!!confirmDelete"
      title="Hapus shift"
      :message="`Shift ${confirmDelete?.code ?? ''} (${confirmDelete?.name ?? ''}) akan dihapus permanen. Tindakan ini tercatat di audit log.`"
      danger
      confirm-label="Hapus permanen"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => { if (!open) confirmDelete = null; }"
      @confirm="doDelete"
    />
  </main>
</template>

<style scoped>
.shift-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.shift-list {
  padding: 4px 0;
}
.shift-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.shift-code {
  font-size: 11px;
  font-weight: 500;
  letter-spacing: 0;
  color: var(--text-muted);
}
.shift-midnight {
  margin-left: 8px;
}
.shift-routes {
  font-size: 12px;
  color: var(--text-secondary);
  line-height: 1.4;
}
.shift-side {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 12px;
  flex-shrink: 0;
  flex-wrap: wrap;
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
.route-add,
.route-remove {
  font-size: 12px;
  padding: 5px 10px;
}
.shift-modal-form {
  grid-template-columns: 1fr;
  gap: 16px;
}
.shift-modal-form input:not([type='checkbox']):not([type='radio']),
.shift-modal-form select,
.shift-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
@media (max-width: 760px) {
  .shift-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .section-head > button {
    width: 100%;
    justify-content: center;
  }
}
@media (max-width: 640px) {
  .shift-item {
    flex-wrap: wrap;
  }
  .shift-side {
    width: 100%;
    justify-content: flex-start;
  }
}
</style>
