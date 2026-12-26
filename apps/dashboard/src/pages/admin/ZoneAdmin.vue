<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import { Layers, Plus, RefreshCw, Search } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import {
  buildFieldPayload,
  createFormDefaults,
  editFormValues,
  validateRequiredFields,
} from '../../lib/admin-crud';
import { zoneCode } from '../../lib/codegen';
import { watchErrorsToast, watchMessageToast } from '../../composables/useToast';
import type { AdminField } from '../../types/admin';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import ValidationSummary from '../../components/state/ValidationSummary.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type Building = { id: string; code: string; name: string; is_active: boolean };
type ZoneRow = {
  id: string;
  building_id: string;
  code: string;
  name: string;
  floor_label?: string | null;
  description?: string | null;
  is_active: boolean;
  building?: { id: string; name: string } | null;
};

const buildings = ref<Building[]>([]);
const rows = ref<ZoneRow[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);
const editor = ref<false | 'create' | ZoneRow>(false);
const form = ref<Record<string, any>>({});
const confirmDelete = ref<ZoneRow | null>(null);
const submitting = ref(false);
const validation = ref<string[]>([]);
watchMessageToast(message, messageError);
watchErrorsToast(validation);
const query = ref('');
const statusFilter = ref('');
const buildingFilter = ref('');
const codeTouched = ref(false);

const fields = computed<AdminField[]>(() => [
  {
    key: 'building_id',
    label: 'Gedung',
    type: 'select',
    required: true,
    options: buildings.value.map(building => ({
      value: building.id,
      label: `${building.code} · ${building.name}${building.is_active ? '' : ' (nonaktif)'}`,
      disabled: !building.is_active,
    })),
  },
  { key: 'code', label: 'Kode', required: true, placeholder: 'UTAMA-L1' },
  { key: 'name', label: 'Nama', required: true, placeholder: 'Lantai 1' },
  { key: 'floor_label', label: 'Lantai', placeholder: 'Contoh: Lantai 2 / Basement' },
  { key: 'description', label: 'Deskripsi', type: 'textarea' },
  { key: 'is_active', label: 'Aktif', type: 'checkbox', defaultValue: true },
]);

const isCreate = computed(() => editor.value === 'create');
const editingRow = computed(() =>
  editor.value !== false && editor.value !== 'create' ? editor.value : null,
);
const existingCodes = computed(() =>
  rows.value
    .filter((row) => row.building_id === form.value.building_id && row.id !== editingRow.value?.id)
    .map((row) => row.code),
);

const activeCount = computed(() => rows.value.filter((r) => r.is_active).length);
const inactiveCount = computed(() => rows.value.filter((r) => !r.is_active).length);
const referencedBuildings = computed(() => new Set(rows.value.map((r) => r.building_id)).size);

function buildingName(row: ZoneRow): string {
  return row.building?.name ?? buildings.value.find((b) => b.id === row.building_id)?.name ?? '-';
}

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter((r) => {
    if (statusFilter.value === 'active' && !r.is_active) return false;
    if (statusFilter.value === 'inactive' && r.is_active) return false;
    if (buildingFilter.value && r.building_id !== buildingFilter.value) return false;
    if (!q) return true;
    return (
      r.code.toLowerCase().includes(q) ||
      r.name.toLowerCase().includes(q) ||
      buildingName(r).toLowerCase().includes(q) ||
      (r.floor_label ?? '').toLowerCase().includes(q)
    );
  });
});

function clearFilters() {
  statusFilter.value = '';
  buildingFilter.value = '';
  query.value = '';
}

async function load() {
  loading.value = true;
  error.value = null;
  try {
    [rows.value, buildings.value] = await Promise.all([
      admin.list('/admin/zones') as Promise<ZoneRow[]>,
      admin.list('/admin/buildings', { per_page: 200 }).catch(() => []) as Promise<Building[]>,
    ]);
  } catch {
    error.value = 'Tidak bisa memuat zona.';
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
  const building = buildings.value.find((item) => item.id === form.value.building_id);
  if (!building?.code) return '';
  const floor = String(form.value.floor_label ?? '').trim() || String(form.value.name ?? '').trim();
  if (!floor) return '';
  return zoneCode(building.code, floor, existingCodes.value, 30);
}

function regenerateCode() {
  codeTouched.value = false;
  form.value.code = generatedCode();
}

function ensureCode() {
  if (!String(form.value.code ?? '').trim()) form.value.code = generatedCode();
}

watch(
  [() => form.value.building_id, () => form.value.floor_label, () => form.value.name],
  () => {
    if (!isCreate.value || codeTouched.value) return;
    form.value.code = generatedCode();
  },
);

function startCreate() {
  editor.value = 'create';
  codeTouched.value = false;
  form.value = createFormDefaults(fields.value);
  if (buildingFilter.value) form.value.building_id = buildingFilter.value;
  validation.value = [];
  clearMessages();
}

function startEdit(row: ZoneRow) {
  editor.value = row;
  codeTouched.value = true;
  form.value = editFormValues(fields.value, row);
  validation.value = [];
  clearMessages();
}

function cancel() {
  editor.value = false;
  form.value = {};
  validation.value = [];
}

async function save() {
  validation.value = [];
  clearMessages();
  ensureCode();
  const missing = validateRequiredFields(fields.value, form.value);
  if (missing.length) {
    validation.value = missing;
    return;
  }
  submitting.value = true;
  try {
    const body = buildFieldPayload(fields.value, form.value);
    if (editingRow.value) {
      await admin.update('/admin/zones', editingRow.value.id, body);
      message.value = 'Zona diperbarui.';
    } else {
      await admin.create('/admin/zones', body);
      message.value = 'Zona ditambahkan.';
    }
    cancel();
    await load();
  } catch (cause: any) {
    validation.value = [errorMessage(cause, 'Gagal menyimpan zona. Periksa isian dan izin.')];
  } finally {
    submitting.value = false;
  }
}

async function doDelete() {
  if (!confirmDelete.value) return;
  clearMessages();
  submitting.value = true;
  try {
    await admin.remove('/admin/zones', confirmDelete.value.id);
    message.value = 'Zona dihapus.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal menghapus zona.');
    messageError.value = true;
  } finally {
    submitting.value = false;
    confirmDelete.value = null;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Zona" subtitle="Pembagian lantai atau area di dalam gedung">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah zona
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>

    <section class="zone-stats" aria-label="Ringkasan zona">
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total zona</span>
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
        <span class="stat-value">{{ referencedBuildings }}</span>
        <span class="stat-label">Gedung terhubung</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Gedung
        <select v-model="buildingFilter" class="status-select" aria-label="Filter gedung">
          <option value="">Semua gedung</option>
          <option v-for="b in buildings" :key="b.id" :value="b.id">
            {{ b.code }} · {{ b.name }}
          </option>
        </select>
      </label>
      <label class="filter-field">
        Status zona
        <select v-model="statusFilter" class="status-select" aria-label="Filter status zona">
          <option value="">Semua status ({{ rows.length }})</option>
          <option value="active">Aktif ({{ activeCount }})</option>
          <option value="inactive">Nonaktif ({{ inactiveCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari zona
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Kode, nama, gedung, lantai…" aria-label="Cari zona" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || statusFilter || buildingFilter ? 'Tidak ada zona yang cocok dengan filter ini.' : 'Belum ada zona.'"
    />
    <div v-else class="zone-list card">
      <div v-for="row in filteredRows" :key="row.id" class="triage-item zone-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ urgent: !row.is_active }" />
          <span class="zone-icon" aria-hidden="true"><Layers class="icon-sm" /></span>
          <div class="zone-body">
            <span class="mono zone-code">{{ row.code }}</span>
            <strong class="triage-title">{{ row.name }}</strong>
            <span class="triage-guard">
              {{ buildingName(row) }}
              <template v-if="row.floor_label"> · {{ row.floor_label }}</template>
            </span>
            <span v-if="row.description" class="meta zone-desc">{{ row.description }}</span>
          </div>
        </div>
        <div class="zone-side">
          <span class="badge" :class="row.is_active ? 'badge-green' : 'badge-neutral'">
            {{ row.is_active ? 'Aktif' : 'Nonaktif' }}
          </span>
          <div class="row-actions">
            <button type="button" class="secondary" @click="startEdit(row)">Edit</button>
            <button type="button" class="danger" :disabled="submitting" @click="confirmDelete = row">Hapus</button>
          </div>
        </div>
      </div>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="isCreate ? 'Tambah zona' : `Edit zona · ${editingRow?.code ?? ''}`"
      :subtitle="isCreate
        ? 'Tentukan gedung induk dan identitas zona.'
        : 'Perbarui identitas dan status ketersediaan zona.'"
      size="lg"
      @update:open="(open: boolean) => { if (!open) cancel(); }"
    >
      <ValidationSummary :errors="validation" />
      <form class="modal-form zone-modal-form" @submit.prevent="save">
        <section class="form-section" aria-labelledby="zone-section-identity">
          <div class="form-section-head">
            <h3 id="zone-section-identity">Gedung &amp; identitas</h3>
            <p class="form-section-help">Gedung induk serta identitas zona yang tampil di checkpoint dan direktori.</p>
          </div>
          <label class="form-field">
            Gedung
            <select v-model="form.building_id" required>
              <option value="">Pilih gedung</option>
              <option
                v-for="opt in fields.find((f) => f.key === 'building_id')?.options ?? []"
                :key="String(opt.value)"
                :value="opt.value"
                :disabled="opt.disabled"
              >
                {{ opt.label }}
              </option>
            </select>
            <span class="field-help">Gedung nonaktif ditandai dan tidak bisa dipilih untuk zona baru</span>
          </label>
          <div class="form-grid-2">
            <div class="form-field">
              <label for="zone-code">Kode</label>
              <div class="code-input-row">
                <input
                  id="zone-code"
                  v-model="form.code"
                  type="text"
                  maxlength="30"
                  placeholder="UTAMA-L1"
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
              <span class="field-help">Terisi otomatis dari gedung dan nama lantai; bisa diubah manual</span>
            </div>
            <label class="form-field">
              Nama
              <input v-model="form.name" type="text" required maxlength="150" placeholder="Lantai 1" />
            </label>
          </div>
          <label class="form-field">
            Lantai
            <input v-model="form.floor_label" type="text" placeholder="Contoh: Lantai 2 / Basement" />
            <span class="field-help">Label lantai atau area yang tampil di daftar zona dan checkpoint</span>
          </label>
          <label class="form-field">
            Deskripsi
            <textarea v-model="form.description" rows="3" placeholder="Catatan area atau batas zona (opsional)" />
          </label>
        </section>
        <section class="form-section" aria-labelledby="zone-section-status">
          <div class="form-section-head">
            <h3 id="zone-section-status">Status</h3>
            <p class="form-section-help">Ketersediaan zona untuk checkpoint dan patroli.</p>
          </div>
          <label class="choice-card" :class="{ checked: form.is_active }">
            <input v-model="form.is_active" type="checkbox" />
            <span class="choice-card-copy">
              <span class="choice-card-title">Zona aktif</span>
              <span class="choice-card-help">Nonaktifkan bila zona tidak lagi digunakan; data dan riwayat tetap tersimpan</span>
            </span>
          </label>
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
      title="Hapus zona"
      :message="`Zona ${confirmDelete?.code ?? ''} (${confirmDelete?.name ?? ''}) akan dihapus permanen. Tindakan ini tercatat di audit log.`"
      danger
      confirm-label="Hapus permanen"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => { if (!open) confirmDelete = null; }"
      @confirm="doDelete"
    />
  </main>
</template>

<style scoped>
.zone-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.zone-list {
  padding: 4px 0;
}
.zone-icon {
  flex: 0 0 auto;
  width: 36px;
  height: 36px;
  border-radius: var(--radius-sm);
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  color: var(--text-secondary);
}
.zone-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.zone-code {
  font-size: 11px;
  font-weight: 500;
  letter-spacing: 0;
  color: var(--text-muted);
}
.zone-desc {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.zone-side {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 12px;
  flex-shrink: 0;
  flex-wrap: wrap;
}
.zone-modal-form {
  grid-template-columns: 1fr;
  gap: 16px;
}
.zone-modal-form input:not([type='checkbox']):not([type='radio']),
.zone-modal-form select,
.zone-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
@media (max-width: 760px) {
  .zone-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
@media (max-width: 640px) {
  .zone-item {
    flex-wrap: wrap;
  }
  .zone-side {
    width: 100%;
    justify-content: flex-start;
  }
}
</style>
