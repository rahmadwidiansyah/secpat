<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { Plus } from '@lucide/vue';
import * as admin from '../../api/admin';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type Guard = {
  id: string;
  name: string;
  username: string;
  email?: string | null;
  phone?: string | null;
  status: string;
  guard_profile?: { employee_number?: string; hired_at?: string | null };
};
type GuardForm = {
  name: string;
  username: string;
  email: string;
  phone: string;
  password: string;
  password_confirmation: string;
  employee_number: string;
  hired_at: string;
  status: string;
};

const blankForm = (): GuardForm => ({
  name: '',
  username: '',
  email: '',
  phone: '',
  password: '',
  password_confirmation: '',
  employee_number: '',
  hired_at: '',
  status: 'active',
});

const rows = ref<Guard[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
const editor = ref<Guard | null | false>(false);
const form = ref<GuardForm>(blankForm());
const resetTarget = ref<Guard | null>(null);
const password = ref('');
const password_confirmation = ref('');
const deactivateTarget = ref<Guard | null>(null);
const submitting = ref(false);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    rows.value = await admin.list('/admin/guards');
  } catch {
    error.value = 'Tidak bisa memuat satpam.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function startCreate() {
  editor.value = null;
  form.value = blankForm();
  message.value = null;
  messageError.value = false;
}

function startEdit(guard: Guard) {
  editor.value = guard;
  form.value = {
    ...blankForm(),
    name: guard.name,
    username: guard.username,
    email: guard.email ?? '',
    phone: guard.phone ?? '',
    employee_number: guard.guard_profile?.employee_number ?? '',
    hired_at: guard.guard_profile?.hired_at?.slice(0, 10) ?? '',
    status: guard.status,
  };
  message.value = null;
  messageError.value = false;
}

function closeEditor() {
  editor.value = false;
  form.value = blankForm();
}

function openReset(guard: Guard) {
  resetTarget.value = guard;
  password.value = '';
  password_confirmation.value = '';
  message.value = null;
  messageError.value = false;
}

function closeReset() {
  resetTarget.value = null;
  password.value = '';
  password_confirmation.value = '';
}

async function saveGuard() {
  message.value = null;
  messageError.value = false;
  if (!form.value.name.trim() || !form.value.username.trim() || !form.value.employee_number.trim()) {
    message.value = 'Nama, username, dan nomor pegawai wajib diisi.';
    messageError.value = true;
    return;
  }
  const isCreate = editor.value === null;
  if (isCreate && (form.value.password.length < 8 || form.value.password !== form.value.password_confirmation)) {
    message.value = form.value.password.length < 8 ? 'Password minimal 8 karakter.' : 'Konfirmasi password tidak sama.';
    messageError.value = true;
    return;
  }
  const payload: admin.GuardPayload = {
    name: form.value.name.trim(),
    username: form.value.username.trim(),
    email: form.value.email.trim() || null,
    phone: form.value.phone.trim() || null,
    employee_number: form.value.employee_number.trim(),
    hired_at: form.value.hired_at || null,
    status: form.value.status as admin.GuardPayload['status'],
  };
  if (isCreate) {
    payload.password = form.value.password;
    payload.password_confirmation = form.value.password_confirmation;
  }
  submitting.value = true;
  try {
    if (editor.value) await admin.updateGuard(editor.value.id, payload);
    else await admin.createGuard(payload);
    message.value = editor.value ? 'Data satpam diperbarui.' : 'Satpam ditambahkan.';
    closeEditor();
    await load();
  } catch (cause: any) {
    const errors = cause?.response?.data?.errors;
    message.value = Object.values(errors ?? {}).flat().join(' ') || cause?.response?.data?.message || 'Gagal menyimpan satpam.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

async function resetPassword() {
  if (!resetTarget.value) return;
  message.value = null;
  messageError.value = false;
  if (password.value !== password_confirmation.value) {
    message.value = 'Konfirmasi password tidak sama.';
    messageError.value = true;
    return;
  }
  if (password.value.length < 8) {
    message.value = 'Password minimal 8 karakter.';
    messageError.value = true;
    return;
  }
  submitting.value = true;
  try {
    await admin.resetGuardPassword(resetTarget.value.id, password.value, password_confirmation.value);
    message.value = 'Password direset. Token dicabut.';
    closeReset();
    await load();
  } catch {
    message.value = 'Gagal reset password.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}

async function deactivate() {
  if (!deactivateTarget.value) return;
  submitting.value = true;
  message.value = null;
  messageError.value = false;
  try {
    await admin.updateGuard(deactivateTarget.value.id, { status: 'inactive' });
    message.value = 'Satpam dinonaktifkan; akses dan sesi perangkat dicabut.';
    deactivateTarget.value = null;
    await load();
  } catch (cause: any) {
    message.value = cause?.response?.data?.message ?? 'Gagal menonaktifkan satpam.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Satpam" subtitle="Kelola akun satpam, status aktif, dan kredensial">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah Satpam
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada satpam." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Nama</th>
            <th>Username</th>
            <th>No. pegawai</th>
            <th>Status</th>
            <th>Aksi</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="guard in rows" :key="guard.id">
            <td><strong>{{ guard.name }}</strong></td>
            <td class="mono">{{ guard.username }}</td>
            <td class="mono">{{ guard.guard_profile?.employee_number || '-' }}</td>
            <td>
              <span class="badge" :class="statusBadgeClass(guard.status)">
                {{ formatStatusLabel(guard.status) }}
              </span>
            </td>
            <td>
              <div class="row-actions">
                <button type="button" class="secondary" :disabled="submitting" @click="startEdit(guard)">Edit</button>
                <button
                  v-if="guard.status === 'active'"
                  type="button"
                  class="secondary"
                  :disabled="submitting"
                  @click="deactivateTarget = guard"
                >
                  Nonaktifkan
                </button>
                <button type="button" class="secondary" :disabled="submitting" @click="openReset(guard)">
                  Reset password
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="editor ? 'Edit satpam' : 'Tambah satpam'"
      @update:open="(open: boolean) => !open && closeEditor()"
    >
      <form class="modal-form" @submit.prevent="saveGuard">
        <label>Nama<input v-model="form.name" required autocomplete="name" /></label>
        <label>Username<input v-model="form.username" required autocomplete="username" /></label>
        <label>Email<input v-model="form.email" type="email" autocomplete="email" /></label>
        <label>Telepon<input v-model="form.phone" type="tel" autocomplete="tel" /></label>
        <template v-if="!editor">
          <label>Password<input v-model="form.password" type="password" required minlength="8" autocomplete="new-password" /></label>
          <label>Konfirmasi password<input v-model="form.password_confirmation" type="password" required minlength="8" autocomplete="new-password" /></label>
        </template>
        <label>Nomor pegawai<input v-model="form.employee_number" required /></label>
        <label>Tanggal mulai kerja<input v-model="form.hired_at" type="date" /></label>
        <label>
          Status
          <select v-model="form.status" :disabled="!!editor">
            <option value="active">Aktif</option>
            <option value="inactive">Nonaktif</option>
            <option value="suspended">Ditangguhkan</option>
          </select>
        </label>
        <div class="actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">{{ submitting ? 'Menyimpan...' : 'Simpan' }}</button>
        </div>
      </form>
    </ModalDialog>

    <ModalDialog
      :open="!!resetTarget"
      :title="`Reset password ${resetTarget?.username ?? ''}`"
      subtitle="Password tidak ditampilkan. Token + device session dicabut. Tercatat audit."
      size="sm"
      @update:open="(open: boolean) => !open && closeReset()"
    >
      <form class="modal-form" @submit.prevent="resetPassword">
        <label class="form-span">
          Password baru
          <input v-model="password" type="password" required minlength="8" autocomplete="new-password" />
        </label>
        <label class="form-span">
          Konfirmasi
          <input v-model="password_confirmation" type="password" required minlength="8" autocomplete="new-password" />
        </label>
        <div class="actions">
          <button type="button" class="secondary" @click="closeReset">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">Reset</button>
        </div>
      </form>
    </ModalDialog>

    <ConfirmDialog
      :open="!!deactivateTarget"
      title="Nonaktifkan satpam"
      :message="`Akses dan sesi perangkat ${deactivateTarget?.name ?? ''} akan dicabut.`"
      danger
      confirm-label="Nonaktifkan"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => !open && (deactivateTarget = null)"
      @confirm="deactivate"
    />
  </main>
</template>
