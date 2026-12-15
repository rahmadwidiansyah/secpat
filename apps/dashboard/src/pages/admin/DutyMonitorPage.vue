<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { RefreshCw, Search } from '@lucide/vue';
import * as admin from '../../api/admin';
import { startVisiblePolling } from '../../lib/polling';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type DutyRow = {
  id: string;
  guard_user_id: string;
  status: string;
  check_in_server_at?: string | null;
  check_out_server_at?: string | null;
  guard_user?: { id: string; name: string; username: string } | null;
  device?: { id: string; device_name: string; platform?: string | null } | null;
  assignment?: { route?: { id: string; code: string; name: string } | null } | null;
};

const rows = ref<DutyRow[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const statusFilter = ref('');
const query = ref('');
const lastUpdated = ref<Date | null>(null);
const selectedDuty = ref<DutyRow | null>(null);

async function load(silent = false) {
  if (!silent) loading.value = true;
  error.value = null;
  try {
    rows.value = await admin.list('/admin/duty-sessions');
    lastUpdated.value = new Date();
  } catch {
    error.value = 'Tidak bisa memuat sesi tugas.';
  } finally {
    if (!silent) loading.value = false;
  }
}

let stopPolling: (() => void) | undefined;

onMounted(() => {
  // Polling senyap supaya daftar tetap terbarui tanpa spinner tiap 30 detik.
  stopPolling = startVisiblePolling(() => load(true), 30_000);
  void load();
});

onUnmounted(() => stopPolling?.());

const activeCount = computed(() => rows.value.filter((d) => d.status === 'active').length);
const completedCount = computed(() => rows.value.filter((d) => d.status === 'completed').length);
const noRouteCount = computed(() => rows.value.filter((d) => !d.assignment?.route).length);

const statusOptions = computed(() => [
  { value: '', label: 'Semua status', count: rows.value.length },
  { value: 'active', label: 'Aktif', count: activeCount.value },
  { value: 'completed', label: 'Selesai', count: completedCount.value },
]);

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter((d) => {
    if (statusFilter.value && d.status !== statusFilter.value) return false;
    if (!q) return true;
    return (
      (d.guard_user?.name ?? '').toLowerCase().includes(q) ||
      (d.guard_user?.username ?? '').toLowerCase().includes(q) ||
      (d.assignment?.route?.code ?? '').toLowerCase().includes(q) ||
      (d.assignment?.route?.name ?? '').toLowerCase().includes(q) ||
      (d.device?.device_name ?? '').toLowerCase().includes(q)
    );
  });
});

function clearFilters() {
  statusFilter.value = '';
  query.value = '';
}

function durationLabel(d: DutyRow): string {
  if (!d.check_in_server_at || !d.check_out_server_at) return '-';
  const ms = new Date(d.check_out_server_at).getTime() - new Date(d.check_in_server_at).getTime();
  if (Number.isNaN(ms) || ms < 0) return '-';
  const minutes = Math.round(ms / 60000);
  const hours = Math.floor(minutes / 60);
  const rest = minutes % 60;
  return hours > 0 ? `${hours} jam ${rest} menit` : `${rest} menit`;
}
</script>

<template>
  <main>
    <PageTopbar title="Satpam Duty" subtitle="Riwayat check-in dan check-out satpam bertugas">
      <template #actions>
        <span v-if="lastUpdated" class="meta mono">Diperbarui {{ lastUpdated.toLocaleTimeString('id-ID') }}</span>
        <button type="button" class="secondary" :disabled="loading" @click="load()">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <section class="duty-stats" aria-label="Ringkasan sesi tugas">
      <div class="stat-card card">
        <span class="stat-value">{{ activeCount }}</span>
        <span class="stat-label">Sedang bertugas</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ completedCount }}</span>
        <span class="stat-label">Selesai</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ noRouteCount }}</span>
        <span class="stat-label">Tanpa rute</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total sesi</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status sesi
        <select v-model="statusFilter" class="status-select" aria-label="Filter status sesi">
          <option v-for="opt in statusOptions" :key="opt.value || 'all'" :value="opt.value">
            {{ opt.label }} ({{ opt.count }})
          </option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari sesi
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Nama satpam, rute, perangkat…" aria-label="Cari sesi tugas" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!filteredRows.length" title="Kosong" message="Belum ada sesi tugas yang cocok." />
    <div v-else class="session-list card">
      <button
        v-for="d in filteredRows"
        :key="d.id"
        type="button"
        class="triage-item session-item"
        @click="selectedDuty = d"
      >
        <div class="triage-left">
          <div
            class="triage-bar"
            :class="{
              urgent: d.status === 'cancelled',
              important: d.status === 'active',
            }"
          />
          <span class="guard-avatar" aria-hidden="true">{{ (d.guard_user?.name ?? '?').slice(0, 1) }}</span>
          <div class="session-body">
            <strong class="triage-title">{{ d.guard_user?.name ?? d.guard_user_id }}</strong>
            <span class="triage-guard">
              <span v-if="d.guard_user?.username" class="mono">{{ d.guard_user.username }}</span>
              <template v-if="d.assignment?.route">
                · <span class="mono">{{ d.assignment.route.code }}</span> {{ d.assignment.route.name }}
              </template>
              <template v-else> · Tanpa rute</template>
            </span>
            <span class="meta mono">
              Check-in {{ formatDateTime(d.check_in_server_at) }}
              <template v-if="d.check_out_server_at"> · Check-out {{ formatDateTime(d.check_out_server_at) }}</template>
              <template v-else> · Belum check-out</template>
            </span>
            <span v-if="d.device" class="meta">{{ d.device.device_name }}<template v-if="d.device.platform"> · {{ d.device.platform }}</template></span>
          </div>
        </div>
        <span class="badge" :class="statusBadgeClass(d.status)">
          {{ formatStatusLabel(d.status) }}
        </span>
      </button>
    </div>

    <ModalDialog
      :open="selectedDuty !== null"
      :title="selectedDuty?.guard_user?.name ?? 'Detail sesi tugas'"
      subtitle="Sesi tugas satpam"
      size="lg"
      @update:open="(open: boolean) => { if (!open) selectedDuty = null; }"
    >
      <template v-if="selectedDuty">
        <dl class="facts">
          <div>
            <dt>Satpam</dt>
            <dd>{{ selectedDuty.guard_user?.name ?? selectedDuty.guard_user_id }}</dd>
          </div>
          <div v-if="selectedDuty.guard_user?.username">
            <dt>Username</dt>
            <dd class="mono">{{ selectedDuty.guard_user.username }}</dd>
          </div>
          <div>
            <dt>Rute</dt>
            <dd>
              <template v-if="selectedDuty.assignment?.route">
                <span class="mono">{{ selectedDuty.assignment.route.code }}</span> {{ selectedDuty.assignment.route.name }}
              </template>
              <span v-else class="meta">Tanpa rute</span>
            </dd>
          </div>
          <div>
            <dt>Perangkat</dt>
            <dd>
              {{ selectedDuty.device?.device_name ?? '-' }}
              <span v-if="selectedDuty.device?.platform" class="meta">· {{ selectedDuty.device.platform }}</span>
            </dd>
          </div>
          <div>
            <dt>Status</dt>
            <dd>
              <span class="badge" :class="statusBadgeClass(selectedDuty.status)">
                {{ formatStatusLabel(selectedDuty.status) }}
              </span>
            </dd>
          </div>
          <div>
            <dt>Check-in (server)</dt>
            <dd class="mono">{{ formatDateTime(selectedDuty.check_in_server_at) }}</dd>
          </div>
          <div>
            <dt>Check-out (server)</dt>
            <dd class="mono">{{ formatDateTime(selectedDuty.check_out_server_at) }}</dd>
          </div>
          <div>
            <dt>Durasi</dt>
            <dd>{{ durationLabel(selectedDuty) }}</dd>
          </div>
        </dl>
        <div class="actions">
          <button type="button" class="secondary" @click="selectedDuty = null">Tutup</button>
        </div>
      </template>
    </ModalDialog>
  </main>
</template>

<style scoped>
.duty-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.session-list {
  padding: 4px 0;
}
.session-item {
  appearance: none;
  background: transparent;
  border-top: 0;
  border-right: 0;
  border-left: 0;
  width: 100%;
  text-align: left;
  font: inherit;
  cursor: pointer;
}
.guard-avatar {
  flex: 0 0 auto;
  width: 36px;
  height: 36px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 13px;
  font-weight: 700;
  color: var(--text-primary);
}
.session-body {
  display: grid;
  min-width: 0;
}
@media (max-width: 760px) {
  .duty-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

</style>
