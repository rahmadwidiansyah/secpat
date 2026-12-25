<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { ArrowLeft, Eraser } from '@lucide/vue';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import LoadingState from '../../components/state/LoadingState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import FloorPlan2D from '../../components/map/FloorPlan2D.vue';
import * as interior from '../../api/interior';
import { TVRI_BUILDINGS } from '../../features/map/siteLayout';
import { watchMessageToast } from '../../composables/useToast';

const route = useRoute();
const router = useRouter();
const floorId = computed(() => String(route.params.floorId ?? ''));

const floor = ref<(interior.Floor & { building: { id: string; name: string; code: string }; rooms_count: number }) | null>(null);
const rooms = ref<interior.Room[]>([]);
const selectedRoomId = ref<string | null>(null);
const loading = ref(true);
const saving = ref(false);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);

const selectedRoom = computed(
  () => rooms.value.find((room) => room.id === selectedRoomId.value) ?? null,
);
const placedCount = computed(
  () => rooms.value.filter((room) => (room.boundary?.length ?? 0) >= 3).length,
);
const buildingPlan = computed(() => {
  const code = floor.value?.building.code ?? '';
  const designId = code.startsWith('TVRI-') ? code.slice(5) : code;
  const design = TVRI_BUILDINGS.find((b) => b.id === designId);
  if (!design) return null;
  // Layout units are ~0.45 m; the plan viewer works in metres.
  return {
    name: design.name,
    width: design.w * 0.45,
    depth: design.d * 0.45,
  };
});

const planRooms = computed(() =>
  rooms.value.map((room) => ({
    id: room.id,
    room_code: room.room_code,
    name: room.name,
    boundary: room.boundary,
  })),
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

async function load() {
  loading.value = true;
  error.value = null;
  try {
    floor.value = await interior.getFloor(floorId.value);
    rooms.value = await interior.listRooms(floorId.value);
    if (!selectedRoomId.value && rooms.value.length > 0) {
      selectedRoomId.value = rooms.value[0].id;
    }
  } catch {
    error.value = 'Tidak bisa memuat denah lantai.';
  } finally {
    loading.value = false;
  }
}

async function saveBoundary(payload: {
  roomId: string;
  boundary: interior.PlanPoint[];
  center: interior.PlanPoint;
}) {
  saving.value = true;
  try {
    const updated = await interior.updateRoom(payload.roomId, {
      boundary: payload.boundary,
      center_x: payload.center.x,
      center_y: payload.center.y,
    });
    rooms.value = rooms.value.map((room) => (room.id === updated.id ? updated : room));
    selectedRoomId.value = updated.id;
    notify(`Batas ${updated.room_code} disimpan.`);
  } catch (cause) {
    notify(apiError(cause), true);
  } finally {
    saving.value = false;
  }
}

async function clearBoundary() {
  const room = selectedRoom.value;
  if (!room) return;
  if (!window.confirm(`Hapus denah ${room.name}?`)) return;
  saving.value = true;
  try {
    const updated = await interior.updateRoom(room.id, {
      boundary: null,
      center_x: null,
      center_y: null,
    });
    rooms.value = rooms.value.map((r) => (r.id === updated.id ? updated : r));
    notify(`Denah ${updated.room_code} dihapus.`);
  } catch (cause) {
    notify(apiError(cause), true);
  } finally {
    saving.value = false;
  }
}

function back() {
  router.push('/admin/directory');
}

onMounted(load);
</script>

<template>
  <main>
    <PageTopbar
      title="Denah Lantai"
      :subtitle="floor ? `${floor.building.name} · ${floor.name}` : 'Memuat…'"
    >
      <template #actions>
        <button type="button" class="secondary" @click="back">
          <ArrowLeft class="icon-xs" aria-hidden="true" /> Direktori
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="status" :class="['notice', messageError ? 'error' : 'success']">
      {{ message }}
    </p>

    <LoadingState v-if="loading && !floor" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />

    <template v-else-if="floor">
      <div class="plan-layout">
        <section class="card plan-main">
          <div class="plan-head">
            <div>
              <strong>{{ floor.name }}</strong>
              <span class="muted"> · {{ placedCount }}/{{ rooms.length }} ruangan berdenah</span>
            </div>
            <span v-if="saving" class="badge badge-amber">Menyimpan…</span>
          </div>

          <FloorPlan2D
            :rooms="planRooms"
            :selected-room-id="selectedRoomId"
            :building="buildingPlan"
            @select="selectedRoomId = $event"
            @draw="saveBoundary"
          />
        </section>

        <aside class="card plan-side">
          <h2>Ruangan</h2>
          <ul class="room-list">
            <li v-for="room in rooms" :key="room.id">
              <button
                type="button"
                :class="{ selected: room.id === selectedRoomId }"
                @click="selectedRoomId = room.id"
              >
                <span class="room-code">{{ room.room_code }}</span>
                <span class="room-name">{{ room.name }}</span>
                <span
                  :class="['badge', (room.boundary?.length ?? 0) >= 3 ? 'badge-green' : 'badge-neutral']"
                >
                  {{ (room.boundary?.length ?? 0) >= 3 ? 'Ada denah' : 'Belum' }}
                </span>
              </button>
            </li>
          </ul>

          <div v-if="selectedRoom" class="room-detail">
            <h3>{{ selectedRoom.name }}</h3>
            <p class="muted">{{ selectedRoom.room_code }} · {{ selectedRoom.room_type ?? 'tanpa tipe' }}</p>
            <dl>
              <div><dt>Status</dt><dd>{{ selectedRoom.verification_status }}</dd></div>
              <div><dt>Titik pusat</dt><dd>{{ selectedRoom.center_x ?? '-' }}, {{ selectedRoom.center_y ?? '-' }}</dd></div>
              <div><dt>Luas</dt><dd>{{ selectedRoom.area_m2 ?? '-' }} m²</dd></div>
            </dl>
            <button
              v-if="(selectedRoom.boundary?.length ?? 0) >= 3"
              type="button"
              class="secondary ghost-danger"
              :disabled="saving"
              @click="clearBoundary"
            >
              <Eraser class="icon-xs" aria-hidden="true" /> Hapus denah
            </button>
          </div>
        </aside>
      </div>
    </template>
  </main>
</template>

<style scoped>
.plan-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 290px;
  gap: 12px;
}
.plan-main { min-width: 0; }
.plan-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 10px;
  margin-bottom: 8px;
}
.muted { color: var(--text-muted); font-size: 12px; }
.plan-side { max-height: 720px; overflow: auto; }
.room-list { list-style: none; margin: 8px 0; padding: 0; display: grid; gap: 3px; }
.room-list button {
  width: 100%;
  display: grid;
  grid-template-columns: 44px minmax(0, 1fr) auto;
  align-items: center;
  gap: 6px;
  padding: 6px 7px;
  border-radius: 8px;
  border: 1px solid transparent;
  background: transparent;
  color: var(--text-primary);
  cursor: pointer;
  text-align: left;
}
.room-list button:hover { background: var(--glass-hover); }
.room-list button.selected {
  background: var(--sem-blue-bg);
  border-color: var(--sem-blue-border);
}
.room-code { font-family: ui-monospace, monospace; font-size: 11px; color: var(--text-muted); }
.room-name { font-size: 12px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.room-detail { border-top: 1px solid var(--divider-color); padding-top: 10px; }
.room-detail h3 { margin: 0 0 2px; font-size: 13.5px; }
.room-detail dl { margin: 8px 0; display: grid; gap: 4px; }
.room-detail dl div { display: flex; justify-content: space-between; font-size: 11.5px; }
.room-detail dt { color: var(--text-muted); }
.room-detail dd { margin: 0; }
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
@media (max-width: 960px) {
  .plan-layout { grid-template-columns: 1fr; }
  .plan-side { max-height: none; }
}
</style>
