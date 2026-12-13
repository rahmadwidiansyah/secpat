<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue';
import { useRouter } from 'vue-router';
import { Building2, Plus, RefreshCw, Trash2 } from '@lucide/vue';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import LoadingState from '../../components/state/LoadingState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import * as admin from '../../api/admin';
import * as interior from '../../api/interior';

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

const newFloor = reactive({ floor_code: '', floor_number: 1, name: '' });
const newRoom = reactive<Record<string, { room_code: string; name: string }>>({});
const editingFloor = ref<string | null>(null);
const floorDraft = reactive({ name: '', verification_status: 'draft' as interior.VerificationStatus });
const editingRoom = ref<string | null>(null);
const roomDraft = reactive({ name: '', verification_status: 'draft' as interior.VerificationStatus });

const selectedBuilding = computed(
  () => buildings.value.find((b) => b.id === buildingId.value) ?? null,
);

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
  buildingId.value = id;
  floors.value = [];
  rooms.value = {};
  editingFloor.value = null;
  editingRoom.value = null;
  try {
    const list = await interior.listFloors(id);
    for (const floor of list) {
      newRoom[floor.id] ??= { room_code: '', name: '' };
    }
    floors.value = list;
    await Promise.all(list.map((floor) => loadRooms(floor.id)));
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

async function loadRooms(floorId: string) {
  rooms.value[floorId] = await interior.listRooms(floorId);
  newRoom[floorId] ??= { room_code: '', name: '' };
}

async function addFloor() {
  if (!buildingId.value) return;
  busy.value = true;
  try {
    await interior.createFloor(buildingId.value, {
      floor_code: newFloor.floor_code.trim(),
      floor_number: Number(newFloor.floor_number),
      name: newFloor.name.trim(),
    });
    newFloor.floor_code = '';
    newFloor.name = '';
    newFloor.floor_number += 1;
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
  floorDraft.name = floor.name;
  floorDraft.verification_status = floor.verification_status;
}

async function saveFloor(floor: interior.Floor) {
  try {
    await interior.updateFloor(floor.id, {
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

async function removeFloor(floor: interior.Floor) {
  if (!window.confirm(`Hapus ${floor.name}?`)) return;
  try {
    await interior.deleteFloor(floor.id);
    await selectBuilding(buildingId.value);
    notify('Lantai dihapus.');
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

async function addRoom(floorId: string) {
  const draft = newRoom[floorId];
  if (!draft) return;
  try {
    await interior.createRoom(floorId, {
      room_code: draft.room_code.trim(),
      name: draft.name.trim(),
    });
    draft.room_code = '';
    draft.name = '';
    await loadRooms(floorId);
    notify('Ruangan ditambahkan.');
  } catch (cause) {
    notify(apiError(cause), true);
  }
}

function startRoomEdit(room: interior.Room) {
  editingRoom.value = room.id;
  roomDraft.name = room.name;
  roomDraft.verification_status = room.verification_status;
}

async function saveRoom(room: interior.Room) {
  try {
    await interior.updateRoom(room.id, {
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

async function removeRoom(room: interior.Room) {
  if (!window.confirm(`Hapus ${room.name}?`)) return;
  try {
    await interior.deleteRoom(room.id);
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
      : 'Draft';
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
      title="Direktori Gedung"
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

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="loadBuildings" />

    <template v-else>
      <div class="filters">
        <label>
          Gedung
          <select :value="buildingId" @change="selectBuilding(($event.target as HTMLSelectElement).value)">
            <option v-for="building in buildings" :key="building.id" :value="building.id">
              {{ building.code }} · {{ building.name }}
            </option>
          </select>
        </label>
      </div>

      <EmptyState
        v-if="!selectedBuilding"
        title="Belum ada gedung"
        message="Tambahkan gedung terlebih dahulu di menu Gedung."
      />

      <template v-else>
        <section class="card">
          <h2><Building2 class="icon-sm" aria-hidden="true" /> {{ selectedBuilding.name }}</h2>
          <p class="muted">{{ floors.length }} lantai · {{ floors.reduce((n, f) => n + (f.rooms_count ?? 0), 0) }} ruangan</p>

          <form class="inline-form" @submit.prevent="addFloor">
            <input v-model="newFloor.floor_code" required maxlength="30" placeholder="Kode lantai (L1)" />
            <input v-model.number="newFloor.floor_number" type="number" required placeholder="Nomor" />
            <input v-model="newFloor.name" required maxlength="120" placeholder="Nama lantai" />
            <button type="submit" class="primary" :disabled="busy">
              <Plus class="icon-xs" aria-hidden="true" /> Lantai
            </button>
          </form>
        </section>

        <EmptyState
          v-if="floors.length === 0"
          title="Belum ada lantai"
          message="Tambahkan lantai pertama untuk gedung ini."
        />

        <section v-for="floor in floors" :key="floor.id" class="card floor-card">
          <div class="floor-head">
            <div>
              <strong>{{ floor.name }}</strong>
              <span class="muted"> · {{ floor.floor_code }} · lantai {{ floor.floor_number }}</span>
              <span :class="['badge', statusClass(floor.verification_status)]">
                {{ statusLabel(floor.verification_status) }}
              </span>
            </div>
            <div class="floor-actions">
              <button type="button" class="secondary" @click="router.push(`/admin/directory/${floor.id}`)">Denah</button>
              <button type="button" class="secondary" @click="startFloorEdit(floor)">Ubah</button>
              <button type="button" class="secondary ghost-danger" @click="removeFloor(floor)">
                <Trash2 class="icon-xs" aria-hidden="true" />
              </button>
            </div>
          </div>

          <div v-if="editingFloor === floor.id" class="inline-form">
            <input v-model="floorDraft.name" maxlength="120" placeholder="Nama lantai" />
            <select v-model="floorDraft.verification_status">
              <option value="draft">Draft</option>
              <option value="needs_verification">Perlu verifikasi</option>
              <option value="verified">Terverifikasi</option>
            </select>
            <button type="button" class="primary" @click="saveFloor(floor)">Simpan</button>
            <button type="button" class="secondary" @click="editingFloor = null">Batal</button>
          </div>

          <div class="table-wrap">
            <table>
              <thead>
                <tr><th>Kode</th><th>Nama ruangan</th><th>Status</th><th>Aksi</th></tr>
              </thead>
              <tbody>
                <tr v-for="room in rooms[floor.id] ?? []" :key="room.id">
                  <td class="mono">{{ room.room_code }}</td>
                  <td>
                    <template v-if="editingRoom === room.id">
                      <input v-model="roomDraft.name" maxlength="150" />
                      <select v-model="roomDraft.verification_status">
                        <option value="draft">Draft</option>
                        <option value="needs_verification">Perlu verifikasi</option>
                        <option value="verified">Terverifikasi</option>
                      </select>
                    </template>
                    <template v-else>
                      {{ room.name }}
                      <span v-if="room.is_restricted" class="badge badge-amber">Terbatas</span>
                    </template>
                  </td>
                  <td>
                    <span :class="['badge', statusClass(room.verification_status)]">
                      {{ statusLabel(room.verification_status) }}
                    </span>
                  </td>
                  <td class="row-actions">
                    <button
                      v-if="editingRoom !== room.id"
                      type="button"
                      class="secondary"
                      @click="startRoomEdit(room)"
                    >Ubah</button>
                    <button v-else type="button" class="primary" @click="saveRoom(room)">Simpan</button>
                    <button v-if="editingRoom === room.id" type="button" class="secondary" @click="editingRoom = null">Batal</button>
                    <button type="button" class="secondary ghost-danger" @click="removeRoom(room)">
                      <Trash2 class="icon-xs" aria-hidden="true" />
                    </button>
                  </td>
                </tr>
                <tr v-if="(rooms[floor.id] ?? []).length === 0">
                  <td colspan="4" class="muted">Belum ada ruangan di lantai ini.</td>
                </tr>
              </tbody>
            </table>
          </div>

          <form class="inline-form" @submit.prevent="addRoom(floor.id)">
            <input v-model="newRoom[floor.id].room_code" required maxlength="40" placeholder="Kode ruang" />
            <input v-model="newRoom[floor.id].name" required maxlength="150" placeholder="Nama ruang" />
            <button type="submit" class="primary">
              <Plus class="icon-xs" aria-hidden="true" /> Ruangan
            </button>
          </form>
        </section>
      </template>
    </template>
  </main>
</template>

<style scoped>
.muted { color: var(--text-muted); font-size: 12px; }
.inline-form {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: center;
  margin-top: 10px;
}
.inline-form input { min-width: 140px; flex: 1; }
.floor-card { margin-bottom: 10px; }
.floor-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
  margin-bottom: 8px;
}
.floor-actions, .row-actions { display: flex; gap: 6px; align-items: center; }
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
.card h2 { display: flex; align-items: center; gap: 8px; }
</style>
