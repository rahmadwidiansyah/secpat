<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { Plus, Trash2 } from '@lucide/vue';
import * as admin from '../../api/admin';
import { roomsForZone } from '../../lib/roomScope';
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
  gps_radius_m: 50,
  gps_required: false,
  requires_photo: false,
  selfie_eligible: false,
  is_active: true,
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

const selectedZone = computed(() => zones.value.find((zone) => zone.id === form.value.zone_id) ?? null);
const roomOptions = computed(() => roomsForZone(rooms.value, selectedZone.value, form.value.room_id || null));

function onZoneChange() {
  const allowed = roomsForZone(rooms.value, selectedZone.value);
  if (form.value.room_id && !allowed.some((room) => room.id === form.value.room_id)) {
    form.value.room_id = '';
  }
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
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada checkpoint." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Kode</th>
            <th>Nama</th>
            <th>Zona</th>
            <th>Ruangan</th>
            <th>Foto wajib</th>
            <th>Selfie</th>
            <th>Status</th>
            <th>Aksi</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="row in rows" :key="row.id">
            <td class="mono">{{ row.code }}</td>
            <td><strong>{{ row.name }}</strong></td>
            <td>{{ row.zone?.name ?? zones.find(z => z.id === row.zone_id)?.name ?? row.zone_id }}</td>
            <td>{{ row.room?.name ?? rooms.find(r => r.id === row.room_id)?.name ?? '–' }}</td>
            <td>
              <span class="badge" :class="row.requires_photo ? 'badge-blue' : 'badge-neutral'">
                {{ row.requires_photo ? 'Ya' : 'Tidak' }}
              </span>
            </td>
            <td>
              <span class="badge" :class="row.selfie_eligible ? 'badge-amber' : 'badge-neutral'">
                {{ row.selfie_eligible ? 'Diizinkan' : 'Tidak' }}
              </span>
            </td>
            <td>
              <span class="badge" :class="row.is_active ? 'badge-green' : 'badge-neutral'">
                {{ row.is_active ? 'Aktif' : 'Nonaktif' }}
              </span>
            </td>
            <td>
              <button type="button" class="secondary" :disabled="submitting" @click="startEdit(row)">Edit</button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="editor ? 'Edit checkpoint' : 'Tambah checkpoint'"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form" @submit.prevent="save">
        <label>
          Zona
          <select v-model="form.zone_id" required @change="onZoneChange">
            <option value="">Pilih zona</option>
            <option v-for="zone in zones" :key="zone.id" :value="zone.id">{{ zone.code }} — {{ zone.name }}</option>
          </select>
        </label>
        <label>
          Ruangan (opsional)
          <select v-model="form.room_id">
            <option value="">Tanpa ruangan</option>
            <option v-for="room in roomOptions" :key="room.id" :value="room.id">
              {{ room.floor?.building?.code ?? '' }} · {{ room.floor?.name ?? '' }} · {{ room.room_code }} — {{ room.name }}
            </option>
          </select>
        </label>
        <label>Kode<input v-model="form.code" required maxlength="40" /></label>
        <label>Nama<input v-model="form.name" required maxlength="150" /></label>
        <label>Deskripsi lokasi<input v-model="form.location_description" /></label>
        <label>Latitude<input v-model.number="form.latitude" type="number" min="-90" max="90" step="any" /></label>
        <label>Longitude<input v-model.number="form.longitude" type="number" min="-180" max="180" step="any" /></label>
        <label>Radius GPS (m)<input v-model.number="form.gps_radius_m" type="number" min="1" /></label>
        <div class="form-span" style="display:flex; flex-wrap:wrap; gap:16px;">
          <label><input v-model="form.gps_required" type="checkbox" /> GPS wajib</label>
          <label><input v-model="form.requires_photo" type="checkbox" /> Foto wajib</label>
          <label><input v-model="form.selfie_eligible" type="checkbox" /> Selfie diizinkan</label>
          <label><input v-model="form.is_active" type="checkbox" /> Aktif</label>
        </div>
        <fieldset>
          <legend>Checklist checkpoint</legend>
          <p v-if="!form.checklist_items.length" class="meta">Belum ada item checklist.</p>
          <div v-for="(item, index) in form.checklist_items" :key="index" class="card form-grid">
            <label>Key<input v-model="item.item_key" required maxlength="60" /></label>
            <label>Label<input v-model="item.label" required maxlength="180" /></label>
            <label class="form-span">Deskripsi<input v-model="item.description" /></label>
            <label><input v-model="item.is_required" type="checkbox" /> Wajib diisi</label>
            <label><input v-model="item.is_active" type="checkbox" /> Aktif</label>
            <div class="form-span" style="display:flex; justify-content:flex-end;">
              <button
                type="button"
                class="danger"
                :aria-label="`Hapus item checklist ${index + 1}`"
                @click="removeItem(index)"
              >
                <Trash2 class="icon-xs" aria-hidden="true" /> Hapus item
              </button>
            </div>
          </div>
          <div>
            <button type="button" class="secondary" @click="addItem">
              <Plus class="icon-xs" aria-hidden="true" /> Tambah item checklist
            </button>
          </div>
        </fieldset>
        <div class="actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">Simpan</button>
        </div>
      </form>
    </ModalDialog>
  </main>
</template>
