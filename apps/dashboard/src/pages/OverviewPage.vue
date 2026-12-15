<script setup lang="ts">
import { useQuery } from '@tanstack/vue-query';
import { RouterLink } from 'vue-router';
import {
  AlertTriangle,
  CalendarDays,
  ChevronRight,
  Map as MapIcon,
  QrCode,
  RefreshCw,
  Route,
  ScanFace,
  Smartphone,
  UserCheck,
} from '@lucide/vue';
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
        <span v-if="data" class="meta mono">Diperbarui {{ formatDateTime(data.generated_at) }}</span>
        <button type="button" class="secondary" :disabled="isFetching" @click="refetch()">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': isFetching }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <LoadingState v-if="isLoading" />
    <ErrorState v-else-if="isError" message="Tidak bisa memuat overview." @retry="refetch()" />

    <template v-else-if="data">
      <section class="kpi-grid" aria-label="Ringkasan angka">
        <article class="stat-card card">
          <span class="stat-value">{{ data.on_duty.length }}</span>
          <span class="stat-label">Satpam bertugas</span>
          <span class="stat-sub">sedang check-in</span>
        </article>
        <article class="stat-card card">
          <span class="stat-value">{{ data.patrol_today.total }}</span>
          <span class="stat-label">Patroli hari ini</span>
          <span class="stat-sub">{{ data.patrol_today.in_progress }} berjalan · {{ data.patrol_today.completed }} selesai</span>
        </article>
        <article class="stat-card card" :class="{ alert: data.urgent.unacknowledged_count > 0 }">
          <span class="stat-value">{{ data.urgent.unacknowledged_count }}</span>
          <span class="stat-label">Urgent belum dikonfirmasi</span>
          <span class="stat-sub">{{ data.urgent.active_count }} insiden urgent aktif</span>
        </article>
        <article class="stat-card card">
          <span class="stat-value">{{ data.review_queue_count }}</span>
          <span class="stat-label">Perlu review wajah</span>
          <span class="stat-sub">{{ data.device_alerts.pending }} perangkat pending</span>
        </article>
      </section>

      <div class="overview-layout">
        <div class="overview-main">
          <article class="card" :class="{ 'urgent-alert': data.urgent.unacknowledged_count > 0 }">
            <h2>Insiden urgent</h2>
            <p class="meta">{{ data.urgent.active_count }} aktif · {{ data.urgent.unacknowledged_count }} belum dikonfirmasi</p>
            <EmptyState v-if="!data.urgent.incidents.length" title="Kosong" message="Tidak ada insiden urgent aktif." />
            <div v-else class="attention-list">
              <RouterLink
                v-for="incident in data.urgent.incidents"
                :key="incident.id"
                :to="`/incidents/${incident.id}`"
                class="triage-item attention-item"
              >
                <div class="triage-left">
                  <div class="triage-bar urgent" />
                  <div class="attention-body">
                    <strong class="triage-title">{{ incident.title }}</strong>
                    <span class="meta mono">
                      {{ incident.report_number ?? '-' }} · {{ formatDateTime(incident.received_at_server) }}
                    </span>
                  </div>
                </div>
                <span class="badge badge-red">Konfirmasi {{ incident.recipients_acknowledged }}/{{ incident.recipients_total }}</span>
              </RouterLink>
            </div>
          </article>

          <article class="card">
            <div class="patrol-head">
              <div>
                <h2>Patroli hari ini</h2>
                <p class="meta">
                  {{ data.patrol_today.total }} sesi · {{ data.patrol_today.in_progress }} berjalan ·
                  {{ data.patrol_today.completed }} selesai · {{ data.patrol_today.incomplete }} tidak lengkap ·
                  {{ data.patrol_today.review_required }} perlu review
                </p>
              </div>
              <div
                class="progress-track"
                role="progressbar"
                :aria-valuenow="data.patrol_today.total ? Math.round((data.patrol_today.completed / data.patrol_today.total) * 100) : 0"
                aria-valuemin="0"
                aria-valuemax="100"
                aria-label="Progress patroli selesai hari ini"
              >
                <div
                  class="progress-fill"
                  :style="{ width: `${data.patrol_today.total ? Math.round((data.patrol_today.completed / data.patrol_today.total) * 100) : 0}%` }"
                />
              </div>
            </div>
            <EmptyState v-if="!data.patrol_today.sessions.length" title="Kosong" message="Belum ada sesi patroli hari ini." />
            <div v-else class="session-list">
              <RouterLink
                v-for="session in data.patrol_today.sessions"
                :key="session.id"
                :to="`/admin/patrol/${session.id}`"
                class="triage-item session-item"
              >
                <div class="triage-left">
                  <div class="triage-bar" :class="{ important: session.status === 'in_progress' }" />
                  <span class="guard-avatar" aria-hidden="true">{{ (session.guard_name ?? '?').slice(0, 1) }}</span>
                  <div class="session-body">
                    <strong class="triage-title">{{ session.guard_name ?? '-' }}</strong>
                    <span class="meta">
                      {{ session.route_name ?? '-' }} · Mulai {{ formatDateTime(session.started_at_server) }}
                      <template v-if="session.completed_at_server"> · Selesai {{ formatDateTime(session.completed_at_server) }}</template>
                    </span>
                  </div>
                </div>
                <span class="badge" :class="statusBadgeClass(session.status)">
                  {{ formatStatusLabel(session.status) }}
                </span>
              </RouterLink>
            </div>
          </article>
        </div>

        <div class="overview-aside">
          <article class="card">
            <h2>Satpam bertugas</h2>
            <EmptyState v-if="!data.on_duty.length" title="Kosong" message="Tidak ada satpam yang sedang duty." />
            <ul v-else class="duty-list">
              <li v-for="duty in data.on_duty" :key="duty.id" class="duty-item">
                <span class="guard-avatar" aria-hidden="true">{{ (duty.guard_name ?? '?').slice(0, 1) }}</span>
                <span class="duty-meta">
                  <strong>{{ duty.guard_name ?? duty.guard_user_id }}</strong>
                  <small class="meta mono">Masuk {{ formatDateTime(duty.check_in_server_at) }}</small>
                </span>
                <span class="badge" :class="statusBadgeClass(duty.status)">{{ formatStatusLabel(duty.status) }}</span>
              </li>
            </ul>
          </article>

          <article class="card">
            <h2>Perlu perhatian</h2>
            <ul class="attention-rows">
              <li>
                <RouterLink to="/admin/face-verifications" class="attention-row">
                  <ScanFace class="icon-sm" aria-hidden="true" />
                  <span class="grow">Review wajah</span>
                  <strong>{{ data.review_queue_count }}</strong>
                  <ChevronRight class="icon-xs chev" aria-hidden="true" />
                </RouterLink>
              </li>
              <li>
                <RouterLink to="/admin/guards" class="attention-row">
                  <Smartphone class="icon-sm" aria-hidden="true" />
                  <span class="grow">Perangkat pending</span>
                  <strong>{{ data.device_alerts.pending }}</strong>
                  <ChevronRight class="icon-xs chev" aria-hidden="true" />
                </RouterLink>
              </li>
              <li>
                <span class="attention-row static-row">
                  <Smartphone class="icon-sm" aria-hidden="true" />
                  <span class="grow">Perangkat dicabut</span>
                  <strong>{{ data.device_alerts.revoked }}</strong>
                </span>
              </li>
              <li>
                <span class="attention-row static-row">
                  <Smartphone class="icon-sm" aria-hidden="true" />
                  <span class="grow">Perangkat tidak aktif</span>
                  <strong>{{ data.device_alerts.stale }}</strong>
                </span>
              </li>
            </ul>
          </article>

          <article class="card quick-actions">
            <h2>Akses cepat</h2>
            <div class="quick-grid">
              <RouterLink to="/map" class="quick-link">
                <MapIcon class="icon-sm" aria-hidden="true" /> Peta
              </RouterLink>
              <RouterLink to="/incidents" class="quick-link">
                <AlertTriangle class="icon-sm" aria-hidden="true" /> Insiden
              </RouterLink>
              <RouterLink to="/admin/patrol" class="quick-link">
                <Route class="icon-sm" aria-hidden="true" /> Patroli
              </RouterLink>
              <RouterLink to="/admin/duty" class="quick-link">
                <UserCheck class="icon-sm" aria-hidden="true" /> Satpam Duty
              </RouterLink>
              <RouterLink to="/admin/schedules" class="quick-link">
                <CalendarDays class="icon-sm" aria-hidden="true" /> Jadwal
              </RouterLink>
              <RouterLink to="/admin/qr-codes" class="quick-link">
                <QrCode class="icon-sm" aria-hidden="true" /> QR Code
              </RouterLink>
            </div>
          </article>
        </div>
      </div>
    </template>
  </main>
</template>

<style scoped>
.kpi-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.stat-card.alert {
  border-color: var(--sem-red-border, var(--glass-border-color));
}
.stat-card.alert .stat-value {
  color: var(--sem-red);
}
.overview-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 340px;
  gap: 12px;
  align-items: start;
}
.overview-main {
  display: grid;
  gap: 12px;
  min-width: 0;
}
.overview-aside {
  position: sticky;
  top: 12px;
  display: grid;
  gap: 12px;
  min-width: 0;
}
.urgent-alert {
  border-color: var(--sem-red-border, var(--glass-border-color));
}
.attention-list,
.session-list {
  display: grid;
  margin-top: 10px;
}
.attention-body,
.session-body {
  display: grid;
  min-width: 0;
  gap: 2px;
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
.patrol-head {
  display: grid;
  gap: 10px;
  margin-bottom: 4px;
}
.progress-track {
  height: 8px;
  border-radius: 999px;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  overflow: hidden;
}
.progress-fill {
  height: 100%;
  border-radius: 999px;
  background: var(--sem-green);
  transition: width var(--dur-med) ease;
}
.duty-list {
  list-style: none;
  margin: 10px 0 0;
  padding: 0;
  display: grid;
  gap: 10px;
}
.duty-item {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 0;
}
.duty-meta {
  display: grid;
  min-width: 0;
  flex: 1;
}
.duty-meta strong {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.attention-rows {
  list-style: none;
  margin: 8px 0 0;
  padding: 0;
  display: grid;
  gap: 4px;
}
.attention-row {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 9px 10px;
  border-radius: 10px;
  color: var(--text-secondary);
  text-decoration: none;
}
a.attention-row:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
  text-decoration: none;
}
.attention-row .chev {
  opacity: 0.5;
}
.quick-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 8px;
  margin-top: 10px;
}
.quick-link {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 9px 12px;
  border-radius: 10px;
  border: 1px solid var(--glass-border-color);
  background: var(--glass-input);
  color: var(--text-secondary);
  font-size: 12.5px;
  font-weight: 600;
  text-decoration: none;
}
.quick-link:hover {
  color: var(--text-primary);
  background: var(--glass-hover);
  text-decoration: none;
}
@media (max-width: 1024px) {
  .overview-layout {
    grid-template-columns: 1fr;
  }
  .overview-aside {
    position: static;
  }
}
@media (max-width: 760px) {
  .kpi-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
