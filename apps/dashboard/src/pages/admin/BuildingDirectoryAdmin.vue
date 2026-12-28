<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { useRouter } from 'vue-router';
import { Building2, Plus, RefreshCw, Trash2 } from '@lucide/vue';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import LoadingState from '../../components/state/LoadingState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import * as admin from '../../api/admin';
import * as interior from '../../api/interior';
import { watchMessageToast } from '../../composables/useToast';
import { floorCode, roomCode } from '../../lib/codegen';

type Building = { id: string; code: string; name: string };

const router = useRouter();
const buildings = ref<Building[]>([]);
const buildingId = ref('');
const floors = ref<interior.Floor[]>([]);
const rooms = ref<Record<string, interior.Room[]>>({});
const loading = ref(true);
const busy = ref(false);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);

const newFloor = reactive({ floor_code: '', floor_number: 1, name: '' });
const newRoom = reactive<Record<string, { room_code: string; name: string }>>({});
const floorCodeTouched = ref(false);
const roomCodeTouched = reactive<Record<string, boolean>>({});
const editingFloor = ref<string | null>(null);
const floorDraft = reactive({
  code: '',
  name: '',
  verification_status: 'draft' as interior.VerificationStatus,
});
const editingRoom = ref<string | null>(null);
const roomDraft = reactive({
  code: '',
  name: '',
  verification_status: 'draft' as interior.VerificationStatus,
});

const selectedBuilding = computed(
  () => buildings.value.find((b) => b.id === buildingId.value) ?? null,
);

const totalRooms = computed(() =>
  floors.value.reduce((n, f) => n + (rooms.value[f.id]?.length ?? f.rooms_count ?? 0), 0),
);

const editingFloorRow = computed(() =>
  editingFloor.value ? floors.value.find((f) => f.id === editingFloor.value) ?? null : null,
);
const editingRoomRow = computed(() => {
  if (!editingRoom.value) return null;
  for (const list of Object.values(rooms.value)) {
    const found = list.find((r) => r.id === editingRoom.value);
    if (found) return found;
  }
  return null;
});

const confirmDeleteFloor = ref<interior.Floor | null>(null);
const confirmDeleteRoom = ref<interior.Room | null>(null);

function notify(text: string, isError = false) {
  message.value = text;
  messageError.value = isError;
}

function apiError(cause: any): string {
  const errors = cause?.response?.data?.errors;
  if (errors && typeof errors === 'object') {
    const first = Object.values(errors)[0];
    if (Array.isArray(first) && first.length > 0) return String(first[0]);
  }
  return cause?.response?.data?.message ?? 'Permintaan gagal.';
}

async function loadBuildings() {
  loading.value = true;
  error.value = null;
  try {
    buildings.value = await admin.list('/admin/buildings');
    if (buildings.value.length > 0) {
      await selectBuilding(buildings.value[0].id);
    }
  } catch {
    error.value = 'Tidak bisa memuat daftar gedung.';
  } finally {
    loading.value = false;
  }
}

async function selectBuilding(id: string) {
  const buildingChanged = buildingId.value !== id;
  buildingId.value = id;
  floors.value = [];
  rooms.value = {};
  editingFloor.value = null;
  editingRoom.value = null;
  if (buildingChanged) {
    newFloor.floor_code = '';
    newFloor.floor_number = 1;
    newFloor.name = '';
    floorCodeTouched.value = false;
    for (const key of Object.keys(newRoom)) delete newRoom[key];
    for (const key of Object.keys(roomCodeTouched)) delete roomCodeTouched[key];
  }
  try {
    const list = await interior.listFloors(id);
    for (const floor of list) {
      newRoom[floor.id] ??= { room_code: '', name: '' };
    }
    floors.value = list;
    await Promise.all(list.map((floor) => loadRooms(floor.id)));
    if (buildingChanged) {
      const maxFloor = list.reduce((max, floor) => Math.max(max, Number(floor.floor_number) || 0), 0);
      newFloor.floor_number = maxFloor + 1;
    }
    syncFloorCode();
    for (const floor of floors.value) syncRoomCode(floor.id);
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

async function loadRooms(floorId: string) {
  rooms.value[floorId] = await interior.listRooms(floorId);
  newRoom[floorId] ??= { room_code: '', name: '' };
}

function syncFloorCode(force = false) {
  if (!force && floorCodeTouched.value) return;
  newFloor.floor_code = floorCode(
    newFloor.floor_number,
    floors.value.map((floor) => floor.floor_code),
    30,
  );
}

function regenerateFloorCode() {
  floorCodeTouched.value = false;
  syncFloorCode();
}

function syncRoomCode(floorId: string, force = false) {
  if (!force && roomCodeTouched[floorId]) return;
  const draft = newRoom[floorId];
  if (!draft) return;
  const name = draft.name.trim();
  draft.room_code = name
    ? roomCode(name, (rooms.value[floorId] ?? []).map((room) => room.room_code), 40)
    : '';
}

function regenerateRoomCode(floorId: string) {
  roomCodeTouched[floorId] = false;
  syncRoomCode(floorId);
}

function regenerateFloorDraftCode() {
  const floor = editingFloorRow.value;
  if (!floor) return;
  const existing = floors.value
    .filter((item) => item.id !== floor.id)
    .map((item) => item.floor_code);
  floorDraft.code = floorCode(floor.floor_number, existing, 30);
}

function regenerateRoomDraftCode() {
  const room = editingRoomRow.value;
  if (!room) return;
  const existing = (rooms.value[room.floor_id] ?? [])
    .filter((item) => item.id !== room.id)
    .map((item) => item.room_code);
  roomDraft.code = roomCode(roomDraft.name.trim() || room.name, existing, 40);
}

watch(
  () => newFloor.floor_number,
  () => {
    if (floorCodeTouched.value) return;
    syncFloorCode();
  },
);

watch(
  () => floors.value.map((floor) => `${floor.id}:${newRoom[floor.id]?.name ?? ''}`).join('|'),
  () => {
    for (const floor of floors.value) {
      if (!roomCodeTouched[floor.id]) syncRoomCode(floor.id);
    }
  },
);

async function addFloor() {
  if (!buildingId.value) return;
  if (!newFloor.floor_code.trim()) syncFloorCode(true);
  const floorNumber = Number(newFloor.floor_number);
  if (floors.value.some((floor) => Number(floor.floor_number) === floorNumber)) {
    notify(`Nomor lantai ${floorNumber} sudah ada. Gunakan nomor berikutnya.`, true);
    newFloor.floor_number = floors.value.reduce((max, floor) => Math.max(max, Number(floor.floor_number) || 0), 0) + 1;
    if (!floorCodeTouched.value) syncFloorCode();
    return;
  }
  busy.value = true;
  try {
    await interior.createFloor(buildingId.value, {
      floor_code: newFloor.floor_code.trim(),
      floor_number: floorNumber,
      name: newFloor.name.trim(),
    });
    newFloor.floor_code = '';
    newFloor.name = '';
    newFloor.floor_number = floorNumber + 1;
    floorCodeTouched.value = false;
    await selectBuilding(buildingId.value);
    notify('Lantai ditambahkan.');
  } catch (cause) {
    notify(apiError(cause), true);
  } finally {
    busy.value = false;
  }
}

function startFloorEdit(floor: interior.Floor) {
  editingFloor.value = floor.id;
  floorDraft.code = floor.floor_code;
  floorDraft.name = floor.name;
  floorDraft.verification_status = floor.verification_status;
}

async function saveFloor(floor: interior.Floor) {
  if (!floorDraft.code.trim()) regenerateFloorDraftCode();
  try {
    await interior.updateFloor(floor.id, {
      floor_code: floorDraft.code.trim(),
      name: floorDraft.name.trim(),
      verification_status: floorDraft.verification_status,
    });
    editingFloor.value = null;
    await selectBuilding(buildingId.value);
    notify('Lantai diperbarui.');
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

function removeFloor(floor: interior.Floor) {
  confirmDeleteFloor.value = floor;
}

async function doRemoveFloor() {
  const floor = confirmDeleteFloor.value;
  if (!floor) return;
  try {
    await interior.deleteFloor(floor.id);
    confirmDeleteFloor.value = null;
    await selectBuilding(buildingId.value);
    notify('Lantai dihapus.');
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

async function addRoom(floorId: string) {
  const draft = newRoom[floorId];
  if (!draft) return;
  if (!draft.room_code.trim()) syncRoomCode(floorId, true);
  try {
    await interior.createRoom(floorId, {
      room_code: draft.room_code.trim(),
      name: draft.name.trim(),
    });
    draft.room_code = '';
    draft.name = '';
    roomCodeTouched[floorId] = false;
    await loadRooms(floorId);
    notify('Ruangan ditambahkan.');
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

function startRoomEdit(room: interior.Room) {
  editingRoom.value = room.id;
  roomDraft.code = room.room_code;
  roomDraft.name = room.name;
  roomDraft.verification_status = room.verification_status;
}

async function saveRoom(room: interior.Room) {
  if (!roomDraft.code.trim()) regenerateRoomDraftCode();
  try {
    await interior.updateRoom(room.id, {
      room_code: roomDraft.code.trim(),
      name: roomDraft.name.trim(),
      verification_status: roomDraft.verification_status,
    });
    editingRoom.value = null;
    await loadRooms(room.floor_id);
    notify('Ruangan diperbarui.');
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

function removeRoom(room: interior.Room) {
  confirmDeleteRoom.value = room;
}

async function doRemoveRoom() {
  const room = confirmDeleteRoom.value;
  if (!room) return;
  try {
    await interior.deleteRoom(room.id);
    confirmDeleteRoom.value = null;
    await loadRooms(room.floor_id);
    notify('Ruangan dihapus.');
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

function statusLabel(status: interior.VerificationStatus): string {
  return status === 'verified'
    ? 'Terverifikasi'
    : status === 'needs_verification'
      ? 'Perlu verifikasi'
      : 'Draf';
}

function statusClass(status: interior.VerificationStatus): string {
  return status === 'verified'
    ? 'badge-green'
    : status === 'needs_verification'
      ? 'badge-amber'
      : 'badge-neutral';
}

onMounted(loadBuildings);
</script>

<template>
  <main>
    <PageTopbar
      title="Direktori"
      subtitle="Lantai dan ruangan per gedung"
    >
      <template #actions>
        <button type="button" class="secondary" :disabled="loading" @click="loadBuildings">
          <RefreshCw class="icon-xs" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="status" :class="['notice', messageError ? 'error' : 'success']">
      {{ message }}
    </p>

    <LoadingState v-if="loading && !buildings.length" />
    <ErrorState v-else-if="error" :message="error" @retry="loadBuildings" />

    <template v-else>
      <section class="directory-stats" aria-label="Ringkasan direktori">
        <div class="stat-card card">
          <span class="stat-value">{{ buildings.length }}</span>
          <span class="stat-label">Gedung</span>
        </div>
        <div class="stat-card card">
          <span class="stat-value">{{ floors.length }}</span>
          <span class="stat-label">Lantai terpilih</span>
        </div>
        <div class="stat-card card">
          <span class="stat-value">{{ totalRooms }}</span>
          <span class="stat-label">Ruangan terpilih</span>
        </div>
      </section>

      <div class="card filter-bar building-picker">
        <label class="filter-field grow">
          Gedung
          <select :value="buildingId" class="status-select" aria-label="Pilih gedung" @change="selectBuilding(($event.target as HTMLSelectElement).value)">
            <option v-for="building in buildings" :key="building.id" :value="building.id">
              {{ building.code }} · {{ building.name }}
            </option>
          </select>
        </label>
        <p v-if="selectedBuilding" class="meta picker-meta">
          {{ selectedBuilding.code }} · {{ floors.length }} lantai · {{ totalRooms }} ruangan
        </p>
      </div>

      <EmptyState
        v-if="!selectedBuilding"
        title="Belum ada gedung"
        message="Tambahkan gedung terlebih dahulu di menu Gedung."
      />

      <template v-else>
        <section class="card">
          <h2><Building2 class="icon-sm" aria-hidden="true" /> {{ selectedBuilding.name }}</h2>
          <p class="muted">{{ floors.length }} lantai · {{ totalRooms }} ruangan</p>

          <form class="add-form" @submit.prevent="addFloor">
            <div class="form-section-head">
              <h3>Tambah lantai</h3>
              <p class="form-section-help">Lantai baru langsung tersimpan di gedung ini. Kode lantai mengikuti nomor lantai.</p>
            </div>
            <div class="form-grid-3">
              <div class="form-field">
                <label for="new-floor-code">Kode lantai</label>
                <div class="code-input-row">
                  <input
                    id="new-floor-code"
                    v-model="newFloor.floor_code"
                    maxlength="30"
                    placeholder="L1"
                    @input="floorCodeTouched = true"
                  />
                  <button
                    type="button"
                    class="secondary code-regen"
                    title="Buat ulang kode"
                    aria-label="Buat ulang kode"
                    @click="regenerateFloorCode"
                  >
                    <RefreshCw class="icon-xs" aria-hidden="true" />
                  </button>
                </div>
                <span class="field-help">Terisi otomatis dari nomor lantai; bisa diubah manual</span>
              </div>
              <label class="form-field">
                Nomor lantai
                <input v-model.number="newFloor.floor_number" type="number" required />
              </label>
              <label class="form-field">
                Nama lantai
                <input v-model="newFloor.name" required maxlength="120" placeholder="Contoh: Lantai 1" />
              </label>
            </div>
            <div class="actions">
              <button type="submit" class="primary" :disabled="busy">
                <Plus class="icon-xs" aria-hidden="true" /> Tambah lantai
              </button>
            </div>
          </form>
        </section>

        <EmptyState
          v-if="floors.length === 0"
          title="Belum ada lantai"
          message="Tambahkan lantai pertama untuk gedung ini."
        />

        <section v-for="floor in floors" :key="floor.id" class="card floor-card">
          <div class="floor-head">
            <div class="floor-title">
              <span class="floor-order mono">{{ floor.floor_number }}</span>
              <div class="floor-names">
                <strong>{{ floor.name }}</strong>
                <span class="meta mono">{{ floor.floor_code }} · lantai {{ floor.floor_number }} · {{ (rooms[floor.id] ?? []).length }} ruangan</span>
              </div>
              <span :class="['badge', statusClass(floor.verification_status)]">
                {{ statusLabel(floor.verification_status) }}
              </span>
            </div>
            <div class="floor-actions">
              <button type="button" class="secondary" @click="router.push(`/admin/directory/${floor.id}`)">Denah</button>
              <button type="button" class="secondary" @click="startFloorEdit(floor)">Ubah</button>
              <button
                type="button"
                class="secondary ghost-danger"
                title="Hapus lantai"
                :aria-label="`Hapus lantai ${floor.name}`"
                @click="removeFloor(floor)"
              >
                <Trash2 class="icon-xs" aria-hidden="true" /> Hapus
              </button>
            </div>
          </div>

          <div class="room-list">
            <div v-for="room in rooms[floor.id] ?? []" :key="room.id" class="room-item">
              <span class="mono room-code">{{ room.room_code }}</span>
              <span class="room-name">
                {{ room.name }}
                <span v-if="room.is_restricted" class="badge badge-amber">Terbatas</span>
              </span>
              <span :class="['badge', statusClass(room.verification_status)]">
                {{ statusLabel(room.verification_status) }}
              </span>
              <span class="room-actions">
                <button type="button" class="secondary" @click="startRoomEdit(room)">Ubah</button>
                <button
                  type="button"
                  class="secondary ghost-danger"
                  title="Hapus ruangan"
                  :aria-label="`Hapus ruangan ${room.name}`"
                  @click="removeRoom(room)"
                >
                  <Trash2 class="icon-xs" aria-hidden="true" /> Hapus
                </button>
              </span>
            </div>
            <p v-if="!(rooms[floor.id] ?? []).length" class="meta room-empty">Belum ada ruangan di lantai ini.</p>
          </div>

          <form class="add-room-form" @submit.prevent="addRoom(floor.id)">
            <div class="add-room-head">
              <span class="add-room-title">Tambah ruangan</span>
              <span class="field-help">Ruangan baru langsung masuk ke lantai ini</span>
            </div>
            <div class="add-room-fields">
              <div class="form-field">
                <label :for="`room-code-${floor.id}`">Kode ruang</label>
                <div class="code-input-row">
                  <input
                    :id="`room-code-${floor.id}`"
                    v-model="newRoom[floor.id].room_code"
                    maxlength="40"
                    placeholder="Kode ruang"
                    @input="roomCodeTouched[floor.id] = true"
                  />
                  <button
                    type="button"
                    class="secondary code-regen"
                    title="Buat ulang kode"
                    aria-label="Buat ulang kode"
                    @click="regenerateRoomCode(floor.id)"
                  >
                    <RefreshCw class="icon-xs" aria-hidden="true" />
                  </button>
                </div>
              </div>
              <label class="form-field grow">
                Nama ruang
                <input v-model="newRoom[floor.id].name" required maxlength="150" placeholder="Nama ruang" />
              </label>
              <button type="submit" class="primary add-room-btn">
                <Plus class="icon-xs" aria-hidden="true" /> Tambah ruangan
              </button>
            </div>
          </form>
        </section>
      </template>

      <ModalDialog
        :open="editingFloor !== null"
        :title="editingFloorRow ? `Edit lantai · ${editingFloorRow.name}` : 'Edit lantai'"
        subtitle="Perbarui identitas lantai dan status verifikasinya."
        size="lg"
        @update:open="(open: boolean) => { if (!open) editingFloor = null; }"
      >
        <form v-if="editingFloorRow" class="modal-form directory-modal-form" @submit.prevent="saveFloor(editingFloorRow)">
          <section class="form-section" aria-labelledby="floor-edit-identity">
            <div class="form-section-head">
              <h3 id="floor-edit-identity">Identitas lantai</h3>
              <p class="form-section-help">Kode dan nama yang tampil di direktori serta pilihan ruangan.</p>
            </div>
            <div class="form-grid-2">
              <div class="form-field">
                <label for="floor-edit-code">Kode lantai</label>
                <div class="code-input-row">
                  <input id="floor-edit-code" v-model="floorDraft.code" maxlength="30" />
                  <button
                    type="button"
                    class="secondary code-regen"
                    title="Buat ulang kode"
                    aria-label="Buat ulang kode"
                    @click="regenerateFloorDraftCode"
                  >
                    <RefreshCw class="icon-xs" aria-hidden="true" />
                  </button>
                </div>
                <span class="field-help">Bisa diubah manual; tombol buat ulang mengisi kode otomatis</span>
              </div>
              <label class="form-field">
                Nama lantai
                <input v-model="floorDraft.name" maxlength="120" placeholder="Contoh: Lantai 1" />
              </label>
            </div>
            <label class="form-field">
              Status verifikasi
              <select v-model="floorDraft.verification_status">
                <option value="draft">Draf</option>
                <option value="needs_verification">Perlu verifikasi</option>
                <option value="verified">Terverifikasi</option>
              </select>
              <span class="field-help">Draf belum diperiksa, perlu verifikasi ditandai untuk dicek, terverifikasi sudah sesuai lapangan</span>
            </label>
          </section>
          <div class="actions">
            <button type="button" class="secondary" @click="editingFloor = null">Batal</button>
            <button type="submit" class="primary">Simpan</button>
          </div>
        </form>
      </ModalDialog>

      <ModalDialog
        :open="editingRoom !== null"
        :title="editingRoomRow ? `Edit ruangan · ${editingRoomRow.name}` : 'Edit ruangan'"
        subtitle="Perbarui identitas ruangan dan status verifikasinya."
        size="lg"
        @update:open="(open: boolean) => { if (!open) editingRoom = null; }"
      >
        <form v-if="editingRoomRow" class="modal-form directory-modal-form" @submit.prevent="saveRoom(editingRoomRow)">
          <section class="form-section" aria-labelledby="room-edit-identity">
            <div class="form-section-head">
              <h3 id="room-edit-identity">Identitas ruangan</h3>
              <p class="form-section-help">Kode dan nama yang tampil di direktori serta pilihan checkpoint.</p>
            </div>
            <div class="form-grid-2">
              <div class="form-field">
                <label for="room-edit-code">Kode ruangan</label>
                <div class="code-input-row">
                  <input id="room-edit-code" v-model="roomDraft.code" maxlength="40" />
                  <button
                    type="button"
                    class="secondary code-regen"
                    title="Buat ulang kode"
                    aria-label="Buat ulang kode"
                    @click="regenerateRoomDraftCode"
                  >
                    <RefreshCw class="icon-xs" aria-hidden="true" />
                  </button>
                </div>
                <span class="field-help">Bisa diubah manual; tombol buat ulang mengisi kode otomatis</span>
              </div>
              <label class="form-field">
                Nama ruangan
                <input v-model="roomDraft.name" maxlength="150" placeholder="Contoh: Lobby Utama" />
              </label>
            </div>
            <label class="form-field">
              Status verifikasi
              <select v-model="roomDraft.verification_status">
                <option value="draft">Draf</option>
                <option value="needs_verification">Perlu verifikasi</option>
                <option value="verified">Terverifikasi</option>
              </select>
              <span class="field-help">Draf belum diperiksa, perlu verifikasi ditandai untuk dicek, terverifikasi sudah sesuai lapangan</span>
            </label>
          </section>
          <div class="actions">
            <button type="button" class="secondary" @click="editingRoom = null">Batal</button>
            <button type="submit" class="primary">Simpan</button>
          </div>
        </form>
      </ModalDialog>

      <ConfirmDialog
        :open="!!confirmDeleteFloor"
        title="Hapus lantai"
        :message="`Lantai ${confirmDeleteFloor?.name ?? ''} (${confirmDeleteFloor?.floor_code ?? ''}) akan dihapus permanen beserta ruangannya. Tindakan ini tercatat di audit log.`"
        danger
        confirm-label="Hapus permanen"
        :confirm-disabled="busy"
        @update:open="(open: boolean) => { if (!open) confirmDeleteFloor = null; }"
        @confirm="doRemoveFloor"
      />
      <ConfirmDialog
        :open="!!confirmDeleteRoom"
        title="Hapus ruangan"
        :message="`Ruangan ${confirmDeleteRoom?.name ?? ''} (${confirmDeleteRoom?.room_code ?? ''}) akan dihapus permanen. Tindakan ini tercatat di audit log.`"
        danger
        confirm-label="Hapus permanen"
        :confirm-disabled="busy"
        @update:open="(open: boolean) => { if (!open) confirmDeleteRoom = null; }"
        @confirm="doRemoveRoom"
      />
    </template>
  </main>
</template>

<style scoped>
.muted { color: var(--text-muted); font-size: 12px; }
.card h2 { display: flex; align-items: center; gap: 8px; }
.directory-stats {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.filter-field.grow {
  flex: 1 1 280px;
  max-width: 420px;
}
.picker-meta {
  margin-left: auto;
  padding-bottom: 8px;
}
.add-form {
  display: grid;
  grid-template-columns: 1fr;
  gap: 12px;
  margin-top: 16px;
  padding-top: 16px;
  border-top: 1px solid var(--divider-color);
}
.add-form .actions {
  margin-top: 0;
}
.form-grid-3 {
  display: grid;
  grid-template-columns: 160px 140px minmax(0, 1fr);
  gap: 12px;
  align-items: start;
}
.form-grid-3 > * {
  min-width: 0;
}
.add-form input:not([type='checkbox']):not([type='radio']),
.add-room-form input:not([type='checkbox']):not([type='radio']),
.directory-modal-form input:not([type='checkbox']):not([type='radio']),
.directory-modal-form select,
.directory-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
.floor-card {
  display: grid;
  gap: 12px;
  margin-bottom: 12px;
}
.floor-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
}
.floor-title {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 0;
  flex-wrap: wrap;
}
.floor-order {
  flex: 0 0 auto;
  width: 32px;
  height: 32px;
  border-radius: var(--radius-sm);
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
}
.floor-names {
  display: grid;
  min-width: 0;
}
.floor-actions {
  display: flex;
  gap: 6px;
  align-items: center;
  flex-wrap: wrap;
  margin-left: auto;
}
.ghost-danger {
  color: var(--sem-red);
  border-color: var(--sem-red-border);
  background: transparent;
}
.ghost-danger:hover:not(:disabled) {
  background: var(--sem-red-bg);
  border-color: var(--sem-red);
  color: var(--sem-red);
}
.room-list {
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
  overflow: hidden;
}
.room-item {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 10px 12px;
  border-bottom: 1px solid var(--glass-border-color);
  flex-wrap: wrap;
}
.room-item:last-child {
  border-bottom: 0;
}
.room-code {
  min-width: 92px;
  font-size: 12px;
  font-weight: 500;
  color: var(--text-secondary);
}
.room-name {
  flex: 1;
  min-width: 0;
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}
.room-actions {
  display: flex;
  gap: 6px;
  align-items: center;
  justify-content: flex-end;
  flex-wrap: wrap;
  margin-left: auto;
}
.room-empty {
  margin: 0;
  padding: 12px;
}
.add-room-form {
  display: grid;
  gap: 12px;
  padding-top: 12px;
  border-top: 1px solid var(--divider-color);
}
.add-room-head {
  display: flex;
  align-items: baseline;
  gap: 8px;
  flex-wrap: wrap;
}
.add-room-title {
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
}
.add-room-fields {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  align-items: end;
}
.add-room-fields .form-field {
  flex: 1 1 180px;
}
.add-room-fields .form-field.grow {
  flex: 1 1 260px;
}
.add-room-btn {
  flex-shrink: 0;
}
.directory-modal-form {
  grid-template-columns: 1fr;
  gap: 16px;
}
@media (max-width: 760px) {
  .form-grid-3 {
    grid-template-columns: 1fr;
  }
}
@media (max-width: 640px) {
  .floor-actions,
  .room-actions {
    width: 100%;
    margin-left: 0;
    justify-content: flex-start;
  }
  .room-item {
    align-items: flex-start;
  }
  .room-code {
    min-width: 72px;
  }
  .add-room-fields .form-field,
  .add-room-fields .form-field.grow,
  .add-room-btn {
    flex: 1 1 100%;
    width: 100%;
  }
  .add-room-btn {
    justify-content: center;
  }
  .picker-meta {
    margin-left: 0;
    padding-bottom: 0;
  }
}
</style>
