<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { ArrowDown, ArrowUp, Plus, Trash2 } from '@lucide/vue';
import * as admin from '../../api/admin';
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
const editor = ref<PatrolRoute | null | false>(false);
const form = ref<RouteForm>(emptyForm());
const submitting = ref(false);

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

function startCreate() {
  editor.value = null;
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
</script>

<template>
  <main>
    <PageTopbar title="Rute" subtitle="Susunan urutan checkpoint dan mode patroli (fixed / flexible)">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah rute
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada rute." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Kode</th>
            <th>Nama</th>
            <th>Mode</th>
            <th>Versi</th>
            <th>Checkpoint</th>
            <th>Status</th>
            <th>Aksi</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="route in rows" :key="route.id">
            <td class="mono">{{ route.code }}</td>
            <td><strong>{{ route.name }}</strong></td>
            <td>
              <span class="badge" :class="route.sequence_mode === 'fixed' ? 'badge-blue' : 'badge-neutral'">
                {{ route.sequence_mode }}
              </span>
            </td>
            <td class="mono">{{ route.version }}</td>
            <td class="mono">{{ route.checkpoints_count ?? route.checkpoints?.length ?? 0 }}</td>
            <td>
              <span class="badge" :class="route.is_active ? 'badge-green' : 'badge-neutral'">
                {{ route.is_active ? 'Aktif' : 'Nonaktif' }}
              </span>
            </td>
            <td>
              <button type="button" class="secondary" :disabled="submitting" @click="startEdit(route)">Edit</button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="editor ? 'Edit rute' : 'Tambah rute'"
      :subtitle="editor ? 'Perubahan menaikkan versi. Rute versi baru berlaku untuk sesi patroli baru.' : undefined"
      size="lg"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form" @submit.prevent="save">
        <label>Kode<input v-model="form.code" required maxlength="40" /></label>
        <label>Nama<input v-model="form.name" required maxlength="150" /></label>
        <label class="form-span">Deskripsi<textarea v-model="form.description" /></label>
        <label>
          Mode
          <select v-model="form.sequence_mode">
            <option value="fixed">Fixed — checkpoint berurutan</option>
            <option value="flexible">Flexible — urutan bebas</option>
          </select>
        </label>
        <label>Estimasi durasi (menit)<input v-model.number="form.estimated_duration_minutes" type="number" min="1" max="1440" /></label>
        <label>Selfie minimum<input v-model.number="form.selfie_min" type="number" min="0" max="50" /></label>
        <label>Selfie maksimum<input v-model.number="form.selfie_max" type="number" min="0" max="50" /></label>
        <label class="form-span"><input v-model="form.is_active" type="checkbox" /> Aktif</label>
        <label class="form-span">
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
              {{ cp.code }} — {{ cp.name }}
            </option>
          </select>
        </label>
        <fieldset>
          <legend>Urutan checkpoint</legend>
          <p v-if="!form.checkpoints.length" class="meta">
            Rute belum memiliki checkpoint. Anda dapat menyimpannya dan menambah checkpoint nanti.
          </p>
          <div v-for="(item, index) in form.checkpoints" :key="item.checkpoint_id" class="card form-grid">
            <h3 class="form-span">{{ index + 1 }}. {{ item.checkpoint?.code }} — {{ item.checkpoint?.name }}</h3>
            <label><input v-model="item.is_required" type="checkbox" /> Wajib dikunjungi</label>
            <label>
              Foto
              <select v-model="item.photo_required">
                <option :value="null">Gunakan pengaturan checkpoint</option>
                <option :value="true">Wajib</option>
                <option :value="false">Tidak wajib</option>
              </select>
            </label>
            <label>Waktu minimum di lokasi (detik)<input v-model.number="item.minimum_dwell_seconds" type="number" min="0" max="86400" /></label>
            <label>Catatan<input v-model="item.notes" /></label>
            <div class="form-span row-actions">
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
              <button type="button" class="danger" @click="remove(index)">
                <Trash2 class="icon-xs" aria-hidden="true" /> Hapus dari rute
              </button>
            </div>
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
