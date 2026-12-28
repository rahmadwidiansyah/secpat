<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import { ListChecks, MapPin, Plus, RefreshCw, Search, Trash2 } from '@lucide/vue';
import * as admin from '../../api/admin';
import { checkpointCode } from '../../lib/codegen';
import { CHECKPOINT_DEFAULTS, checkpointDraft, sortRoomsForBatch } from '../../lib/checkpointDraft';
import { roomsForZone, zoneForRoom } from '../../lib/roomScope';
import { watchMessageToast } from '../../composables/useToast';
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
watchMessageToast(message, messageError);
const editor = ref<Checkpoint | null | false>(false);
const form = ref<CheckpointForm>(emptyForm());
const submitting = ref(false);
const deletingId = ref<string | null>(null);
const query = ref('');
const statusFilter = ref('');
const createMode = ref<'room' | 'area'>('room');
const codeTouched = ref(false);
const roomQuery = ref('');
const batchOpen = ref(false);
const batchSelectedIds = ref<string[]>([]);
const batchBuildingFilter = ref('');
const batchQuery = ref('');
const batchShowAll = ref(false);
const batchRequiresPhoto = ref(true);
const batchSelfieEligible = ref(true);
const batchBusy = ref(false);
const batchProgress = ref({ done: 0, total: 0 });
const batchResult = ref<{ ok: number; failed: Array<{ roomId: string; code: string; message: string }> } | null>(null);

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

const batchBuildings = computed(() => {
  const map = new Map<string, { id: string; code: string; label: string }>();
  for (const room of rooms.value) {
    const building = room.floor?.building;
    if (!building?.id || map.has(building.id)) continue;
    map.set(building.id, {
      id: building.id,
      code: building.code ?? '',
      label: [building.code, building.name].filter(Boolean).join(' · ') || building.name,
    });
  }
  return [...map.values()].sort((a, b) => a.code.localeCompare(b.code));
});

const activeCheckpointsByRoom = computed(() => {
  const map = new Map<string, string[]>();
  for (const row of rows.value) {
    if (!row.room_id || !row.is_active) continue;
    const list = map.get(row.room_id) ?? [];
    list.push(row.code);
    map.set(row.room_id, list);
  }
  return map;
});

const inactiveCheckpointsByRoom = computed(() => {
  const map = new Map<string, string[]>();
  for (const row of rows.value) {
    if (!row.room_id || row.is_active) continue;
    const list = map.get(row.room_id) ?? [];
    list.push(row.code);
    map.set(row.room_id, list);
  }
  return map;
});

const batchRooms = computed(() => {
  const q = batchQuery.value.trim().toLowerCase();
  const filtered = rooms.value.filter((room) => {
    if (batchBuildingFilter.value) {
      const buildingId = room.floor?.building?.id ?? room.floor?.building_id ?? '';
      if (buildingId !== batchBuildingFilter.value) return false;
    }
    if (!batchShowAll.value && (activeCheckpointsByRoom.value.get(room.id)?.length ?? 0) > 0) {
      return false;
    }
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
  return sortRoomsForBatch(filtered);
});

const batchGroups = computed(() => {
  const buildings: Array<{
    buildingId: string;
    buildingLabel: string;
    floors: Array<{ floorId: string; floorLabel: string; rooms: any[] }>;
  }> = [];
  for (const room of batchRooms.value) {
    const building = room.floor?.building;
    const buildingId = building?.id ?? room.floor?.building_id ?? 'tanpa-gedung';
    const buildingLabel = building
      ? [building.code, building.name].filter(Boolean).join(' · ')
      : 'Tanpa gedung';
    let group = buildings.find((item) => item.buildingId === buildingId);
    if (!group) {
      group = { buildingId, buildingLabel: buildingLabel || 'Tanpa gedung', floors: [] };
      buildings.push(group);
    }
    const floorId = room.floor?.id ?? `${buildingId}-tanpa-lantai`;
    const floorLabel = room.floor?.name ?? 'Tanpa lantai';
    let floor = group.floors.find((item) => item.floorId === floorId);
    if (!floor) {
      floor = { floorId, floorLabel, rooms: [] };
      group.floors.push(floor);
    }
    floor.rooms.push(room);
  }
  return buildings;
});

const batchAllVisibleSelected = computed(
  () =>
    batchRooms.value.length > 0 &&
    batchRooms.value.every((room) => batchSelectedIds.value.includes(room.id)),
);

function toggleBatchAll() {
  const visibleIds = batchRooms.value.map((room) => room.id);
  if (batchAllVisibleSelected.value) {
    batchSelectedIds.value = batchSelectedIds.value.filter((id) => !visibleIds.includes(id));
    return;
  }
  batchSelectedIds.value = [...new Set([...batchSelectedIds.value, ...visibleIds])];
}

function startBatch() {
  batchSelectedIds.value = [];
  batchBuildingFilter.value = '';
  batchQuery.value = '';
  batchShowAll.value = false;
  batchRequiresPhoto.value = true;
  batchSelfieEligible.value = true;
  batchProgress.value = { done: 0, total: 0 };
  batchResult.value = null;
  batchBusy.value = false;
  batchOpen.value = true;
}

function closeBatch() {
  if (batchBusy.value) return;
  batchOpen.value = false;
}

async function refreshCheckpoints() {
  rows.value = await admin.list('/admin/checkpoints', { per_page: 200 });
}

async function submitBatch() {
  if (batchBusy.value || !batchSelectedIds.value.length) return;
  const selected = sortRoomsForBatch(
    rooms.value.filter((room) => batchSelectedIds.value.includes(room.id)),
  );
  const existing = new Set(rows.value.map((row) => row.code));
  const total = selected.length;
  const failed: Array<{ roomId: string; code: string; message: string }> = [];
  let ok = 0;
  batchBusy.value = true;
  batchProgress.value = { done: 0, total };
  batchResult.value = null;
  message.value = null;
  messageError.value = false;

  for (const room of selected) {
    const draft = checkpointDraft(room, zones.value, existing);
    if (!draft.zone_id) {
      failed.push({
        roomId: room.id,
        code: draft.code,
        message: 'Zona untuk lantai ini belum ada.',
      });
    } else {
      try {
        await admin.create('/admin/checkpoints', {
          zone_id: draft.zone_id,
          room_id: room.id,
          code: draft.code,
          name: draft.name,
          ...CHECKPOINT_DEFAULTS,
          requires_photo: batchRequiresPhoto.value,
          selfie_eligible: batchSelfieEligible.value,
          checklist_items: [],
        });
        existing.add(draft.code);
        ok += 1;
      } catch (cause: any) {
        const detail =
          Object.values(cause?.response?.data?.errors ?? {}).flat().join(' ') ||
          cause?.response?.data?.message ||
          'Gagal menyimpan checkpoint.';
        failed.push({ roomId: room.id, code: draft.code, message: String(detail) });
      }
    }
    batchProgress.value = { done: batchProgress.value.done + 1, total };
  }

  batchSelectedIds.value = failed.map((item) => item.roomId);
  batchResult.value = { ok, failed };
  try {
    await refreshCheckpoints();
  } catch {
    message.value = 'Checkpoint selesai diproses, tetapi daftar gagal dimuat ulang.';
    messageError.value = true;
  }
  if (ok > 0) {
    message.value = `Berhasil ${ok} checkpoint.`;
    messageError.value = false;
  }
  batchBusy.value = false;
}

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

async function removeCheckpoint(row: Checkpoint) {
  if (deletingId.value) return;
  const confirmed = window.confirm(
    `Hapus checkpoint ${row.code} · ${row.name}? Tindakan ini tidak bisa dibatalkan.`,
  );
  if (!confirmed) return;
  deletingId.value = row.id;
  message.value = null;
  messageError.value = false;
  try {
    await admin.remove('/admin/checkpoints', row.id);
    if (editor.value && typeof editor.value === 'object' && editor.value.id === row.id) {
      closeEditor();
    }
    message.value = 'Checkpoint dihapus.';
    await load();
  } catch (cause: any) {
    const data = cause?.response?.data;
    message.value =
      data?.code === 'RESOURCE_IN_USE'
        ? 'Checkpoint masih dipakai rute atau riwayat patroli. Nonaktifkan saja.'
        : data?.message ?? 'Gagal menghapus checkpoint.';
    messageError.value = true;
  } finally {
    deletingId.value = null;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Checkpoint" subtitle="Titik pemeriksaan patroli, GPS radius, foto wajib, dan checklist">
      <template #actions>
        <button type="button" class="secondary" @click="startBatch">
          <ListChecks class="icon-xs" aria-hidden="true" /> Tambah massal
        </button>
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
    <LoadingState v-if="loading && !rows.length" />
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
              <span v-else class="status-chip danger">GPS tidak wajib</span>
              <span v-if="row.selfie_eligible" class="badge badge-amber">Selfie diizinkan</span>
            </span>
            <p v-if="!row.gps_required" class="meta gps-warning">
              Peringatan: QR bisa dipindai dari mana saja tanpa validasi lokasi.
            </p>
          </div>
        </div>
        <div class="checkpoint-side">
          <span class="badge" :class="row.is_active ? 'badge-green' : 'badge-neutral'">
            {{ row.is_active ? 'Aktif' : 'Nonaktif' }}
          </span>
          <button type="button" class="secondary" :disabled="submitting" @click="startEdit(row)">Edit</button>
          <button
            type="button"
            class="danger"
            :disabled="deletingId === row.id || submitting"
            @click="removeCheckpoint(row)"
          >
            <Trash2 class="icon-xs" aria-hidden="true" />
            {{ deletingId === row.id ? 'Menghapus…' : 'Hapus checkpoint' }}
          </button>
        </div>
      </div>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="editor ? `Edit checkpoint · ${editor.code}` : 'Tambah checkpoint'"
      :subtitle="editor
        ? 'Perbarui lokasi, kewajiban, dan checklist checkpoint.'
        : 'Atur lokasi, kewajiban patroli, dan checklist pemeriksaan.'"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form checkpoint-modal-form" @submit.prevent="save">
        <section class="form-section" aria-labelledby="checkpoint-section-location">
          <div class="form-section-head">
            <h3 id="checkpoint-section-location">Zona &amp; ruangan</h3>
            <p class="form-section-help">Tentukan lokasi checkpoint. Mode ruangan mengisi kode, nama, dan zona otomatis.</p>
          </div>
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
            <span v-else class="field-help">Zona mengikuti ruangan terpilih dan tetap bisa diubah manual</span>
          </label>
        </section>

        <section class="form-section" aria-labelledby="checkpoint-section-identity">
          <div class="form-section-head">
            <h3 id="checkpoint-section-identity">Kode &amp; nama</h3>
            <p class="form-section-help">Identitas checkpoint yang tampil di QR, rute, dan laporan patroli.</p>
          </div>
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
              <span class="field-help">Terisi otomatis dari ruangan atau nama; bisa diubah manual</span>
            </div>
            <label class="form-field">
              Nama
              <input v-model="form.name" required maxlength="150" placeholder="Contoh: Lobby Utama" />
            </label>
          </div>
          <label class="form-field">
            Deskripsi lokasi
            <input v-model="form.location_description" placeholder="Contoh: Pintu masuk utama lantai 1" />
            <span class="field-help">Petunjuk singkat posisi checkpoint di lokasi (opsional)</span>
          </label>
        </section>

        <section class="form-section" aria-labelledby="checkpoint-section-gps">
          <div class="form-section-head">
            <h3 id="checkpoint-section-gps">Lokasi GPS</h3>
            <p class="form-section-help">Koordinat dan radius dipakai untuk memvalidasi posisi petugas saat checkpoint diwajibkan GPS.</p>
          </div>
          <div class="form-grid-2">
            <label class="form-field">
              Latitude
              <input v-model.number="form.latitude" type="number" min="-90" max="90" step="any" placeholder="-7.039400" />
            </label>
            <label class="form-field">
              Longitude
              <input v-model.number="form.longitude" type="number" min="-180" max="180" step="any" placeholder="110.487000" />
            </label>
          </div>
          <label class="form-field">
            Radius GPS (m)
            <input v-model.number="form.gps_radius_m" type="number" min="1" placeholder="50" />
            <span class="field-help">Batas jarak toleransi dari titik koordinat dalam meter</span>
          </label>
        </section>

        <section class="form-section" aria-labelledby="checkpoint-section-rules">
          <div class="form-section-head">
            <h3 id="checkpoint-section-rules">Kewajiban &amp; status</h3>
            <p class="form-section-help">Aturan yang berlaku saat checkpoint dikunjungi dan ketersediaannya untuk patroli.</p>
          </div>
          <div class="choice-grid">
            <label class="choice-card" :class="{ checked: form.gps_required }">
              <input v-model="form.gps_required" type="checkbox" />
              <span class="choice-card-copy">
                <span class="choice-card-title">GPS wajib</span>
                <span class="choice-card-help">Petugas harus berada dalam radius GPS saat checkpoint dikunjungi</span>
              </span>
            </label>
            <label class="choice-card" :class="{ checked: form.requires_photo }">
              <input v-model="form.requires_photo" type="checkbox" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Foto wajib</span>
                <span class="choice-card-help">Foto checkpoint harus diambil setiap kali checkpoint dikunjungi</span>
              </span>
            </label>
            <label class="choice-card" :class="{ checked: form.selfie_eligible }">
              <input v-model="form.selfie_eligible" type="checkbox" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Selfie diizinkan</span>
                <span class="choice-card-help">Checkpoint bisa dipilih saat rute mengatur selfie acak per patroli</span>
              </span>
            </label>
            <label class="choice-card" :class="{ checked: form.is_active }">
              <input v-model="form.is_active" type="checkbox" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Checkpoint aktif</span>
                <span class="choice-card-help">Nonaktifkan bila checkpoint tidak lagi dipakai; data dan riwayat tetap tersimpan</span>
              </span>
            </label>
          </div>
        </section>

        <section class="form-section" aria-labelledby="checkpoint-section-checklist">
          <div class="checklist-head">
            <div class="form-section-head">
              <h3 id="checkpoint-section-checklist">Checklist checkpoint</h3>
              <p class="form-section-help">Item yang diperiksa petugas di lokasi dan tampil saat checkpoint dipindai.</p>
            </div>
            <button type="button" class="secondary" @click="addItem">
              <Plus class="icon-xs" aria-hidden="true" /> Tambah item checklist
            </button>
          </div>
          <div v-if="!form.checklist_items.length" class="form-empty">
            <strong>Belum ada item checklist</strong>
            <span class="field-help">Checkpoint tetap bisa disimpan tanpa checklist. Tambah item untuk memandu pemeriksaan di lokasi.</span>
          </div>
          <div v-else class="checklist-editor-list">
            <article v-for="(item, index) in form.checklist_items" :key="index" class="checklist-item-card">
              <div class="checklist-item-head">
                <span class="checkpoint-order mono" aria-hidden="true">{{ index + 1 }}</span>
                <strong class="checklist-item-title">{{ item.label || 'Item baru' }}</strong>
                <button
                  type="button"
                  class="danger checklist-remove"
                  :aria-label="`Hapus item checklist ${index + 1}`"
                  @click="removeItem(index)"
                >
                  <Trash2 class="icon-xs" aria-hidden="true" /> Hapus
                </button>
              </div>
              <div class="form-grid-2">
                <label class="form-field">
                  Key
                  <input v-model="item.item_key" required maxlength="60" placeholder="contoh: pintu_terkunci" />
                </label>
                <label class="form-field">
                  Label
                  <input v-model="item.label" required maxlength="180" placeholder="Contoh: Pintu terkunci" />
                </label>
              </div>
              <label class="form-field">
                Deskripsi
                <input v-model="item.description" placeholder="Instruksi singkat untuk petugas (opsional)" />
              </label>
              <div class="choice-grid">
                <label class="choice-card" :class="{ checked: item.is_required }">
                  <input v-model="item.is_required" type="checkbox" />
                  <span class="choice-card-copy">
                    <span class="choice-card-title">Wajib diisi</span>
                    <span class="choice-card-help">Petugas harus mengisi item ini sebelum checkpoint selesai</span>
                  </span>
                </label>
                <label class="choice-card" :class="{ checked: item.is_active }">
                  <input v-model="item.is_active" type="checkbox" />
                  <span class="choice-card-copy">
                    <span class="choice-card-title">Item aktif</span>
                    <span class="choice-card-help">Item nonaktif tetap tersimpan tetapi tidak tampil saat patroli</span>
                  </span>
                </label>
              </div>
            </article>
          </div>
        </section>

        <div class="actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">Simpan</button>
        </div>
      </form>
    </ModalDialog>

    <ModalDialog
      :open="batchOpen"
      title="Tambah checkpoint massal"
      subtitle="Pilih ruangan; kode, nama, dan zona terisi otomatis."
      size="lg"
      @update:open="(open: boolean) => !open && closeBatch()"
    >
      <div class="batch-modal">
        <section class="form-section" aria-labelledby="batch-section-rooms">
          <div class="form-section-head">
            <h3 id="batch-section-rooms">Pilih ruangan</h3>
            <p class="form-section-help">Ruangan yang sudah punya checkpoint aktif disembunyikan sampai opsi tampilkan semua diaktifkan.</p>
          </div>
          <div class="batch-filters">
            <label class="form-field">
              Gedung
              <select v-model="batchBuildingFilter" :disabled="batchBusy">
                <option value="">Semua gedung</option>
                <option v-for="building in batchBuildings" :key="building.id" :value="building.id">
                  {{ building.label }}
                </option>
              </select>
            </label>
            <label class="form-field grow">
              Cari ruangan
              <input
                v-model="batchQuery"
                type="search"
                placeholder="Kode, nama, lantai…"
                :disabled="batchBusy"
              />
            </label>
          </div>

          <div class="batch-toolbar">
            <label class="choice-card batch-show-all" :class="{ checked: batchShowAll }">
              <input v-model="batchShowAll" type="checkbox" :disabled="batchBusy" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Tampilkan semua ruangan</span>
                <span class="choice-card-help">Termasuk ruangan yang sudah memiliki checkpoint</span>
              </span>
            </label>
            <button
              type="button"
              class="secondary"
              :disabled="batchBusy || !batchRooms.length"
              @click="toggleBatchAll"
            >
              {{ batchAllVisibleSelected ? 'Batal pilih semua' : 'Pilih semua' }}
            </button>
          </div>

          <div v-if="!batchRooms.length" class="form-empty">
            <strong>Tidak ada ruangan yang cocok</strong>
            <span class="field-help">Ubah filter atau aktifkan "Tampilkan semua ruangan" untuk melihat ruangan yang sudah punya checkpoint.</span>
          </div>
          <div v-else class="batch-room-list">
            <section v-for="building in batchGroups" :key="building.buildingId" class="batch-building">
              <h3>{{ building.buildingLabel }}</h3>
              <div v-for="floor in building.floors" :key="floor.floorId" class="batch-floor">
                <h4>{{ floor.floorLabel }}</h4>
                <ul>
                  <li v-for="room in floor.rooms" :key="room.id">
                    <label class="batch-room-label">
                      <input
                        v-model="batchSelectedIds"
                        type="checkbox"
                        :value="room.id"
                        :disabled="batchBusy"
                      />
                      <span class="batch-room-copy">
                        <span class="batch-room-main">
                          <span class="mono">{{ room.room_code }}</span>
                          <span>{{ room.name }}</span>
                        </span>
                        <span
                          v-if="activeCheckpointsByRoom.get(room.id)?.length"
                          class="badge badge-amber batch-room-badge"
                        >
                          Sudah ada: {{ activeCheckpointsByRoom.get(room.id)?.join(', ') }}
                        </span>
                        <span
                          v-else-if="inactiveCheckpointsByRoom.get(room.id)?.length"
                          class="badge badge-neutral batch-room-badge"
                        >
                          Checkpoint nonaktif: {{ inactiveCheckpointsByRoom.get(room.id)?.join(', ') }}
                        </span>
                      </span>
                    </label>
                  </li>
                </ul>
              </div>
            </section>
          </div>
        </section>

        <section class="form-section" aria-labelledby="batch-section-options">
          <div class="form-section-head">
            <h3 id="batch-section-options">Opsi checkpoint baru</h3>
            <p class="form-section-help">Berlaku untuk semua checkpoint yang dibuat dalam batch ini.</p>
          </div>
          <div class="choice-grid batch-options">
            <label class="choice-card" :class="{ checked: batchRequiresPhoto }">
              <input v-model="batchRequiresPhoto" type="checkbox" :disabled="batchBusy" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Wajib foto</span>
                <span class="choice-card-help">Setiap checkpoint baru mewajibkan foto saat dikunjungi</span>
              </span>
            </label>
            <label class="choice-card" :class="{ checked: batchSelfieEligible }">
              <input v-model="batchSelfieEligible" type="checkbox" :disabled="batchBusy" />
              <span class="choice-card-copy">
                <span class="choice-card-title">Izinkan selfie</span>
                <span class="choice-card-help">Checkpoint baru bisa dipilih untuk selfie acak di rute</span>
              </span>
            </label>
          </div>
        </section>

        <p v-if="batchBusy" class="meta" role="status">
          Memproses {{ batchProgress.done }}/{{ batchProgress.total }}…
        </p>
        <p v-if="batchResult" class="batch-summary" role="status">
          Berhasil {{ batchResult.ok }} checkpoint.
          <template v-if="batchResult.failed.length">
            Gagal: {{ batchResult.failed.map((item) => `${item.code} (${item.message})`).join(', ') }}
          </template>
        </p>

        <div class="actions batch-actions">
          <button type="button" class="secondary" :disabled="batchBusy" @click="closeBatch">Tutup</button>
          <button
            type="button"
            class="primary"
            :disabled="batchBusy || !batchSelectedIds.length"
            @click="submitBatch"
          >
            {{ batchBusy ? `Memproses ${batchProgress.done}/${batchProgress.total}…` : `Buat ${batchSelectedIds.length} checkpoint` }}
          </button>
        </div>
      </div>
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
  border-radius: var(--radius-sm);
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
  font-weight: 500;
  letter-spacing: 0;
  color: var(--text-muted);
}
.checkpoint-side {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 10px;
  flex-shrink: 0;
  flex-wrap: wrap;
}
.checkpoint-modal-form {
  grid-template-columns: 1fr;
  gap: 16px;
}
.checkpoint-modal-form input:not([type='checkbox']):not([type='radio']),
.checkpoint-modal-form select,
.checkpoint-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
.mode-toggle {
  display: inline-flex;
  justify-self: start;
  gap: 4px;
  padding: 3px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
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
.checklist-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}
.checklist-head .form-section-head {
  flex: 1 1 260px;
}
.checklist-head > button {
  flex-shrink: 0;
}
.checklist-editor-list {
  display: grid;
  gap: 12px;
}
.checklist-item-card {
  display: grid;
  gap: 12px;
  min-width: 0;
  padding: 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-elevated);
}
.checklist-item-head {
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
.checklist-item-title {
  flex: 1;
  min-width: 0;
  font-size: 13px;
  font-weight: 600;
  overflow-wrap: anywhere;
}
.checklist-remove {
  min-height: 32px;
  padding: 5px 10px;
  font-size: 12px;
}
.batch-modal {
  display: grid;
  gap: 16px;
}
.batch-filters {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  align-items: end;
}
.batch-filters .form-field {
  flex: 0 1 220px;
}
.batch-filters .form-field.grow {
  flex: 1 1 240px;
}
.batch-toolbar {
  display: flex;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
}
.batch-show-all {
  flex: 1 1 320px;
}
.batch-toolbar > button {
  flex: 0 0 auto;
  min-height: 40px;
}
.batch-options {
  padding: 0;
  border: 0;
  background: transparent;
}
.batch-room-list {
  display: grid;
  gap: 12px;
  max-height: 320px;
  overflow: auto;
  padding: 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
}
.batch-building {
  display: grid;
  gap: 8px;
}
.batch-building h3 {
  margin: 0;
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
}
.batch-floor {
  display: grid;
  gap: 4px;
  padding-left: 4px;
}
.batch-floor h4 {
  margin: 0;
  font-size: 12px;
  font-weight: 500;
  color: var(--text-muted);
}
.batch-floor ul {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  gap: 4px;
}
.batch-room-label {
  display: grid;
  grid-template-columns: 18px minmax(0, 1fr);
  align-items: start;
  gap: 8px;
  min-height: 0;
  padding: 8px 10px;
  border: 1px solid transparent;
  border-radius: var(--radius-sm);
  color: var(--text-primary);
  cursor: pointer;
  transition: background-color var(--dur-fast) ease, border-color var(--dur-fast) ease;
}
.batch-room-label:hover {
  background: var(--glass-hover);
}
.batch-room-label:focus-within {
  outline: 2px solid var(--accent);
  outline-offset: 1px;
}
.batch-room-label:has(input:checked) {
  border-color: var(--sem-blue-border);
  background: var(--sem-blue-bg);
}
.batch-room-label input[type='checkbox'] {
  width: 16px;
  height: 16px;
  min-height: 0;
  margin: 2px 0 0;
  accent-color: var(--accent);
}
.batch-room-copy {
  display: grid;
  gap: 4px;
  min-width: 0;
}
.batch-room-main {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 6px;
  min-width: 0;
  font-size: 12.5px;
  font-weight: 500;
}
.batch-room-main .mono {
  font-size: 11px;
  color: var(--text-secondary);
}
.batch-room-badge {
  justify-self: start;
}
.batch-summary {
  margin: 0;
  padding: 10px 12px;
  border: 1px solid var(--sem-blue-border);
  border-radius: var(--radius-sm);
  background: var(--sem-blue-bg);
  font-size: 12px;
  line-height: 1.45;
  color: var(--text-primary);
}
.batch-actions {
  position: sticky;
  bottom: 0;
  z-index: 2;
  margin-top: 0;
  padding: 12px 0 2px;
  border-top: 1px solid var(--divider-color);
  background: var(--glass-modal);
}
@media (max-width: 760px) {
  .checkpoint-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .mode-toggle {
    width: 100%;
  }
  .mode-toggle button {
    flex: 1;
  }
  .checklist-head > button {
    width: 100%;
    justify-content: center;
  }
  .checklist-remove {
    width: auto;
    margin-left: auto;
  }
  .batch-toolbar > button {
    width: 100%;
  }
}
@media (max-width: 640px) {
  .checkpoint-item {
    flex-wrap: wrap;
  }
  .checkpoint-side {
    width: 100%;
    justify-content: flex-start;
  }
}
</style>
