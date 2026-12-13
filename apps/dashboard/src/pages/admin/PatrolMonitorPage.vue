<script setup lang="ts">
import { onMounted, onUnmounted, ref } from 'vue';
import { RouterLink } from 'vue-router';
import { RefreshCw } from '@lucide/vue';
import * as admin from '../../api/admin';
import { listPatrolSessions, type PatrolFilters, type PatrolSessionRow } from '../../api/patrol';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

const rows = ref<PatrolSessionRow[]>([]);
const guards = ref<Array<{ id: string; name: string; username: string }>>([]);
const routes = ref<Array<{ id: string; code: string; name: string }>>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const filters = ref<PatrolFilters>({});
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

onMounted(async () => {
  // Start polling before the first await so an unmount during loading can
  // still clear the timer.
  refreshTimer = setInterval(() => {
    if (!disposed && document.visibilityState === 'visible') load(true);
  }, 15000);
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
    <PageTopbar title="Patrol monitor" subtitle="Pantau progres dan detail sesi patroli lapangan">
      <template #actions>
        <span v-if="lastUpdated" class="meta mono">Diperbarui {{ lastUpdated.toLocaleTimeString('id-ID') }}</span>
        <button type="button" class="secondary" :disabled="loading" @click="load()">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <form class="card filters" @submit.prevent="load()">
      <label>Dari<input v-model="filters.from" type="date" /></label>
      <label>Sampai<input v-model="filters.to" type="date" /></label>
      <label>
        Status
        <select v-model="filters.status">
          <option value="">Semua status</option>
          <option v-for="status in STATUSES" :key="status" :value="status">{{ formatStatusLabel(status) }}</option>
        </select>
      </label>
      <label>
        Satpam
        <select v-model="filters.guard_user_id">
          <option value="">Semua satpam</option>
          <option v-for="g in guards" :key="g.id" :value="g.id">{{ g.name }} ({{ g.username }})</option>
        </select>
      </label>
      <label>
        Rute
        <select v-model="filters.route_id">
          <option value="">Semua rute</option>
          <option v-for="r in routes" :key="r.id" :value="r.id">{{ r.code }} — {{ r.name }}</option>
        </select>
      </label>
      <button type="submit" class="secondary">Terapkan</button>
    </form>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load()" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada sesi patroli." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Satpam</th>
            <th>Rute</th>
            <th>Run</th>
            <th>Status</th>
            <th>Mulai</th>
            <th>Selesai</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="p in rows" :key="p.id">
            <td>
              <RouterLink :to="`/admin/patrol/${p.id}`">
                <strong>{{ p.guard?.name ?? p.guard_user_id }}</strong>
              </RouterLink>
            </td>
            <td>
              <span class="mono">{{ p.route?.code ?? p.route_id }}</span>
              <span v-if="p.route?.name"> {{ p.route.name }}</span>
            </td>
            <td class="mono">{{ p.run_number }}</td>
            <td>
              <span class="badge" :class="statusBadgeClass(p.status)">
                {{ formatStatusLabel(p.status) }}
              </span>
            </td>
            <td class="mono">{{ formatDateTime(p.started_at_server) }}</td>
            <td class="mono">{{ formatDateTime(p.completed_at_server) }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </main>
</template>
