<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { RouterLink } from 'vue-router';
import { RefreshCw, Search } from '@lucide/vue';
import * as admin from '../../api/admin';
import { startVisiblePolling } from '../../lib/polling';
import { OPERATIONAL_MONITOR_REFRESH_MS } from '../../lib/refreshCadence';
import { formatDateTime } from '../../lib/datetime';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type PresenceRow = {
  user_id: string;
  name: string | null;
  username: string | null;
  device_name: string | null;
  status: string;
  online: boolean;
  last_seen_at?: string | null;
};

type DutyRow = {
  id: string;
  guard_user_id: string;
  status: string;
  check_in_server_at?: string | null;
  guard_user?: { name?: string | null; username?: string | null } | null;
  assignment?: {
    id: string;
    routes?: Array<{ route?: { code?: string | null; name?: string | null } | null }>;
  } | null;
};

type PatrolRow = {
  id: string;
  guard_user_id: string;
  status: string;
  run_number?: number | null;
  started_at_server?: string | null;
  route?: { code?: string | null; name?: string | null } | null;
};

type PersonnelRow = {
  user_id: string;
  name: string;
  username: string | null;
  device_name: string | null;
  online: boolean;
  last_seen_at: string | null;
  duty: DutyRow | null;
  patrol: PatrolRow | null;
  statusLabel: string;
  routeLabel: string;
  lastActivityAt: string | null;
  attention: boolean;
  attentionReason: string;
};

type Filter = 'all' | 'online' | 'on_duty' | 'patrolling' | 'attention';

const presenceRows = ref<PresenceRow[]>([]);
const dutyRows = ref<DutyRow[]>([]);
const patrolRows = ref<PatrolRow[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const query = ref('');
const filter = ref<Filter>('all');
const lastUpdated = ref<Date | null>(null);
const contextAvailable = ref(true);

const filters: Array<{ value: Filter; label: string }> = [
  { value: 'all', label: 'Semua' },
  { value: 'online', label: 'Online' },
  { value: 'on_duty', label: 'Sedang bertugas' },
  { value: 'patrolling', label: 'Sedang patroli' },
  { value: 'attention', label: 'Perlu perhatian' },
];

async function load(silent = false) {
  if (!silent) loading.value = true;
  error.value = null;
  try {
    const [presence, duty, patrol] = await Promise.allSettled([
      admin.list('/admin/presences'),
      admin.list('/admin/duty-sessions', { status: 'active' }),
      admin.list('/admin/patrol-sessions', { status: 'in_progress' }),
    ]);

    if (presence.status === 'rejected') throw presence.reason;
    presenceRows.value = presence.value;
    dutyRows.value = duty.status === 'fulfilled' ? duty.value : [];
    patrolRows.value = patrol.status === 'fulfilled' ? patrol.value : [];
    contextAvailable.value = duty.status === 'fulfilled' && patrol.status === 'fulfilled';
    lastUpdated.value = new Date();
  } catch {
    error.value = 'Tidak bisa memuat status personel.';
  } finally {
    if (!silent) loading.value = false;
  }
}

let stopPolling: (() => void) | undefined;

onMounted(() => {
  stopPolling = startVisiblePolling(() => load(true), OPERATIONAL_MONITOR_REFRESH_MS);
  void load();
});

onUnmounted(() => stopPolling?.());

const personnelRows = computed<PersonnelRow[]>(() => {
  const ids = new Set<string>([
    ...presenceRows.value.map((row) => row.user_id),
    ...dutyRows.value.map((row) => row.guard_user_id),
    ...patrolRows.value.map((row) => row.guard_user_id),
  ]);

  return [...ids].map((id) => {
    const presence = presenceRows.value.find((row) => row.user_id === id);
    const duty = dutyRows.value.find((row) => row.guard_user_id === id) ?? null;
    const patrol = patrolRows.value.find((row) => row.guard_user_id === id) ?? null;
    const online = presence?.online === true;

    let statusLabel = 'Belum ada presence';
    let attentionReason = '';
    if (patrol) {
      if (online) {
        statusLabel = 'Sedang patroli';
      } else {
        statusLabel = presence?.last_seen_at
          ? `Sedang patroli · tidak ada kabar sejak ${formatDateTime(presence.last_seen_at)}`
          : 'Sedang patroli · tidak ada kabar';
        attentionReason = 'Perlu perhatian: perangkat offline saat patroli masih berjalan';
      }
    } else if (duty) {
      statusLabel = online
        ? 'Sedang bertugas'
        : 'Sedang bertugas · presence tidak segar';
      if (!online) attentionReason = 'Perlu perhatian: sedang bertugas tetapi offline';
    } else if (online) {
      statusLabel = 'Online, belum mulai tugas';
    } else if (presence) {
      statusLabel = 'Offline, belum mulai tugas';
    }

    const routes = duty?.assignment?.routes ?? [];
    const routeLabel = patrol?.route
      ? `${patrol.route.code ?? '-'} · ${patrol.route.name ?? 'Rute'}${patrol.run_number ? ` · putaran ${patrol.run_number}` : ''}`
      : routes.length
        ? routes
            .map((item) => `${item.route?.code ?? '-'} · ${item.route?.name ?? 'Rute'}`)
            .join(', ')
        : '-';

    const activity = [
      presence?.last_seen_at,
      duty?.check_in_server_at,
      patrol?.started_at_server,
    ].filter((value): value is string => typeof value === 'string').sort();

    return {
      user_id: id,
      name: presence?.name ?? duty?.guard_user?.name ?? id,
      username: presence?.username ?? duty?.guard_user?.username ?? null,
      device_name: presence?.device_name ?? null,
      online,
      last_seen_at: presence?.last_seen_at ?? null,
      duty,
      patrol,
      statusLabel,
      routeLabel,
      lastActivityAt: activity.length === 0 ? null : activity[activity.length - 1],
      attention: Boolean((duty && !online) || (patrol && !online)),
      attentionReason,
    };
  });
});

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return personnelRows.value.filter((row) => {
    if (filter.value === 'online' && !row.online) return false;
    if (filter.value === 'on_duty' && !row.duty) return false;
    if (filter.value === 'patrolling' && !row.patrol) return false;
    if (filter.value === 'attention' && !row.attention) return false;
    if (!q) return true;
    return (
      row.name.toLowerCase().includes(q) ||
      (row.username ?? '').toLowerCase().includes(q) ||
      (row.device_name ?? '').toLowerCase().includes(q) ||
      row.statusLabel.toLowerCase().includes(q)
    );
  });
});
</script>

<template>
  <main>
    <PageTopbar title="Personel & Tugas" subtitle="Presence, sesi tugas, dan patroli dalam satu baris">
      <template #actions>
        <span v-if="lastUpdated" class="meta mono">Diperbarui {{ lastUpdated.toLocaleTimeString('id-ID') }}</span>
        <button type="button" class="secondary" :disabled="loading" @click="load()">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <section class="duty-stats" aria-label="Ringkasan personel">
      <div class="stat-card card">
        <span class="stat-value">{{ personnelRows.filter((row) => row.online).length }}</span>
        <span class="stat-label">Online</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ personnelRows.filter((row) => row.duty).length }}</span>
        <span class="stat-label">Sedang bertugas</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ personnelRows.filter((row) => row.patrol).length }}</span>
        <span class="stat-label">Sedang patroli</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ personnelRows.filter((row) => row.attention).length }}</span>
        <span class="stat-label">Perlu perhatian</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field search-field">
        Cari personel
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Nama, username, perangkat, atau status…" aria-label="Cari personel" />
        </span>
      </label>
      <div class="filter-chips" role="group" aria-label="Filter personel">
        <button
          v-for="option in filters"
          :key="option.value"
          type="button"
          :class="{ active: filter === option.value }"
          @click="filter = option.value"
        >
          {{ option.label }}
        </button>
      </div>
      <button type="button" class="secondary" @click="query = ''; filter = 'all'">Atur ulang</button>
    </div>

    <p v-if="!contextAvailable" class="notice">
      Konteks tugas belum tersedia. Presence tetap ditampilkan.
    </p>

    <LoadingState v-if="loading && !personnelRows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!personnelRows.length" title="Kosong" message="Belum ada personel yang tercatat." />
    <EmptyState v-else-if="!filteredRows.length" title="Kosong" message="Tidak ada personel yang cocok dengan filter." />
    <div v-else class="session-list card">
      <div v-for="row in filteredRows" :key="row.user_id" class="triage-item session-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ important: row.attention }" />
          <span class="guard-avatar" aria-hidden="true">{{ row.name.slice(0, 1) }}</span>
          <div class="session-body">
            <strong class="triage-title">{{ row.name }}</strong>
            <span class="meta">
              <template v-if="row.username"><span class="mono">{{ row.username }}</span> · </template>
              {{ row.device_name ?? 'Perangkat tidak diketahui' }}
            </span>
            <span class="meta mono">Aktivitas terakhir {{ formatDateTime(row.lastActivityAt) }}</span>
          </div>
        </div>
        <div class="session-status">
          <span class="badge" :class="row.online ? 'badge-green' : 'badge-neutral'">
            {{ row.online ? 'Online' : 'Offline' }}
          </span>
          <span class="badge" :class="row.attention ? 'badge-red' : row.patrol ? 'badge-amber' : row.duty ? 'badge-blue' : 'badge-neutral'">
            {{ row.statusLabel }}
          </span>
          <span v-if="row.attentionReason" class="meta attention-reason">{{ row.attentionReason }}</span>
          <span class="meta">{{ row.routeLabel }}</span>
          <RouterLink v-if="row.patrol" class="secondary" :to="`/admin/patrol/${row.patrol.id}`">
            Lihat patroli
          </RouterLink>
        </div>
      </div>
    </div>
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
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
  padding: 12px 14px;
  border-top: 1px solid var(--glass-border-color);
}
.session-item:first-child {
  border-top: 0;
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
  font-weight: 500;
  color: var(--text-primary);
}
.session-body {
  display: grid;
  min-width: 0;
}
.session-status {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 6px;
  flex-wrap: wrap;
  text-align: right;
}
.filter-chips {
  display: flex;
  flex-wrap: wrap;
  gap: 5px;
}
.filter-chips button {
  border: 1px solid var(--glass-border-color);
  background: transparent;
  color: var(--text-secondary);
  border-radius: 6px;
  padding: 5px 10px;
  font-size: 12px;
  cursor: pointer;
}
.filter-chips button.active {
  background: var(--sem-blue-bg);
  border-color: var(--sem-blue-border);
  color: var(--text-primary);
}
@media (max-width: 900px) {
  .duty-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .session-item {
    flex-direction: column;
  }
  .session-status {
    justify-content: flex-start;
    text-align: left;
  }
.attention-reason { color: var(--sem-red); font-weight: 500; }
}
</style>