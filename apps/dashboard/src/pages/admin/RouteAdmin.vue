<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import { ArrowDown, ArrowUp, Plus, RefreshCw, Search, Trash2 } from '@lucide/vue';
import * as admin from '../../api/admin';
import { routeCode } from '../../lib/codegen';
import { watchMessageToast } from '../../composables/useToast';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type RouteCheckpoint = {
  checkpoint_id: string;
  sequence_order: number;
  is_required: boolean;
  photo_required: boolean | null;
  minimum_dwell_seconds: number;
  notes: string | null;
  checkpoint?: any;
};
type PatrolRoute = {
  id: string;
  code: string;
  name: string;
  sequence_mode: 'fixed' | 'flexible';
  version: number;
  is_active?: boolean;
  checkpoints_count?: number;
  checkpoints?: RouteCheckpoint[];
};
type RouteForm = {
  code: string;
  name: string;
  description: string;
  sequence_mode: 'fixed' | 'flexible';
  estimated_duration_minutes: number | null;
  selfie_min: number;
  selfie_max: number;
  is_active: boolean;
  checkpoints: RouteCheckpoint[];
};

const emptyForm = (): RouteForm => ({
  code: '',
  name: '',
  description: '',
  sequence_mode: 'fixed',
  estimated_duration_minutes: 30,
  selfie_min: 0,
  selfie_max: 0,
  is_active: true,
  checkpoints: [],
});

const rows = ref<PatrolRoute[]>([]);
const checkpoints = ref<any[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);
const editor = ref<PatrolRoute | null | false>(false);
const form = ref<RouteForm>(emptyForm());
const submitting = ref(false);
const deletingId = ref<string | null>(null);
const query = ref('');
const statusFilter = ref('');
const modeFilter = ref('');
const codeTouched = ref(false);

const isCreate = computed(() => editor.value === null);
const editingId = computed(() =>
  editor.value && typeof editor.value === 'object' ? editor.value.id : null,
);
const existingCodes = computed(() =>
  rows.value.filter((route) => route.id !== editingId.value).map((route) => route.code),
);

const activeCount = computed(() => rows.value.filter(r => r.is_active).length);
const fixedCount = computed(() => rows.value.filter(r => r.sequence_mode === 'fixed').length);
const flexibleCount = computed(() => rows.value.filter(r => r.sequence_mode === 'flexible').length);

const filteredRows = computed(() =>
  rows.value.filter(r => {
    if (statusFilter.value === 'active' && !r.is_active) return false;
    if (statusFilter.value === 'inactive' && r.is_active) return false;
    if (modeFilter.value && r.sequence_mode !== modeFilter.value) return false;
    const q = query.value.trim().toLowerCase();
    if (!q) return true;
    return r.code.toLowerCase().includes(q) || r.name.toLowerCase().includes(q);
  }),
);

function clearFilters() {
  statusFilter.value = '';
  modeFilter.value = '';
  query.value = '';
}

function modeLabel(mode: string): string {
  if (mode === 'fixed') return 'Berurutan';
  if (mode === 'flexible') return 'Fleksibel';
  return mode;
}

function checkpointLocation(item: RouteCheckpoint): string {
  const checkpoint = item.checkpoint;
  const building = checkpoint?.building_name ?? checkpoint?.zone?.building?.name;
  const zone = checkpoint?.zone_name ?? checkpoint?.zone?.name;
  return [building, zone].filter(Boolean).join(' · ');
}

async function load() {
  loading.value = true;
  error.value = null;
  try {
    [rows.value, checkpoints.value] = await Promise.all([
      admin.list('/admin/routes', { per_page: 200 }),
      admin.list('/admin/checkpoints', { per_page: 200 }),
    ]);
  } catch {
    error.value = 'Tidak bisa memuat rute atau checkpoint.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function generatedCode(): string {
  const name = form.value.name.trim();
  return name ? routeCode(name, existingCodes.value, 40) : '';
}

function regenerateCode() {
  codeTouched.value = false;
  form.value.code = generatedCode();
}

function ensureCode() {
  if (!form.value.code.trim()) form.value.code = generatedCode();
}

watch(
  () => form.value.name,
  () => {
    if (!isCreate.value || codeTouched.value) return;
    form.value.code = generatedCode();
  },
);

function startCreate() {
  editor.value = null;
  codeTouched.value = false;
  form.value = emptyForm();
  message.value = null;
  messageError.value = false;
}

function resequence() {
  form.value.checkpoints.forEach((item, index) => {
    item.sequence_order = index + 1;
  });
}

async function startEdit(route: PatrolRoute) {
  message.value = null;
  messageError.value = false;
  codeTouched.value = true;
  submitting.value = true;
  try {
    const detail = (await admin.get('/admin/routes', route.id)) as PatrolRoute;
    editor.value = detail;
    form.value = {
      code: detail.code,
      name: detail.name,
      description: (detail as any).description ?? '',
      sequence_mode: detail.sequence_mode,
      estimated_duration_minutes: (detail as any).estimated_duration_minutes ?? 30,
      selfie_min: (detail as any).selfie_min ?? 0,
      selfie_max: (detail as any).selfie_max ?? 0,
      is_active: (detail as any).is_active ?? true,
      checkpoints: (detail.checkpoints ?? []).map(item => ({
        checkpoint_id: item.checkpoint_id,
        sequence_order: item.sequence_order,
        is_required: item.is_required,
        photo_required: item.photo_required,
        minimum_dwell_seconds: item.minimum_dwell_seconds ?? 0,
        notes: item.notes ?? '',
        checkpoint: item.checkpoint,
      })),
    };
    resequence();
  } catch (cause: any) {
    message.value = cause?.response?.data?.message ?? 'Tidak bisa memuat detail rute.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

function addCheckpoint(id: string) {
  if (!id || form.value.checkpoints.some(item => item.checkpoint_id === id)) return;
  const checkpoint = checkpoints.value.find(item => item.id === id);
  form.value.checkpoints.push({
    checkpoint_id: id,
    sequence_order: form.value.checkpoints.length + 1,
    is_required: true,
    photo_required: null,
    minimum_dwell_seconds: 0,
    notes: '',
    checkpoint,
  });
}

function move(index: number, direction: -1 | 1) {
  const next = index + direction;
  if (next < 0 || next >= form.value.checkpoints.length) return;
  [form.value.checkpoints[index], form.value.checkpoints[next]] = [
    form.value.checkpoints[next],
    form.value.checkpoints[index],
  ];
  resequence();
}

function remove(index: number) {
  form.value.checkpoints.splice(index, 1);
  resequence();
}

function closeEditor() {
  editor.value = false;
  form.value = emptyForm();
}

async function save() {
  message.value = null;
  messageError.value = false;
  ensureCode();
  if (!form.value.code.trim() || !form.value.name.trim()) {
    message.value = 'Kode dan nama rute wajib diisi.';
    messageError.value = true;
    return;
  }
  if (form.value.selfie_max < form.value.selfie_min) {
    message.value = 'Selfie maksimum harus sama atau lebih besar dari minimum.';
    messageError.value = true;
    return;
  }
  resequence();
  const payload = {
    ...form.value,
    code: form.value.code.trim(),
    name: form.value.name.trim(),
    checkpoints: form.value.checkpoints.map((item, index) => ({
      checkpoint_id: item.checkpoint_id,
      sequence_order: index + 1,
      is_required: item.is_required,
      photo_required: item.photo_required,
      minimum_dwell_seconds: item.minimum_dwell_seconds,
      notes: item.notes || null,
    })),
  };
  submitting.value = true;
  try {
    if (editor.value) await admin.update('/admin/routes', editor.value.id, payload);
    else await admin.create('/admin/routes', payload);
    message.value = editor.value
      ? 'Rute diperbarui. Versi baru berlaku untuk sesi patroli baru.'
      : 'Rute dibuat.';
    closeEditor();
    await load();
  } catch (cause: any) {
    message.value =
      Object.values(cause?.response?.data?.errors ?? {}).flat().join(' ') ||
      cause?.response?.data?.message ||
      'Gagal menyimpan rute.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

async function removeRoute(route: PatrolRoute) {
  if (deletingId.value) return;
  const confirmed = window.confirm(
    `Hapus rute ${route.code} · ${route.name}? Tindakan ini tidak bisa dibatalkan.`,
  );
  if (!confirmed) return;
  deletingId.value = route.id;
  message.value = null;
  messageError.value = false;
  try {
    await admin.remove('/admin/routes', route.id);
    if (editingId.value === route.id) closeEditor();
    message.value = 'Rute dihapus.';
    await load();
  } catch (cause: any) {
    const data = cause?.response?.data;
    message.value =
      data?.code === 'RESOURCE_IN_USE'
        ? 'Rute masih dipakai jadwal atau riwayat patroli. Nonaktifkan saja.'
        : data?.message ?? 'Gagal menghapus rute.';
    messageError.value = true;
  } finally {
    deletingId.value = null;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Rute" subtitle="Susunan urutan checkpoint dan mode patroli (berurutan / fleksibel)">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah rute
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>
    <section class="route-stats" aria-label="Ringkasan rute">
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total rute</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ activeCount }}</span>
        <span class="stat-label">Aktif</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ fixedCount }}</span>
        <span class="stat-label">Mode berurutan</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ flexibleCount }}</span>
        <span class="stat-label">Mode fleksibel</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status rute
        <select v-model="statusFilter" class="status-select" aria-label="Filter status rute">
          <option value="">Semua status ({{ rows.length }})</option>
          <option value="active">Aktif ({{ activeCount }})</option>
          <option value="inactive">Nonaktif ({{ rows.length - activeCount }})</option>
        </select>
      </label>
      <label class="filter-field">
        Mode urutan
        <select v-model="modeFilter" class="status-select" aria-label="Filter mode urutan">
          <option value="">Semua mode ({{ rows.length }})</option>
          <option value="fixed">Berurutan ({{ fixedCount }})</option>
          <option value="flexible">Fleksibel ({{ flexibleCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari rute
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Kode atau nama rute…" aria-label="Cari rute" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || statusFilter || modeFilter ? 'Tidak ada rute yang cocok dengan filter ini.' : 'Belum ada rute.'"
    />
    <div v-else class="route-list card">
      <div v-for="route in filteredRows" :key="route.id" class="triage-item route-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ important: route.sequence_mode === 'fixed', urgent: !route.is_active }" />
          <div class="route-body">
            <span class="mono route-code">{{ route.code }}</span>
            <strong class="triage-title">{{ route.name }}</strong>
            <span class="meta mono">
              Versi {{ route.version }} · {{ route.checkpoints_count ?? route.checkpoints?.length ?? 0 }} checkpoint
            </span>
          </div>
        </div>
        <div class="route-side">
          <span class="badge" :class="route.sequence_mode === 'fixed' ? 'badge-blue' : 'badge-neutral'">
            {{ modeLabel(route.sequence_mode) }}
          </span>
          <span class="badge" :class="route.is_active ? 'badge-green' : 'badge-neutral'">
            {{ route.is_active ? 'Aktif' : 'Nonaktif' }}
          </span>
          <button type="button" class="secondary" :disabled="submitting" @click="startEdit(route)">Edit</button>
          <button
            type="button"
            class="danger"
            :disabled="deletingId === route.id || submitting"
            @click="removeRoute(route)"
          >
            <Trash2 class="icon-xs" aria-hidden="true" />
            {{ deletingId === route.id ? 'Menghapus…' : 'Hapus rute' }}
          </button>
        </div>
      </div>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="editor ? 'Edit rute' : 'Tambah rute'"
      :subtitle="editor
        ? 'Perubahan menaikkan versi. Rute versi baru berlaku untuk sesi patroli baru.'
        : 'Atur identitas, mode patroli, dan urutan checkpoint.'"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form route-modal-form" @submit.prevent="save">
        <section class="form-section" aria-labelledby="route-section-identity">
          <div class="form-section-head">
            <h3 id="route-section-identity">Kode &amp; nama</h3>
            <p class="form-section-help">Identitas rute yang tampil di monitor patroli dan jadwal</p>
          </div>
          <div class="form-grid-2">
            <div class="form-field">
              <label for="route-code">Kode</label>
              <div class="code-input-row">
                <input
                  id="route-code"
                  v-model="form.code"
                  maxlength="40"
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
              <input v-model="form.name" required maxlength="150" placeholder="Contoh: Patroli Gedung A" />
            </label>
          </div>
          <label class="form-field">
            Deskripsi
            <textarea
              v-model="form.description"
              rows="2"
              placeholder="Tujuan atau catatan singkat rute (opsional)"
            />
          </label>
        </section>

        <section class="form-section" aria-labelledby="route-section-mode">
          <div class="form-section-head">
            <h3 id="route-section-mode">Mode &amp; durasi</h3>
            <p class="form-section-help">Cara checkpoint dikunjungi, perkiraan waktu, dan selfie acak</p>
          </div>
          <div class="form-grid-2">
            <label class="form-field">
              Mode urutan
              <select v-model="form.sequence_mode">
                <option value="fixed">Berurutan</option>
                <option value="flexible">Fleksibel</option>
              </select>
              <span class="field-help">Berurutan: checkpoint dikunjungi sesuai urutan; fleksibel: urutan bebas</span>
            </label>
            <label class="form-field">
              Estimasi durasi (menit)
              <input v-model.number="form.estimated_duration_minutes" type="number" min="1" max="1440" />
              <span class="field-help">Perkiraan waktu untuk satu putaran patroli</span>
            </label>
          </div>
          <div class="form-subgroup">
            <div class="form-subgroup-head">
              <span class="form-subgroup-title">Selfie acak per patroli</span>
              <span class="field-help">Hanya untuk checkpoint yang mengizinkan selfie; nilai maksimum 0 menonaktifkan</span>
            </div>
            <div class="form-grid-2">
              <label class="form-field">
                Jumlah minimum
                <input v-model.number="form.selfie_min" type="number" min="0" max="50" />
              </label>
              <label class="form-field">
                Jumlah maksimum
                <input v-model.number="form.selfie_max" type="number" min="0" max="50" />
              </label>
            </div>
          </div>
          <label class="choice-card" :class="{ checked: form.is_active }">
            <input v-model="form.is_active" type="checkbox" />
            <span class="choice-card-copy">
              <span class="choice-card-title">Rute aktif</span>
              <span class="choice-card-help">Jika nonaktif, rute tetap tersimpan tetapi tidak bisa dipilih saat menyusun jadwal atau memulai patroli baru</span>
            </span>
          </label>
        </section>

        <section class="form-section" aria-labelledby="route-section-checkpoints">
          <div class="form-section-head">
            <h3 id="route-section-checkpoints">Urutan checkpoint</h3>
            <p class="form-section-help">Susun urutan kunjungan dan aturan tiap checkpoint</p>
          </div>
          <label class="form-field">
            Tambah checkpoint
            <select
              :value="''"
              @change="addCheckpoint(($event.target as HTMLSelectElement).value); ($event.target as HTMLSelectElement).value = ''"
            >
              <option value="">Pilih checkpoint untuk ditambahkan</option>
              <option
                v-for="cp in checkpoints.filter(item => !form.checkpoints.some(selected => selected.checkpoint_id === item.id))"
                :key="cp.id"
                :value="cp.id"
              >
                {{ cp.code }} · {{ cp.name }}
              </option>
            </select>
          </label>
          <div v-if="!form.checkpoints.length" class="checkpoint-empty">
            <strong>Belum ada checkpoint</strong>
            <span class="field-help">Rute kosong tetap bisa disimpan, tetapi patroli baru membutuhkan minimal satu checkpoint</span>
          </div>
          <div v-else class="checkpoint-editor-list">
            <article
              v-for="(item, index) in form.checkpoints"
              :key="item.checkpoint_id"
              class="checkpoint-editor-item"
            >
              <div class="checkpoint-editor-head">
                <span class="checkpoint-order mono" aria-hidden="true">{{ index + 1 }}</span>
                <div class="checkpoint-editor-title">
                  <strong><span class="mono">{{ item.checkpoint?.code }}</span> · {{ item.checkpoint?.name }}</strong>
                  <span v-if="checkpointLocation(item)" class="checkpoint-editor-meta">
                    {{ checkpointLocation(item) }}
                  </span>
                </div>
                <div class="checkpoint-editor-actions">
                  <button
                    type="button"
                    class="secondary"
                    :disabled="index === 0"
                    :aria-label="`Naikkan ${item.checkpoint?.code}`"
                    @click="move(index, -1)"
                  >
                    <ArrowUp class="icon-xs" aria-hidden="true" /> Naik
                  </button>
                  <button
                    type="button"
                    class="secondary"
                    :disabled="index === form.checkpoints.length - 1"
                    :aria-label="`Turunkan ${item.checkpoint?.code}`"
                    @click="move(index, 1)"
                  >
                    <ArrowDown class="icon-xs" aria-hidden="true" /> Turun
                  </button>
                  <button
                    type="button"
                    class="danger"
                    :aria-label="`Hapus ${item.checkpoint?.code} dari rute`"
                    @click="remove(index)"
                  >
                    <Trash2 class="icon-xs" aria-hidden="true" /> Hapus
                  </button>
                </div>
              </div>
              <div class="checkpoint-fields">
                <label class="choice-card" :class="{ checked: item.is_required }">
                  <input v-model="item.is_required" type="checkbox" />
                  <span class="choice-card-copy">
                    <span class="choice-card-title">Wajib dikunjungi</span>
                    <span class="choice-card-help">Checkpoint harus dikunjungi sebelum patroli dapat ditutup</span>
                  </span>
                </label>
                <label class="form-field">
                  Kewajiban foto
                  <select v-model="item.photo_required">
                    <option :value="null">Ikuti pengaturan checkpoint</option>
                    <option :value="true">Wajib diambil</option>
                    <option :value="false">Tidak wajib</option>
                  </select>
                  <span class="field-help">Menentukan apakah foto checkpoint wajib ada saat checkpoint dikunjungi</span>
                </label>
                <label class="form-field">
                  Jeda minimum di lokasi (detik)
                  <input v-model.number="item.minimum_dwell_seconds" type="number" min="0" max="86400" />
                </label>
                <label class="form-field">
                  Catatan
                  <input v-model="item.notes" placeholder="Instruksi khusus untuk petugas (opsional)" />
                </label>
              </div>
            </article>
          </div>
        </section>

        <div class="actions route-modal-actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">Simpan rute</button>
        </div>
      </form>
    </ModalDialog>
  </main>
</template>
<style scoped>
.route-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.route-list {
  padding: 4px 0;
}
.route-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.route-code {
  font-size: 11px;
  font-weight: 500;
  letter-spacing: 0;
  color: var(--text-muted);
}
.route-side {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-shrink: 0;
  flex-wrap: wrap;
  justify-content: flex-end;
}
.route-modal-form {
  grid-template-columns: 1fr;
  gap: 18px;
}
.form-section {
  display: grid;
  gap: 12px;
  min-width: 0;
}
.form-section + .form-section {
  padding-top: 18px;
  border-top: 1px solid var(--divider-color);
}
.form-section-head {
  display: grid;
  gap: 2px;
}
.form-section-head h3 {
  margin: 0;
  font-size: 14px;
  font-weight: 600;
  letter-spacing: 0;
  color: var(--text-primary);
}
.form-section-help {
  margin: 0;
  font-size: 12px;
  line-height: 1.4;
  color: var(--text-muted);
}
.form-field {
  display: grid;
  gap: 6px;
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
  min-width: 0;
}
.form-grid-2 {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}
.form-grid-2 > * {
  min-width: 0;
}
.route-modal-form input:not([type='checkbox']),
.route-modal-form select,
.route-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
  font-weight: 500;
}
.form-subgroup {
  display: grid;
  gap: 10px;
  padding: 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
  min-width: 0;
}
.form-subgroup-head {
  display: grid;
  gap: 2px;
}
.form-subgroup-title {
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
}
.form-subgroup-head .field-help {
  font-size: 12px;
  line-height: 1.4;
}
.choice-card {
  display: grid;
  grid-template-columns: 18px minmax(0, 1fr);
  align-items: start;
  gap: 10px;
  min-height: 0;
  padding: 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
  color: var(--text-primary);
  cursor: pointer;
  transition: border-color var(--dur-fast) ease, background-color var(--dur-fast) ease;
}
.choice-card:hover {
  border-color: var(--glass-border-strong);
}
.choice-card:focus-within {
  border-color: var(--accent);
  outline: 2px solid var(--accent);
  outline-offset: 2px;
}
.choice-card.checked {
  border-color: var(--sem-blue-border);
  background: var(--sem-blue-bg);
}
.choice-card input[type='checkbox'] {
  width: 18px;
  height: 18px;
  min-height: 0;
  margin: 1px 0 0;
  justify-self: start;
  accent-color: var(--accent);
}
.choice-card-copy {
  display: grid;
  gap: 2px;
  min-width: 0;
}
.choice-card-title {
  font-size: 13px;
  font-weight: 600;
  line-height: 1.35;
  color: var(--text-primary);
}
.choice-card-help {
  font-size: 12px;
  font-weight: 400;
  line-height: 1.45;
  color: var(--text-secondary);
}
.checkpoint-editor-list {
  display: grid;
  gap: 10px;
}
.checkpoint-editor-item {
  display: grid;
  gap: 12px;
  padding: 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-elevated);
  min-width: 0;
}
.checkpoint-editor-head {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
}
.checkpoint-order {
  flex: 0 0 auto;
  width: 28px;
  height: 28px;
  border-radius: var(--radius-sm);
  display: grid;
  place-items: center;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  font-size: 12px;
  font-weight: 600;
  color: var(--text-primary);
}
.checkpoint-editor-title {
  display: grid;
  gap: 2px;
  flex: 1;
  min-width: 0;
  font-size: 13px;
}
.checkpoint-editor-title strong {
  font-weight: 600;
  line-height: 1.35;
  overflow-wrap: anywhere;
}
.checkpoint-editor-meta {
  font-size: 11.5px;
  font-weight: 500;
  color: var(--text-muted);
}
.checkpoint-editor-actions {
  display: flex;
  gap: 6px;
  flex-wrap: wrap;
  margin-left: auto;
}
.checkpoint-editor-actions .secondary,
.checkpoint-editor-actions .danger {
  min-height: 32px;
  padding: 5px 10px;
  font-size: 12px;
}
.checkpoint-fields {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 12px;
  align-items: start;
  min-width: 0;
}
.checkpoint-fields .choice-card,
.checkpoint-fields .form-field:last-child {
  grid-column: 1 / -1;
}
.checkpoint-empty {
  display: grid;
  gap: 4px;
  padding: 16px;
  border: 1px dashed var(--glass-border-strong);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
}
.checkpoint-empty strong {
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
}
.checkpoint-empty .field-help {
  font-size: 12px;
  line-height: 1.4;
}
.route-modal-actions {
  position: sticky;
  bottom: 0;
  z-index: 2;
  margin-top: 0;
  padding: 12px 0 2px;
  border-top: 1px solid var(--divider-color);
  background: var(--glass-modal);
}
@media (max-width: 760px) {
  .route-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .form-grid-2,
  .checkpoint-fields {
    grid-template-columns: 1fr;
  }
  .checkpoint-editor-actions {
    width: 100%;
    margin-left: 0;
  }
  .route-modal-actions {
    flex-direction: row;
    align-items: center;
  }
  .route-modal-actions button {
    flex: 1;
    width: auto;
  }
  .checkpoint-editor-actions button {
    flex: 1;
  }
}
</style>
