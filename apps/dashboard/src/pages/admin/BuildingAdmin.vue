<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import { Building2, Plus, RefreshCw, Search } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import {
  buildFieldPayload,
  createFormDefaults,
  editFormValues,
  validateRequiredFields,
} from '../../lib/admin-crud';
import { buildingCode } from '../../lib/codegen';
import { watchErrorsToast, watchMessageToast } from '../../composables/useToast';
import type { AdminField } from '../../types/admin';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import ValidationSummary from '../../components/state/ValidationSummary.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

const fields: AdminField[] = [
  { key: 'code', label: 'Kode', required: true, placeholder: 'BLD-UTAMA' },
  { key: 'name', label: 'Nama', required: true, placeholder: 'Gedung Utama' },
  { key: 'description', label: 'Deskripsi', type: 'textarea' },
  { key: 'is_active', label: 'Aktif', type: 'checkbox', defaultValue: true },
];

type BuildingRow = {
  id: string;
  code: string;
  name: string;
  description?: string | null;
  is_active: boolean;
  zones_count?: number;
};

const rows = ref<BuildingRow[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
const editor = ref<false | 'create' | BuildingRow>(false);
const form = ref<Record<string, any>>({});
const confirmDelete = ref<BuildingRow | null>(null);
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
const totalZones = computed(() =>
  rows.value.reduce((sum, r) => sum + (r.zones_count ?? 0), 0),
);

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter((r) => {
    if (statusFilter.value === 'active' && !r.is_active) return false;
    if (statusFilter.value === 'inactive' && r.is_active) return false;
    if (!q) return true;
    return r.code.toLowerCase().includes(q) || r.name.toLowerCase().includes(q);
  });
});

function clearFilters() {
  statusFilter.value = '';
  query.value = '';
}

async function load() {
  loading.value = true;
  error.value = null;
  try {
    rows.value = await admin.list('/admin/buildings');
  } catch {
    error.value = 'Tidak bisa memuat gedung.';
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
  return name ? buildingCode(name, existingCodes.value, 30) : '';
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
  validation.value = [];
  clearMessages();
}

function startEdit(row: BuildingRow) {
  editor.value = row;
  codeTouched.value = true;
  form.value = editFormValues(fields, row);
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
  const missing = validateRequiredFields(fields, form.value);
  if (missing.length) {
    validation.value = missing;
    return;
  }
  submitting.value = true;
  try {
    const body = buildFieldPayload(fields, form.value);
    if (editingRow.value) {
      await admin.update('/admin/buildings', editingRow.value.id, body);
      message.value = 'Gedung diperbarui.';
    } else {
      await admin.create('/admin/buildings', body);
      message.value = 'Gedung ditambahkan.';
    }
    cancel();
    await load();
  } catch (cause: any) {
    validation.value = [errorMessage(cause, 'Gagal menyimpan gedung. Periksa isian dan izin.')];
  } finally {
    submitting.value = false;
  }
}

async function doDelete() {
  if (!confirmDelete.value) return;
  clearMessages();
  submitting.value = true;
  try {
    await admin.remove('/admin/buildings', confirmDelete.value.id);
    message.value = 'Gedung dihapus.';
    await load();
  } catch (cause: any) {
    message.value = errorMessage(cause, 'Gagal menghapus gedung.');
    messageError.value = true;
  } finally {
    submitting.value = false;
    confirmDelete.value = null;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Gedung" subtitle="Master data gedung dan jumlah zona">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah gedung
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>

    <section class="building-stats" aria-label="Ringkasan gedung">
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total gedung</span>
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
        <span class="stat-value">{{ totalZones }}</span>
        <span class="stat-label">Total zona</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status gedung
        <select v-model="statusFilter" class="status-select" aria-label="Filter status gedung">
          <option value="">Semua status ({{ rows.length }})</option>
          <option value="active">Aktif ({{ activeCount }})</option>
          <option value="inactive">Nonaktif ({{ inactiveCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari gedung
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Kode atau nama gedung…" aria-label="Cari gedung" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || statusFilter ? 'Tidak ada gedung yang cocok dengan filter ini.' : 'Belum ada gedung.'"
    />
    <div v-else class="building-list card">
      <div v-for="row in filteredRows" :key="row.id" class="triage-item building-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ urgent: !row.is_active }" />
          <span class="building-icon" aria-hidden="true"><Building2 class="icon-sm" /></span>
          <div class="building-body">
            <span class="mono building-code">{{ row.code }}</span>
            <strong class="triage-title">{{ row.name }}</strong>
            <span class="meta">
              {{ row.zones_count ?? 0 }} zona
              <template v-if="row.description"> · {{ row.description }}</template>
            </span>
          </div>
        </div>
        <div class="building-side">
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
      :title="isCreate ? 'Tambah gedung' : `Edit gedung · ${editingRow?.code ?? ''}`"
      :subtitle="isCreate
        ? 'Lengkapi identitas gedung dan status ketersediaannya.'
        : 'Perbarui identitas dan status ketersediaan gedung.'"
      size="lg"
      @update:open="(open: boolean) => { if (!open) cancel(); }"
    >
      <ValidationSummary :errors="validation" />
      <form class="modal-form building-modal-form" @submit.prevent="save">
        <section class="form-section" aria-labelledby="building-section-identity">
          <div class="form-section-head">
            <h3 id="building-section-identity">Kode &amp; nama</h3>
            <p class="form-section-help">Identitas gedung yang tampil di direktori, zona, dan laporan patroli.</p>
          </div>
          <div class="form-grid-2">
            <div class="form-field">
              <label for="building-code">Kode</label>
              <div class="code-input-row">
                <input
                  id="building-code"
                  v-model="form.code"
                  type="text"
                  maxlength="30"
                  placeholder="BLD-UTAMA"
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
              <span class="field-help">Terisi otomatis dari nama dan bisa diubah manual</span>
            </div>
            <label class="form-field">
              Nama
              <input v-model="form.name" type="text" required maxlength="150" placeholder="Gedung Utama" />
            </label>
          </div>
          <label class="form-field">
            Deskripsi
            <textarea
              v-model="form.description"
              rows="3"
              placeholder="Catatan singkat fungsi atau lokasi gedung (opsional)"
            />
            <span class="field-help">Tampil sebagai keterangan tambahan pada daftar gedung</span>
          </label>
        </section>
        <section class="form-section" aria-labelledby="building-section-status">
          <div class="form-section-head">
            <h3 id="building-section-status">Status</h3>
            <p class="form-section-help">Ketersediaan gedung saat membuat data zona atau lantai baru.</p>
          </div>
          <label class="choice-card" :class="{ checked: form.is_active }">
            <input v-model="form.is_active" type="checkbox" />
            <span class="choice-card-copy">
              <span class="choice-card-title">Gedung aktif</span>
              <span class="choice-card-help">Jika nonaktif, gedung tetap tersimpan tetapi tidak bisa dipilih saat membuat zona baru</span>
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
      title="Hapus gedung"
      :message="`Gedung ${confirmDelete?.code ?? ''} (${confirmDelete?.name ?? ''}) akan dihapus permanen. Tindakan ini tercatat di audit log.`"
      danger
      confirm-label="Hapus permanen"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => { if (!open) confirmDelete = null; }"
      @confirm="doDelete"
    />
  </main>
</template>

<style scoped>
.building-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.building-list {
  padding: 4px 0;
}
.building-icon {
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
.building-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.building-code {
  font-size: 11px;
  font-weight: 500;
  letter-spacing: 0;
  color: var(--text-muted);
}
.building-side {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 12px;
  flex-shrink: 0;
  flex-wrap: wrap;
}
.building-modal-form {
  grid-template-columns: 1fr;
  gap: 16px;
}
.building-modal-form input:not([type='checkbox']):not([type='radio']),
.building-modal-form select,
.building-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
@media (max-width: 760px) {
  .building-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
@media (max-width: 640px) {
  .building-item {
    flex-wrap: wrap;
  }
  .building-side {
    width: 100%;
    justify-content: flex-start;
  }
}
</style>
