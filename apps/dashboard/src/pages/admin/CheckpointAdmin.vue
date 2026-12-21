<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import { MapPin, Plus, RefreshCw, Search, Trash2 } from '@lucide/vue';
import * as admin from '../../api/admin';
import { checkpointCode } from '../../lib/codegen';
import { CHECKPOINT_DEFAULTS, checkpointDraft, sortRoomsForBatch } from '../../lib/checkpointDraft';
import { roomsForZone, zoneForRoom } from '../../lib/roomScope';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type ChecklistItem = {
  item_key: string;
  label: string;
  description: string;
  is_required: boolean;
  sort_order: number;
  is_active: boolean;
};
type Checkpoint = {
  id: string;
  zone_id: string;
  zone?: { id: string; code: string; name: string } | null;
  room_id?: string | null;
  room?: { id: string; room_code: string; name: string; floor?: { name: string } | null } | null;
  code: string;
  name: string;
  location_description?: string | null;
  latitude?: number | null;
  longitude?: number | null;
  gps_radius_m?: number | null;
  gps_required: boolean;
  requires_photo: boolean;
  selfie_eligible: boolean;
  is_active: boolean;
  checklistItems?: ChecklistItem[];
};
type CheckpointForm = Omit<Checkpoint, 'id' | 'checklistItems' | 'zone' | 'room'> & { checklist_items: ChecklistItem[]; room_id: string };

const emptyForm = (): CheckpointForm => ({
  zone_id: '',
  room_id: '',
  code: '',
  name: '',
  location_description: '',
  latitude: null,
  longitude: null,
  ...CHECKPOINT_DEFAULTS,
  checklist_items: [],
});

const rows = ref<Checkpoint[]>([]);
const zones = ref<any[]>([]);
const rooms = ref<any[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
const editor = ref<Checkpoint | null | false>(false);
const form = ref<CheckpointForm>(emptyForm());
const submitting = ref(false);
const query = ref('');
const statusFilter = ref('');
const createMode = ref<'room' | 'area'>('room');
const codeTouched = ref(false);
const roomQuery = ref('');

const isCreate = computed(() => editor.value === null);
const existingCodes = computed(() =>
  rows.value
    .filter((row) => row.id !== (editor.value && typeof editor.value === 'object' ? editor.value.id : null))
    .map((row) => row.code),
);

const activeCount = computed(() => rows.value.filter(r => r.is_active).length);
const photoRequiredCount = computed(() => rows.value.filter(r => r.requires_photo).length);
const selfieCount = computed(() => rows.value.filter(r => r.selfie_eligible).length);

function zoneName(row: Checkpoint): string {
  return row.zone?.name ?? zones.value.find(z => z.id === row.zone_id)?.name ?? '-';
}

function roomName(row: Checkpoint): string {
  return row.room?.name ?? (row.room_id ? rooms.value.find(r => r.id === row.room_id)?.name ?? '-' : '-');
}

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter(r => {
    if (statusFilter.value === 'active' && !r.is_active) return false;
    if (statusFilter.value === 'inactive' && r.is_active) return false;
    if (!q) return true;
    return (
      r.code.toLowerCase().includes(q) ||
      r.name.toLowerCase().includes(q) ||
      zoneName(r).toLowerCase().includes(q) ||
      roomName(r).toLowerCase().includes(q)
    );
  });
});

function clearFilters() {
  statusFilter.value = '';
  query.value = '';
}

const selectedZone = computed(() => zones.value.find((zone) => zone.id === form.value.zone_id) ?? null);
const roomOptions = computed(() => roomsForZone(rooms.value, selectedZone.value, form.value.room_id || null));

const roomNeedsZone = computed(() => {
  if (createMode.value !== 'room' || !form.value.room_id) return false;
  const room = rooms.value.find((item) => item.id === form.value.room_id);
  return !!room && zoneForRoom(room, zones.value) === null;
});

const roomGroups = computed(() => {
  const q = roomQuery.value.trim().toLowerCase();
  const filtered = roomOptions.value.filter((room) => {
    if (room.id === form.value.room_id) return true;
    if (!q) return true;
    const haystack = [
      room.room_code,
      room.name,
      room.floor?.name,
      room.floor?.building?.code,
      room.floor?.building?.name,
    ].filter(Boolean).join(' ').toLowerCase();
    return haystack.includes(q);
  });
  const groups: Array<{ buildingId: string; label: string; rooms: any[] }> = [];
  for (const room of sortRoomsForBatch(filtered)) {
    const building = room.floor?.building;
    const buildingId = building?.id ?? room.floor?.building_id ?? 'tanpa-gedung';
    let group = groups.find((item) => item.buildingId === buildingId);
    if (!group) {
      const label = building
        ? [building.code, building.name].filter(Boolean).join(' · ')
        : 'Tanpa gedung';
      group = { buildingId, label: label || 'Tanpa gedung', rooms: [] };
      groups.push(group);
    }
    group.rooms.push(room);
  }
  return groups;
});

function generatedCode(): string {
  if (createMode.value === 'room') {
    const room = rooms.value.find((item) => item.id === form.value.room_id);
    if (!room) return '';
    return checkpointDraft(room, zones.value, existingCodes.value).code;
  }
  const name = form.value.name.trim();
  if (!name) return '';
  return checkpointCode(
    { buildingCode: selectedZone.value?.building?.code ?? null, name },
    existingCodes.value,
    40,
  );
}

function regenerateCode() {
  codeTouched.value = false;
  form.value.code = generatedCode();
}

function onRoomChange() {
  const room = rooms.value.find((item) => item.id === form.value.room_id);
  if (!room) {
    if (isCreate.value && !codeTouched.value) form.value.code = '';
    return;
  }
  const draft = checkpointDraft(room, zones.value, existingCodes.value);
  form.value.name = draft.name;
  form.value.zone_id = draft.zone_id ?? '';
  if (isCreate.value && !codeTouched.value) form.value.code = draft.code;
}

function onZoneChange() {
  const allowed = roomsForZone(rooms.value, selectedZone.value);
  if (form.value.room_id && !allowed.some((room) => room.id === form.value.room_id)) {
    form.value.room_id = '';
  }
  if (createMode.value === 'room' && !form.value.room_id && !codeTouched.value) {
    form.value.code = '';
  }
}

function setCreateMode(mode: 'room' | 'area') {
  if (!isCreate.value) return;
  createMode.value = mode;
  if (mode === 'area') form.value.room_id = '';
  if (!codeTouched.value) form.value.code = generatedCode();
}

watch([createMode, () => form.value.name, () => form.value.zone_id], () => {
  if (!isCreate.value || createMode.value !== 'area' || codeTouched.value) return;
  form.value.code = generatedCode();
});

async function load() {
  loading.value = true;
  error.value = null;
  try {
    [rows.value, zones.value, rooms.value] = await Promise.all([
      admin.list('/admin/checkpoints', { per_page: 200 }),
      admin.list('/admin/zones', { per_page: 200 }),
      admin.list('/admin/rooms', { per_page: 500 }),
    ]);
  } catch {
    error.value = 'Tidak bisa memuat checkpoint atau zona.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function startCreate() {
  editor.value = null;
  createMode.value = 'room';
  codeTouched.value = false;
  roomQuery.value = '';
  form.value = emptyForm();
  message.value = null;
  messageError.value = false;
}

async function startEdit(row: Checkpoint) {
  message.value = null;
  messageError.value = false;
  submitting.value = true;
  try {
    const detail = (await admin.get('/admin/checkpoints', row.id)) as Checkpoint;
    editor.value = detail;
    createMode.value = detail.room_id ? 'room' : 'area';
    codeTouched.value = true;
    roomQuery.value = '';
    form.value = {
      zone_id: detail.zone_id,
      room_id: detail.room_id ?? '',
      code: detail.code,
      name: detail.name,
      location_description: detail.location_description ?? '',
      latitude: detail.latitude ?? null,
      longitude: detail.longitude ?? null,
      gps_radius_m: detail.gps_radius_m ?? 50,
      gps_required: detail.gps_required,
      requires_photo: detail.requires_photo,
      selfie_eligible: detail.selfie_eligible,
      is_active: detail.is_active,
      checklist_items: (detail.checklistItems ?? []).map((item, index) => ({
        item_key: item.item_key,
        label: item.label,
        description: item.description ?? '',
        is_required: item.is_required,
        sort_order: item.sort_order ?? index,
        is_active: item.is_active,
      })),
    };
  } catch (cause: any) {
    message.value = cause?.response?.data?.message ?? 'Tidak bisa memuat detail checkpoint.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

function closeEditor() {
  editor.value = false;
  createMode.value = 'room';
  codeTouched.value = false;
  roomQuery.value = '';
  form.value = emptyForm();
}

function addItem() {
  form.value.checklist_items.push({
    item_key: '',
    label: '',
    description: '',
    is_required: true,
    sort_order: form.value.checklist_items.length,
    is_active: true,
  });
}

function removeItem(index: number) {
  form.value.checklist_items.splice(index, 1);
  form.value.checklist_items.forEach((item, order) => {
    item.sort_order = order;
  });
}

async function save() {
  message.value = null;
  messageError.value = false;
  if (isCreate.value && createMode.value === 'room' && !form.value.room_id) {
    message.value = 'Pilih ruangan untuk checkpoint ini, atau gunakan mode Checkpoint area.';
    messageError.value = true;
    return;
  }
  if (!form.value.code.trim()) form.value.code = generatedCode();
  if (!form.value.zone_id || !form.value.code.trim() || !form.value.name.trim()) {
    message.value = 'Zona, kode, dan nama wajib diisi.';
    messageError.value = true;
    return;
  }
  const keys = form.value.checklist_items.map(item => item.item_key.trim());
  if (
    keys.some(key => !key) ||
    new Set(keys).size !== keys.length ||
    form.value.checklist_items.some(item => !item.label.trim())
  ) {
    message.value = 'Setiap item checklist wajib punya key dan label unik.';
    messageError.value = true;
    return;
  }
  const payload = {
    ...form.value,
    code: form.value.code.trim(),
    name: form.value.name.trim(),
    room_id: form.value.room_id || null,
    checklist_items: form.value.checklist_items.map((item, index) => ({
      ...item,
      item_key: item.item_key.trim(),
      label: item.label.trim(),
      sort_order: index,
    })),
  };
  submitting.value = true;
  try {
    if (editor.value) await admin.update('/admin/checkpoints', editor.value.id, payload);
    else await admin.create('/admin/checkpoints', payload);
    message.value = editor.value ? 'Checkpoint diperbarui.' : 'Checkpoint dibuat.';
    closeEditor();
    await load();
  } catch (cause: any) {
    message.value =
      Object.values(cause?.response?.data?.errors ?? {}).flat().join(' ') ||
      cause?.response?.data?.message ||
      'Gagal menyimpan checkpoint.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Checkpoint" subtitle="Titik pemeriksaan patroli, GPS radius, foto wajib, dan checklist">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah checkpoint
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>

    <section class="checkpoint-stats" aria-label="Ringkasan checkpoint">
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total checkpoint</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ activeCount }}</span>
        <span class="stat-label">Aktif</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ photoRequiredCount }}</span>
        <span class="stat-label">Foto wajib</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ selfieCount }}</span>
        <span class="stat-label">Selfie diizinkan</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status checkpoint
        <select v-model="statusFilter" class="status-select" aria-label="Filter status checkpoint">
          <option value="">Semua status ({{ rows.length }})</option>
          <option value="active">Aktif ({{ activeCount }})</option>
          <option value="inactive">Nonaktif ({{ rows.length - activeCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari checkpoint
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Kode, nama, zona, ruangan…" aria-label="Cari checkpoint" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || statusFilter ? 'Tidak ada checkpoint yang cocok dengan filter ini.' : 'Belum ada checkpoint.'"
    />
    <div v-else class="checkpoint-list card">
      <div v-for="row in filteredRows" :key="row.id" class="triage-item checkpoint-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ urgent: !row.is_active, important: row.gps_required }" />
          <span class="checkpoint-icon" aria-hidden="true"><MapPin class="icon-sm" /></span>
          <div class="checkpoint-body">
            <span class="mono checkpoint-code">{{ row.code }}</span>
            <strong class="triage-title">{{ row.name }}</strong>
            <span class="triage-guard">
              {{ zoneName(row) }}
              <template v-if="row.room?.floor?.name"> · {{ row.room.floor.name }}</template>
              · {{ roomName(row) }}
            </span>
            <span class="meta mono">
              <template v-if="row.latitude != null && row.longitude != null">
                GPS {{ row.latitude }}, {{ row.longitude }}<template v-if="row.gps_radius_m"> ±{{ row.gps_radius_m }}m</template>
              </template>
              <template v-else>GPS belum diatur</template>
            </span>
            <span class="chip-row">
              <span v-if="row.requires_photo" class="badge badge-blue">Foto wajib</span>
              <span v-if="row.gps_required" class="status-chip warn">GPS wajib</span>
              <span v-if="row.selfie_eligible" class="badge badge-amber">Selfie diizinkan</span>
            </span>
          </div>
        </div>
        <div class="checkpoint-side">
          <span class="badge" :class="row.is_active ? 'badge-green' : 'badge-neutral'">
            {{ row.is_active ? 'Aktif' : 'Nonaktif' }}
          </span>
          <button type="button" class="secondary" :disabled="submitting" @click="startEdit(row)">Edit</button>
        </div>
      </div>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="editor ? `Edit checkpoint · ${editor.code}` : 'Tambah checkpoint'"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form checkpoint-modal-form" @submit.prevent="save">
        <div class="form-section">
          <div class="mode-head">
            <h3>Zona &amp; ruangan</h3>
            <div v-if="isCreate" class="mode-toggle" role="group" aria-label="Mode checkpoint">
              <button
                type="button"
                class="secondary"
                :class="{ active: createMode === 'room' }"
                :aria-pressed="createMode === 'room'"
                @click="setCreateMode('room')"
              >
                Dari ruangan
              </button>
              <button
                type="button"
                class="secondary"
                :class="{ active: createMode === 'area' }"
                :aria-pressed="createMode === 'area'"
                @click="setCreateMode('area')"
              >
                Checkpoint area
              </button>
            </div>
          </div>
          <div v-if="createMode === 'room' || !isCreate" class="form-grid-2">
            <label class="form-field">
              Cari ruangan
              <input
                v-model="roomQuery"
                type="search"
                placeholder="Kode, nama, gedung, lantai…"
                aria-label="Cari ruangan"
              />
            </label>
            <label class="form-field">
              {{ isCreate ? 'Ruangan' : 'Ruangan (opsional)' }}
              <select v-model="form.room_id" @change="onRoomChange">
                <option value="">{{ isCreate && createMode === 'room' ? 'Pilih ruangan' : 'Tanpa ruangan' }}</option>
                <optgroup v-for="group in roomGroups" :key="group.buildingId" :label="group.label">
                  <option v-for="room in group.rooms" :key="room.id" :value="room.id">
                    {{ room.floor?.name ?? '-' }} · {{ room.room_code }} · {{ room.name }}
                  </option>
                </optgroup>
              </select>
            </label>
          </div>
          <label class="form-field">
            Zona
            <select v-model="form.zone_id" required @change="onZoneChange">
              <option value="">Pilih zona</option>
              <option v-for="zone in zones" :key="zone.id" :value="zone.id">{{ zone.code }} · {{ zone.name }}</option>
            </select>
            <span v-if="roomNeedsZone" class="field-help">Zona belum cocok otomatis; pilih manual.</span>
          </label>
        </div>

        <div class="form-section">
          <h3>Kode &amp; nama</h3>
          <div class="form-grid-2">
            <div class="form-field">
              <label for="checkpoint-code">Kode</label>
              <div class="code-input-row">
                <input
                  id="checkpoint-code"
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
            </div>
            <label class="form-field">Nama<input v-model="form.name" required maxlength="150" /></label>
          </div>
          <label class="form-field">
            Deskripsi lokasi
            <input v-model="form.location_description" />
          </label>
        </div>

        <div class="form-section">
          <h3>Lokasi GPS</h3>
          <div class="form-grid-2">
            <label class="form-field">Latitude<input v-model.number="form.latitude" type="number" min="-90" max="90" step="any" /></label>
            <label class="form-field">Longitude<input v-model.number="form.longitude" type="number" min="-180" max="180" step="any" /></label>
          </div>
          <label class="form-field">
            Radius GPS (m)
            <input v-model.number="form.gps_radius_m" type="number" min="1" />
          </label>
        </div>

        <div class="form-section">
          <h3>Kewajiban &amp; status</h3>
          <div class="check-grid">
            <label class="check-field">
              <input v-model="form.gps_required" type="checkbox" />
              <span>GPS wajib</span>
            </label>
            <label class="check-field">
              <input v-model="form.requires_photo" type="checkbox" />
              <span>Foto wajib</span>
            </label>
            <label class="check-field">
              <input v-model="form.selfie_eligible" type="checkbox" />
              <span>Selfie diizinkan</span>
            </label>
            <label class="check-field">
              <input v-model="form.is_active" type="checkbox" />
              <span>Checkpoint aktif</span>
            </label>
          </div>
        </div>

        <div class="form-section">
          <div class="checklist-head">
            <h3>Checklist checkpoint</h3>
            <button type="button" class="secondary" @click="addItem">
              <Plus class="icon-xs" aria-hidden="true" /> Tambah item checklist
            </button>
          </div>
          <p v-if="!form.checklist_items.length" class="meta">Belum ada item checklist.</p>
          <div v-else class="checklist-editor-list">
            <div v-for="(item, index) in form.checklist_items" :key="index" class="checklist-item-card">
              <div class="checklist-item-head">
                <span class="checkpoint-order mono">{{ index + 1 }}</span>
                <strong class="checklist-item-title">{{ item.label || 'Item baru' }}</strong>
                <button
                  type="button"
                  class="danger"
                  :aria-label="`Hapus item checklist ${index + 1}`"
                  @click="removeItem(index)"
                >
                  <Trash2 class="icon-xs" aria-hidden="true" /> Hapus item
                </button>
              </div>
              <div class="form-grid-2">
                <label class="form-field">Key<input v-model="item.item_key" required maxlength="60" /></label>
                <label class="form-field">Label<input v-model="item.label" required maxlength="180" /></label>
              </div>
              <label class="form-field">
                Deskripsi
                <input v-model="item.description" />
              </label>
              <div class="check-grid">
                <label class="check-field">
                  <input v-model="item.is_required" type="checkbox" />
                  <span>Wajib diisi</span>
                </label>
                <label class="check-field">
                  <input v-model="item.is_active" type="checkbox" />
                  <span>Aktif</span>
                </label>
              </div>
            </div>
          </div>
        </div>

        <div class="actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">Simpan</button>
        </div>
      </form>
    </ModalDialog>
  </main>
</template>

<style scoped>
.checkpoint-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.checkpoint-list {
  padding: 4px 0;
}
.checkpoint-icon {
  flex: 0 0 auto;
  width: 36px;
  height: 36px;
  border-radius: 10px;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  color: var(--text-secondary);
}
.checkpoint-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.checkpoint-code {
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.04em;
  color: var(--text-muted);
}
.checkpoint-side {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-shrink: 0;
}
.checkpoint-modal-form {
  grid-template-columns: 1fr;
}
.mode-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  flex-wrap: wrap;
}
.mode-toggle {
  display: inline-flex;
  gap: 4px;
  padding: 3px;
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
  background: var(--glass-input);
}
.mode-toggle button {
  min-height: 32px;
  padding: 6px 12px;
  font-size: 12px;
}
.mode-toggle button.active {
  background: var(--primary-bg);
  color: var(--primary-fg);
  border-color: var(--primary-bg);
}
.form-section {
  display: grid;
  gap: 10px;
  min-width: 0;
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
.checkpoint-modal-form input,
.checkpoint-modal-form select,
.checkpoint-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
.check-grid {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 20px;
}
.checklist-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  flex-wrap: wrap;
}
.checklist-editor-list {
  display: grid;
  gap: 10px;
}
.checklist-item-card {
  display: grid;
  gap: 10px;
  padding: 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
  background: var(--glass-input);
  min-width: 0;
}
.checklist-item-head {
  display: flex;
  align-items: center;
  gap: 10px;
}
.checkpoint-order {
  flex: 0 0 auto;
  width: 28px;
  height: 28px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 12px;
  font-weight: 700;
  color: var(--text-primary);
}
.checklist-item-title {
  flex: 1;
  min-width: 0;
  font-size: 13px;
}
@media (max-width: 760px) {
  .checkpoint-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .form-grid-2 {
    grid-template-columns: 1fr;
  }
}
</style>
