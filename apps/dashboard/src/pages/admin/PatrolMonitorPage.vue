<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { RouterLink } from 'vue-router';
import { RefreshCw, Search } from '@lucide/vue';
import * as admin from '../../api/admin';
import { listPatrolSessions, type PatrolFilters, type PatrolSessionRow } from '../../api/patrol';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import { OPERATIONAL_MONITOR_REFRESH_MS } from '../../lib/refreshCadence';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

const rows = ref<PatrolSessionRow[]>([]);
const guards = ref<Array<{ id: string; name: string; username: string }>>([]);
const routes = ref<Array<{ id: string; code: string; name: string }>>([]);
const loading = ref(true);
const error = ref<string | null>(null);
// Empty strings keep every select showing its "Semua …" option from first paint.
const filters = ref<PatrolFilters>({ from: '', to: '', status: '', guard_user_id: '', route_id: '' });
const query = ref('');
const STATUSES = ['in_progress', 'completed', 'incomplete', 'cancelled'];
const lastUpdated = ref<Date | null>(null);
let refreshTimer: ReturnType<typeof setInterval> | undefined;
let disposed = false;

async function load(silent = false) {
  if (!silent) loading.value = true;
  error.value = null;
  try {
    const active = Object.fromEntries(Object.entries(filters.value).filter(([, value]) => value)) as PatrolFilters;
    rows.value = await listPatrolSessions(active);
    lastUpdated.value = new Date();
  } catch {
    error.value = 'Tidak bisa memuat sesi patroli.';
  } finally {
    if (!silent) loading.value = false;
  }
}

function clearFilters() {
  filters.value = {};
  query.value = '';
  void load();
}

const inProgressCount = computed(() => rows.value.filter((p) => p.status === 'in_progress').length);
const completedCount = computed(() => rows.value.filter((p) => p.status === 'completed').length);
const incompleteCount = computed(() => rows.value.filter((p) => p.status === 'incomplete').length);
const cancelledCount = computed(() => rows.value.filter((p) => p.status === 'cancelled').length);

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  if (!q) return rows.value;
  return rows.value.filter(
    (p) =>
      (p.guard?.name ?? '').toLowerCase().includes(q) ||
      (p.route?.code ?? '').toLowerCase().includes(q) ||
      (p.route?.name ?? '').toLowerCase().includes(q) ||
      String(p.run_number).includes(q),
  );
});

onMounted(async () => {
  // Start polling before the first await so an unmount during loading can
  // still clear the timer.
  refreshTimer = setInterval(() => {
    if (!disposed && document.visibilityState === 'visible') load(true);
  }, OPERATIONAL_MONITOR_REFRESH_MS);
  await load();
  const [guardList, routeList] = await Promise.allSettled([
    admin.list('/admin/guards', { per_page: 100 }),
    admin.list('/admin/routes', { per_page: 200 }),
  ]);
  if (guardList.status === 'fulfilled') guards.value = guardList.value;
  if (routeList.status === 'fulfilled') routes.value = routeList.value;
});

onUnmounted(() => {
  disposed = true;
  clearInterval(refreshTimer);
});
</script>

<template>
  <main>
    <PageTopbar title="Patroli" subtitle="Pantau progres dan detail sesi patroli lapangan">
      <template #actions>
        <span v-if="lastUpdated" class="meta mono">Diperbarui {{ lastUpdated.toLocaleTimeString('id-ID') }}</span>
        <button type="button" class="secondary" :disabled="loading" @click="load()">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <section class="patrol-stats" aria-label="Ringkasan sesi patroli">
      <div class="stat-card card">
        <span class="stat-value">{{ inProgressCount }}</span>
        <span class="stat-label">Berlangsung</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ completedCount }}</span>
        <span class="stat-label">Selesai</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ incompleteCount }}</span>
        <span class="stat-label">Tidak lengkap</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ cancelledCount }}</span>
        <span class="stat-label">Dibatalkan</span>
      </div>
    </section>

    <form class="card filter-bar" @submit.prevent="load()">
      <label class="filter-field">Dari (dd/mm/yyyy)<input v-model="filters.from" type="date" /></label>
      <label class="filter-field">Sampai (dd/mm/yyyy)<input v-model="filters.to" type="date" /></label>
      <label class="filter-field">
        Status
        <select v-model="filters.status">
          <option value="">Semua status</option>
          <option v-for="status in STATUSES" :key="status" :value="status">{{ formatStatusLabel(status) }}</option>
        </select>
      </label>
      <label class="filter-field">
        Satpam
        <select v-model="filters.guard_user_id">
          <option value="">Semua satpam</option>
          <option v-for="g in guards" :key="g.id" :value="g.id">{{ g.name }} ({{ g.username }})</option>
        </select>
      </label>
      <label class="filter-field">
        Rute
        <select v-model="filters.route_id">
          <option value="">Semua rute</option>
          <option v-for="r in routes" :key="r.id" :value="r.id">{{ r.code }} · {{ r.name }}</option>
        </select>
      </label>
      <label class="search-field">
        Cari sesi
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Nama satpam, rute, run…" aria-label="Cari sesi patroli" />
        </span>
      </label>
      <div class="filter-actions">
        <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
        <button type="submit" class="primary">Terapkan</button>
      </div>
    </form>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load()" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      message="Belum ada sesi patroli yang cocok."
    />
    <div v-else class="session-list card">
      <RouterLink v-for="p in filteredRows" :key="p.id" class="triage-item" :to="`/admin/patrol/${p.id}`">
        <div class="triage-left">
          <div
            class="triage-bar"
            :class="{
              urgent: p.status === 'cancelled',
              important: p.status === 'in_progress',
            }"
          />
          <span class="guard-avatar" aria-hidden="true">{{ (p.guard?.name ?? '?').slice(0, 1) }}</span>
          <div class="session-body">
            <strong class="triage-title">{{ p.guard?.name ?? p.guard_user_id }}</strong>
            <span class="triage-guard">
              {{ p.route?.name ?? '-' }}
              <template v-if="p.route?.code"> · <span class="mono route-code">{{ p.route.code }}</span></template>
              · Run {{ p.run_number }}
            </span>
            <span class="meta mono">
              Mulai {{ formatDateTime(p.started_at_server) }}
              <template v-if="p.completed_at_server"> · Selesai {{ formatDateTime(p.completed_at_server) }}</template>
            </span>
          </div>
        </div>
        <span class="badge" :class="statusBadgeClass(p.status)">
          {{ formatStatusLabel(p.status) }}
        </span>
      </RouterLink>
    </div>
  </main>
</template>

<style scoped>
.patrol-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.filter-actions {
  display: flex;
  gap: 8px;
  justify-content: flex-end;
}
.session-list {
  padding: 4px 0;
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
@media (max-width: 760px) {
  .patrol-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

.filter-bar .filter-actions {
  margin-left: auto;
}
</style>
