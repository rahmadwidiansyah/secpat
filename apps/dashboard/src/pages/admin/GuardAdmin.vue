<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { KeyRound, Plus, Search } from '@lucide/vue';
import * as admin from '../../api/admin';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import { watchMessageToast } from '../../composables/useToast';
import { useAuthStore } from '../../stores/auth';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

const auth = useAuthStore();

type Guard = {
  id: string;
  name: string;
  username: string;
  email?: string | null;
  phone?: string | null;
  status: string;
  role?: string;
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
  role: string;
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
  role: 'guard',
});

const rows = ref<Guard[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);
const editor = ref<Guard | null | false>(false);
const form = ref<GuardForm>(blankForm());
const resetTarget = ref<Guard | null>(null);
const password = ref('');
const password_confirmation = ref('');
const deactivateTarget = ref<Guard | null>(null);
const submitting = ref(false);
const query = ref('');
const statusFilter = ref('');

const activeCount = computed(() => rows.value.filter((g) => g.status === 'active').length);
const inactiveCount = computed(() => rows.value.filter((g) => g.status === 'inactive').length);
const suspendedCount = computed(() => rows.value.filter((g) => g.status === 'suspended').length);
const adminCount = computed(() => rows.value.filter((g) => g.role === 'supervisor').length);
const securityCount = computed(() => rows.value.filter((g) => g.role === 'guard').length);

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter((g) => {
    if (statusFilter.value && g.status !== statusFilter.value) return false;
    if (!q) return true;
    return (
      g.name.toLowerCase().includes(q) ||
      g.username.toLowerCase().includes(q) ||
      (g.guard_profile?.employee_number ?? '').toLowerCase().includes(q) ||
      (g.email ?? '').toLowerCase().includes(q)
    );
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
    rows.value = await admin.list('/admin/guards');
  } catch {
    error.value = 'Tidak bisa memuat akun.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function startCreate() {
  editor.value = null;
  form.value = { ...blankForm(), role: 'guard' };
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
    role: guard.role ?? 'guard',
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
  payload.role = form.value.role as admin.GuardPayload['role'];
  if (isCreate) {
    payload.password = form.value.password;
    payload.password_confirmation = form.value.password_confirmation;
  }
  submitting.value = true;
  try {
    if (editor.value) await admin.updateGuard(editor.value.id, payload);
    else await admin.createGuard(payload);
    message.value = editor.value ? 'Akun diperbarui.' : 'Akun ditambahkan.';
    closeEditor();
    await load();
  } catch (cause: any) {
    const errors = cause?.response?.data?.errors;
    message.value = Object.values(errors ?? {}).flat().join(' ') || cause?.response?.data?.message || 'Gagal menyimpan akun.';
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
    message.value = 'Akun dinonaktifkan; akses dan sesi perangkat dicabut.';
    deactivateTarget.value = null;
    await load();
  } catch (cause: any) {
    message.value = cause?.response?.data?.message ?? 'Gagal menonaktifkan akun.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Akun" subtitle="Kelola akun Admin dan Security, status aktif, dan kredensial">
      <template #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah Akun
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="alert" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>

    <section class="guard-stats" aria-label="Ringkasan akun">
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total akun</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ activeCount }}</span>
        <span class="stat-label">Aktif</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ adminCount }}</span>
        <span class="stat-label">Admin</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ securityCount }}</span>
        <span class="stat-label">Security</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status akun
        <select v-model="statusFilter" class="status-select" aria-label="Filter status akun">
          <option value="">Semua status ({{ rows.length }})</option>
          <option value="active">Aktif ({{ activeCount }})</option>
          <option value="inactive">Nonaktif ({{ inactiveCount }})</option>
          <option value="suspended">Ditangguhkan ({{ suspendedCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari akun
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Nama, username, nomor pegawai…" aria-label="Cari akun" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || statusFilter ? 'Tidak ada akun yang cocok dengan filter ini.' : 'Belum ada akun.'"
    />
    <div v-else class="guard-list card">
      <div v-for="guard in filteredRows" :key="guard.id" class="triage-item guard-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ urgent: guard.status !== 'active' }" />
          <span class="guard-avatar" aria-hidden="true">{{ guard.name.slice(0, 1) }}</span>
          <div class="guard-body">
            <strong class="triage-title">{{ guard.name }}</strong>
            <span class="triage-guard">
              <span class="mono">{{ guard.username }}</span>
              <template v-if="guard.guard_profile?.employee_number"> · {{ guard.guard_profile.employee_number }}</template>
              <template v-if="guard.role"> · {{ guard.role === 'supervisor' ? 'Admin' : 'Security' }}</template>
            </span>
            <span v-if="guard.email || guard.phone" class="meta">
              {{ [guard.email, guard.phone].filter(Boolean).join(' · ') }}
            </span>
          </div>
        </div>
        <div class="guard-side">
          <span class="badge" :class="statusBadgeClass(guard.status)">
            {{ formatStatusLabel(guard.status) }}
          </span>
          <div class="row-actions">
            <button type="button" class="secondary" :disabled="submitting" @click="startEdit(guard)">Edit</button>
            <button
              type="button"
              class="secondary"
              :disabled="submitting"
              @click="openReset(guard)"
            >
              <KeyRound class="icon-xs" aria-hidden="true" /> Reset password
            </button>
            <button
              v-if="guard.status === 'active'"
              type="button"
              class="danger"
              :disabled="submitting || auth.user?.id === guard.id"
              :title="auth.user?.id === guard.id ? 'Akun sendiri tidak bisa dinonaktifkan dari sini' : undefined"
              @click="deactivateTarget = guard"
            >
              Nonaktifkan
            </button>
          </div>
        </div>
      </div>
    </div>

    <ModalDialog
      :open="editor !== false"
      :title="editor ? `Edit akun · ${editor.name}` : 'Tambah akun'"
      :subtitle="editor
        ? 'Perbarui identitas, peran, dan status akun petugas.'
        : 'Lengkapi identitas, password awal, dan data kepegawaian petugas.'"
      size="lg"
      @update:open="(open: boolean) => { if (!open) closeEditor(); }"
    >
      <form class="modal-form guard-modal-form" @submit.prevent="saveGuard">
        <section class="form-section" aria-labelledby="guard-section-identity">
          <div class="form-section-head">
            <h3 id="guard-section-identity">Identitas akun</h3>
            <p class="form-section-help">Nama, username, dan kontak yang dipakai petugas untuk masuk serta menerima notifikasi.</p>
          </div>
          <div class="form-grid-2">
            <label class="form-field">
              Nama
              <input v-model="form.name" required autocomplete="name" placeholder="Nama lengkap" />
            </label>
            <label class="form-field">
              Username
              <input v-model="form.username" required autocomplete="username" placeholder="Contoh: budi.satpam" />
            </label>
            <label class="form-field">
              Email
              <input v-model="form.email" type="email" autocomplete="email" placeholder="nama@instansi.id (opsional)" />
            </label>
            <label class="form-field">
              Telepon
              <input v-model="form.phone" type="tel" autocomplete="tel" placeholder="08xxxxxxxxxx (opsional)" />
            </label>
          </div>
        </section>
        <section v-if="!editor" class="form-section" aria-labelledby="guard-section-password">
          <div class="form-section-head">
            <h3 id="guard-section-password">Password awal</h3>
            <p class="form-section-help">Minimal 8 karakter. Petugas dapat menggantinya setelah berhasil masuk.</p>
          </div>
          <div class="form-grid-2">
            <label class="form-field">
              Password
              <input v-model="form.password" type="password" required minlength="8" autocomplete="new-password" />
            </label>
            <label class="form-field">
              Konfirmasi password
              <input v-model="form.password_confirmation" type="password" required minlength="8" autocomplete="new-password" />
            </label>
          </div>
        </section>
        <section class="form-section" aria-labelledby="guard-section-employment">
          <div class="form-section-head">
            <h3 id="guard-section-employment">Kepegawaian &amp; akses</h3>
            <p class="form-section-help">Data administrasi petugas serta peran dan status akunnya di dashboard.</p>
          </div>
          <div class="form-grid-2">
            <label class="form-field">
              Nomor pegawai
              <input v-model="form.employee_number" required placeholder="Contoh: EMP-001" />
            </label>
            <label class="form-field">
              Tanggal mulai kerja (dd/mm/yyyy)
              <input v-model="form.hired_at" type="date" />
            </label>
          </div>
          <div class="form-grid-2">
            <label class="form-field">
              Role akun
              <select v-model="form.role" :disabled="!editor">
                <option value="guard">Security</option>
                <option v-if="editor" value="supervisor">Admin</option>
              </select>
              <span class="field-help">
                {{ editor ? 'Role Admin dikelola terpisah; akun baru dibatasi ke Security.' : 'Akun baru dibatasi ke Security (petugas patroli).' }}
              </span>
            </label>
            <label class="form-field">
              Status
              <select v-model="form.status" :disabled="!!editor">
                <option value="active">Aktif</option>
                <option value="inactive">Nonaktif</option>
                <option value="suspended">Ditangguhkan</option>
              </select>
              <span v-if="editor" class="field-help">Status diubah lewat tombol Nonaktifkan di daftar akun</span>
              <span v-else class="field-help">Status menentukan apakah akun dapat masuk ke aplikasi</span>
            </label>
          </div>
        </section>
        <div class="actions">
          <button type="button" class="secondary" @click="closeEditor">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">{{ submitting ? 'Menyimpan...' : 'Simpan' }}</button>
        </div>
      </form>
    </ModalDialog>

    <ModalDialog
      :open="!!resetTarget"
      :title="`Reset password ${resetTarget?.username ?? ''}`"
      subtitle="Password tidak ditampilkan. Token dan sesi perangkat dicabut. Tercatat audit."
      size="sm"
      @update:open="(open: boolean) => { if (!open) closeReset(); }"
    >
      <form class="modal-form guard-modal-form" @submit.prevent="resetPassword">
        <label class="form-field">
          Password baru
          <input v-model="password" type="password" required minlength="8" autocomplete="new-password" />
          <span class="field-help">Minimal 8 karakter; semua sesi perangkat petugas akan dicabut</span>
        </label>
        <label class="form-field">
          Konfirmasi password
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
      title="Nonaktifkan akun"
      :message="`Akses dan sesi perangkat ${deactivateTarget?.name ?? ''} akan dicabut.`"
      danger
      confirm-label="Nonaktifkan"
      :confirm-disabled="submitting"
      @update:open="(open: boolean) => { if (!open) deactivateTarget = null; }"
      @confirm="deactivate"
    />
  </main>
</template>

<style scoped>
.guard-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.guard-list {
  padding: 4px 0;
}
.guard-avatar {
  flex: 0 0 auto;
  width: 36px;
  height: 36px;
  border-radius: var(--radius-sm);
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 13px;
  font-weight: 600;
  color: var(--text-secondary);
}
.guard-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.guard-side {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 12px;
  flex-shrink: 0;
  flex-wrap: wrap;
}
.guard-modal-form {
  grid-template-columns: 1fr;
  gap: 16px;
}
.guard-modal-form input:not([type='checkbox']):not([type='radio']),
.guard-modal-form select,
.guard-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
@media (max-width: 760px) {
  .guard-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
@media (max-width: 640px) {
  .guard-item {
    flex-wrap: wrap;
  }
  .guard-side {
    width: 100%;
    justify-content: flex-start;
  }
}
</style>
