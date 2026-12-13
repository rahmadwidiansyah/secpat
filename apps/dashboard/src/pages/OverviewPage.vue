<script setup lang="ts">
import { useQuery } from '@tanstack/vue-query';
import { RouterLink } from 'vue-router';
import { RefreshCw } from '@lucide/vue';
import { getOverview } from '../api/overview';
import { formatDateTime } from '../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../lib/status';
import PageTopbar from '../components/layout/PageTopbar.vue';
import EmptyState from '../components/state/EmptyState.vue';
import ErrorState from '../components/state/ErrorState.vue';
import LoadingState from '../components/state/LoadingState.vue';

const { data, isLoading, isError, isFetching, refetch } = useQuery({
  queryKey: ['overview'],
  queryFn: getOverview,
  refetchInterval: 30000,
  refetchIntervalInBackground: false,
  staleTime: 10000,
});
</script>

<template>
  <main>
    <PageTopbar title="Overview" subtitle="Ringkasan operasi keamanan hari ini">
      <template #actions>
        <span v-if="data" class="updated">Diperbarui {{ formatDateTime(data.generated_at) }}</span>
        <button type="button" class="secondary" :disabled="isFetching" @click="refetch()">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': isFetching }" aria-hidden="true" /> Muat ulang
        </button>
      </template>
    </PageTopbar>

    <LoadingState v-if="isLoading" />
    <ErrorState v-else-if="isError" message="Tidak bisa memuat overview." @retry="refetch()" />

    <template v-else-if="data">
      <section class="kpi-grid" aria-label="Ringkasan angka">
        <article class="kpi">
          <span class="kpi-label">On duty</span>
          <strong>{{ data.on_duty.length }}</strong>
          <small>satpam sedang bertugas</small>
        </article>
        <article class="kpi">
          <span class="kpi-label">Patroli hari ini</span>
          <strong>{{ data.patrol_today.total }}</strong>
          <small>{{ data.patrol_today.in_progress }} berjalan · {{ data.patrol_today.completed }} selesai</small>
        </article>
        <article class="kpi" :class="{ 'is-danger': data.urgent.unacknowledged_count > 0 }">
          <span class="kpi-label">Urgent</span>
          <strong>{{ data.urgent.unacknowledged_count }}</strong>
          <small>{{ data.urgent.active_count }} aktif · belum dikonfirmasi</small>
        </article>
        <article class="kpi">
          <span class="kpi-label">Perlu review</span>
          <strong>{{ data.review_queue_count }}</strong>
          <small>{{ data.device_alerts.pending }} perangkat pending</small>
        </article>
      </section>

      <section class="panel-grid">
        <article class="card">
          <h2>On duty</h2>
          <EmptyState v-if="!data.on_duty.length" title="Kosong" message="Tidak ada satpam yang sedang duty." />
          <ul v-else class="stack">
            <li v-for="duty in data.on_duty" :key="duty.id">
              <strong class="grow">{{ duty.guard_name ?? duty.guard_user_id }}</strong>
              <span class="meta">
                <span class="badge" :class="statusBadgeClass(duty.status)">{{ formatStatusLabel(duty.status) }}</span>
                · masuk {{ formatDateTime(duty.check_in_server_at) }}
              </span>
            </li>
          </ul>
        </article>

        <article class="card">
          <h2>Patroli hari ini</h2>
          <p class="meta">
            {{ data.patrol_today.total }} sesi · {{ data.patrol_today.in_progress }} berjalan ·
            {{ data.patrol_today.completed }} selesai · {{ data.patrol_today.incomplete }} tidak lengkap ·
            {{ data.patrol_today.review_required }} perlu review
          </p>
          <EmptyState v-if="!data.patrol_today.sessions.length" title="Kosong" message="Belum ada sesi patroli hari ini." />
          <div v-else class="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Satpam</th>
                  <th>Rute</th>
                  <th>Status</th>
                  <th>Mulai</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="session in data.patrol_today.sessions" :key="session.id">
                  <td>
                    <RouterLink :to="`/admin/patrol/${session.id}`">
                      <strong>{{ session.guard_name ?? '-' }}</strong>
                    </RouterLink>
                  </td>
                  <td>{{ session.route_name ?? '-' }}</td>
                  <td>
                    <span class="badge" :class="statusBadgeClass(session.status)">
                      {{ formatStatusLabel(session.status) }}
                    </span>
                  </td>
                  <td class="mono">{{ formatDateTime(session.started_at_server) }}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </article>

        <article class="card" :class="{ 'needs-review': data.urgent.unacknowledged_count > 0 }">
          <h2>URGENT</h2>
          <p class="meta">{{ data.urgent.active_count }} aktif · {{ data.urgent.unacknowledged_count }} belum dikonfirmasi</p>
          <EmptyState v-if="!data.urgent.incidents.length" title="Kosong" message="Tidak ada insiden urgent aktif." />
          <ul v-else class="stack">
            <li v-for="incident in data.urgent.incidents" :key="incident.id">
              <RouterLink :to="`/incidents/${incident.id}`" class="grow">
                <strong>{{ incident.title }}</strong>
                <span class="meta mono" style="display:block;">{{ incident.report_number ?? '-' }}</span>
              </RouterLink>
              <span class="badge badge-red">konfirmasi {{ incident.recipients_acknowledged }}/{{ incident.recipients_total }}</span>
            </li>
          </ul>
        </article>

        <article class="card">
          <h2>Perlu perhatian</h2>
          <ul class="stack">
            <li><span class="grow">Review wajah</span><strong>{{ data.review_queue_count }}</strong></li>
            <li><span class="grow">Perangkat pending</span><strong>{{ data.device_alerts.pending }}</strong></li>
            <li><span class="grow">Perangkat dicabut</span><strong>{{ data.device_alerts.revoked }}</strong></li>
            <li><span class="grow">Perangkat tidak aktif</span><strong>{{ data.device_alerts.stale }}</strong></li>
          </ul>
        </article>
      </section>
    </template>
  </main>
</template>
