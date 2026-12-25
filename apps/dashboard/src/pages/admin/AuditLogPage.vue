<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { Play, Search } from '@lucide/vue';
import { listAuditLogs } from '../../api/incidents';
import { formatDateTime } from '../../lib/datetime';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

const rows = ref<any[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const action = ref('');
const actor = ref('');
const subjectType = ref('');
const from = ref('');
const to = ref('');
const selectedLog = ref<any | null>(null);
const QUICK_FILTERS = ['device.revoked', 'guard.deactivated', 'patrol.checkpoint_skipped', 'qr.revoked'];

function activeFilters(): Record<string, string> {
  const entries = Object.entries({
    action: action.value,
    actor_user_id: actor.value,
    subject_type: subjectType.value,
    from: from.value,
    to: to.value,
  }).filter(([, value]) => value);
  return Object.fromEntries(entries) as Record<string, string>;
}

async function load() {
  loading.value = true;
  error.value = null;
  try {
    rows.value = await listAuditLogs(activeFilters());
  } catch {
    error.value = 'Tidak bisa memuat audit log.';
  } finally {
    loading.value = false;
  }
}

function quickFilter(value: string) {
  action.value = action.value === value ? '' : value;
  load();
}

function resetFilters() {
  action.value = '';
  actor.value = '';
  subjectType.value = '';
  from.value = '';
  to.value = '';
  load();
}

function pretty(value: unknown) {
  return JSON.stringify(value ?? {}, null, 2);
}

const SUBJECT_LABELS: Record<string, string> = {
  incident: 'Insiden',
  device: 'Perangkat',
  guard: 'Satpam',
  user: 'Pengguna',
  patrol_session: 'Sesi patroli',
  patrol_checkpoint: 'Checkpoint patroli',
  qr_token: 'Token QR',
  schedule: 'Jadwal',
  assignment: 'Penugasan',
  route: 'Rute',
  building: 'Gedung',
  zone: 'Zona',
  auth: 'Otentikasi',
};

// Known subject types get Indonesian labels; unknown ones stay readable by stripping separators.
function formatSubjectType(value: string | null | undefined) {
  if (!value) return '-';
  return SUBJECT_LABELS[value] ?? value.replace(/[._]/g, ' ');
}

onMounted(load);
</script>

<template>
  <main>
    <PageTopbar title="Audit log" subtitle="Catatan aktivitas keamanan, perubahan status, dan pencabutan akses" />

    <form class="card filter-bar" @submit.prevent="load">
      <label class="filter-field search-field">
        Aksi
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="action" type="search" placeholder="Nama aksi, mis. device.revoked" aria-label="Cari aksi audit" />
        </span>
      </label>
      <label class="filter-field">
        Aktor
        <input v-model="actor" placeholder="ID pengguna" aria-label="Filter aktor" />
      </label>
      <label class="filter-field">
        Tipe subjek
        <input v-model="subjectType" placeholder="mis. incident" aria-label="Filter tipe subjek" />
      </label>
      <div class="filter-range">
        <label class="filter-field">
          Dari
          <input v-model="from" type="date" />
        </label>
        <label class="filter-field">
          Sampai
          <input v-model="to" type="date" />
        </label>
      </div>
      <div class="filter-actions">
        <button type="button" class="secondary" @click="resetFilters">Atur ulang</button>
        <button type="submit" class="primary">Terapkan</button>
      </div>
    </form>

    <div class="chips-bar" aria-label="Filter cepat">
      <button
        v-for="item in QUICK_FILTERS"
        :key="item"
        type="button"
        class="filter-chip"
        :class="{ active: action === item }"
        :aria-pressed="action === item"
        @click="quickFilter(item)"
      >
        {{ item }}
      </button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Tidak ada audit." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Waktu</th>
            <th>Aksi</th>
            <th>Aktor</th>
            <th>Subjek</th>
            <th>Perangkat</th>
            <th>IP</th>
            <th>Detail</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="r in rows" :key="r.id">
            <td class="mono" style="white-space:nowrap;">{{ formatDateTime(r.created_at) }}</td>
            <td class="mono"><strong>{{ r.action }}</strong></td>
            <td>{{ r.actor?.name ?? r.actor_user_id }}</td>
            <td class="mono">{{ formatSubjectType(r.subject_type) }} {{ r.subject_id }}</td>
            <td class="mono">{{ r.device_id ?? '-' }}</td>
            <td class="mono">{{ r.ip_address ?? '-' }}</td>
            <td>
              <button type="button" class="secondary" style="min-height: 30px; padding: 4px 10px;" @click="selectedLog = r">
                <Play style="width: 11px; height: 11px;" aria-hidden="true" /> Lihat
              </button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <ModalDialog
      :open="!!selectedLog"
      :title="`Audit Payload · ${selectedLog?.action ?? ''}`"
      :subtitle="selectedLog ? `${selectedLog.actor?.name ?? selectedLog.actor_user_id} · ${formatDateTime(selectedLog.created_at)}` : undefined"
      size="lg"
      @update:open="(open: boolean) => !open && (selectedLog = null)"
    >
      <div v-if="selectedLog" style="display: grid; gap: 14px;">
        <div>
          <h4 style="margin-bottom: 6px; font-size: 12px; color: var(--text-secondary);">Sebelum</h4>
          <pre class="mono" style="background:var(--glass-input); border:1px solid var(--glass-border-color); border-radius:10px; padding:12px;">{{ pretty(selectedLog.before_values) }}</pre>
        </div>
        <div>
          <h4 style="margin-bottom: 6px; font-size: 12px; color: var(--text-secondary);">Sesudah</h4>
          <pre class="mono" style="background:var(--glass-input); border:1px solid var(--glass-border-color); border-radius:10px; padding:12px;">{{ pretty(selectedLog.after_values) }}</pre>
        </div>
        <div class="actions">
          <button type="button" class="primary" @click="selectedLog = null">Tutup</button>
        </div>
      </div>
    </ModalDialog>
  </main>
</template>

<style scoped>
/* Keep Dari and Sampai on the same line so the range reads as one control. */
.filter-range {
  display: flex;
  gap: 12px;
  flex: 1 1 360px;
  max-width: 420px;
}
.filter-range .filter-field { flex: 1 1 0; max-width: none; }
@media (max-width: 640px) {
  .filter-range { flex: 1 1 100%; max-width: none; }
}
</style>
