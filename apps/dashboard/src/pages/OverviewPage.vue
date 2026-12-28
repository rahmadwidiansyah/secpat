<script setup lang="ts">
import { computed } from 'vue';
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
import { OVERVIEW_REFRESH_MS } from '../lib/refreshCadence';
import { formatDateTime } from '../lib/datetime';
import { displayName } from '../lib/display';
import { formatStatusLabel, statusBadgeClass } from '../lib/status';
import PageTopbar from '../components/layout/PageTopbar.vue';
import ApkDownloadLink from '../components/layout/ApkDownloadLink.vue';
import EmptyState from '../components/state/EmptyState.vue';
import ErrorState from '../components/state/ErrorState.vue';
import LoadingState from '../components/state/LoadingState.vue';

const localDate = computed(() => {
  const date = new Date();
  return [
    date.getFullYear(),
    String(date.getMonth() + 1).padStart(2, '0'),
    String(date.getDate()).padStart(2, '0'),
  ].join('-');
});

const { data, isLoading, isError, isFetching, refetch } = useQuery({
  queryKey: ['overview', localDate],
  queryFn: () => getOverview(localDate.value),
  refetchInterval: OVERVIEW_REFRESH_MS,
  refetchIntervalInBackground: false,
  staleTime: 10000,
});

const executionCards = computed(() => {
  const counts = data.value?.assignment_summary?.by_execution_status;
  if (!counts) return [];
  return [
    { status: 'not_started', label: 'Belum mulai', count: counts.not_started },
    { status: 'on_duty', label: 'Sedang bertugas', count: counts.on_duty },
    { status: 'patrolling', label: 'Sedang patroli', count: counts.patrolling },
    { status: 'completed', label: 'Selesai', count: counts.completed },
    { status: 'incomplete', label: 'Tidak lengkap', count: counts.incomplete },
    { status: 'not_patrolled', label: 'Tidak dikerjakan', count: counts.not_patrolled },
    { status: 'missed', label: 'Terlewat', count: counts.missed },
    { status: 'cancelled', label: 'Dibatalkan', count: counts.cancelled },
  ];
});

function scheduleFilter(status: string) {
  return { path: '/admin/schedules', query: { date: localDate.value, status } };
}

const patrolAlertMinutes = computed(() => data.value?.patrol_alert_minutes ?? 30);

const groupedUrgentIncidents = computed(() => {
  const items = data.value?.urgent.incidents ?? [];
  const groups = new Map<string, {
    key: string;
    title: string;
    reporter_name: string | null;
    latest_at: string;
    latest_id: string;
    count: number;
    recipients_total: number;
    recipients_acknowledged: number;
    anyMissingRecipient: boolean;
  }>();

  for (const incident of items) {
    const isSos = (incident.title ?? '').toLowerCase().includes('sos');
    const key = isSos
      ? `sos:${incident.reporter_user_id ?? incident.reporter_name ?? 'unknown'}`
      : `incident:${incident.id}`;
    const existing = groups.get(key);
    if (!existing) {
      groups.set(key, {
        key,
        title: incident.title,
        reporter_name: incident.reporter_name ?? null,
        latest_at: incident.received_at_server,
        latest_id: incident.id,
        count: 1,
        recipients_total: incident.recipients_total,
        recipients_acknowledged: incident.recipients_acknowledged,
        anyMissingRecipient: incident.recipients_total === 0,
      });
      continue;
    }
    existing.count += 1;
    if (new Date(incident.received_at_server).getTime() > new Date(existing.latest_at).getTime()) {
      existing.latest_at = incident.received_at_server;
      existing.latest_id = incident.id;
    }
    existing.recipients_total += incident.recipients_total;
    existing.recipients_acknowledged += incident.recipients_acknowledged;
    existing.anyMissingRecipient = existing.anyMissingRecipient || incident.recipients_total === 0;
  }

  return [...groups.values()];
});

function minutesSince(value: string | null | undefined): number | null {
  if (!value) return null;
  const ms = Date.now() - new Date(value).getTime();
  if (Number.isNaN(ms)) return null;
  return Math.max(0, Math.floor(ms / 60000));
}

function lastActivityLabel(session: { last_activity_at?: string | null; started_at_server: string | null }): string {
  const source = session.last_activity_at ?? session.started_at_server;
  if (!source) return '-';
  const minutes = minutesSince(source);
  if (minutes == null) return formatDateTime(source);
  if (minutes < 1) return `${formatDateTime(source)} (baru saja)`;
  if (minutes < 60) return `${formatDateTime(source)} (${minutes} menit lalu)`;
  const hours = Math.floor(minutes / 60);
  const rest = minutes % 60;
  return `${formatDateTime(source)} (${hours} jam ${rest} menit lalu)`;
}

function isPatrolStale(session: { status: string; last_activity_at?: string | null; started_at_server: string | null }): boolean {
  if (session.status !== 'in_progress') return false;
  const minutes = minutesSince(session.last_activity_at ?? session.started_at_server);
  return minutes != null && minutes >= patrolAlertMinutes.value;
}

function patrolProgress(session: { visited_checkpoints?: number; total_checkpoints?: number }): string {
  const total = session.total_checkpoints ?? 0;
  const visited = session.visited_checkpoints ?? 0;
  if (total <= 0) return 'progres belum tersedia';
  return `${visited}/${total} checkpoint`;
}
</script>

<template>
  <main>
    <PageTopbar title="Beranda" subtitle="Ringkasan operasi keamanan hari ini">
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
      <section class="kpi-grid" aria-labelledby="overview-kpi-title">
         <h2 id="overview-kpi-title" class="sr-only">Ringkasan angka</h2>
        <article class="stat-card card">
          <span class="stat-value">{{ data.online_count }}</span>
          <span class="stat-label">Petugas online</span>
          <span class="stat-sub">aplikasi sedang online</span>
        </article>
        <article class="stat-card card">
          <span class="stat-value">{{ data.duty_active_count }}</span>
          <span class="stat-label">Petugas bertugas</span>
          <span class="stat-sub">sesi tugas aktif</span>
        </article>
        <article class="stat-card card">
          <span class="stat-value">{{ data.patrol_today.total }}</span>
          <span class="stat-label">Patroli hari ini</span>
          <span class="stat-sub">{{ data.patrol_today.in_progress }} berjalan · {{ data.patrol_today.completed }} selesai</span>
        </article>

        <article class="stat-card card">
          <span class="stat-value">{{ data.review_queue_count }}</span>
          <span class="stat-label">Perlu review wajah</span>
          <span class="stat-sub">{{ data.device_alerts.pending }} perangkat pending</span>
        </article>
      </section>

      <section class="card assignment-strip" aria-label="Ringkasan eksekusi penugasan">
        <div class="strip-head">
          <div>
            <h2>Eksekusi penugasan hari ini</h2>
            <p class="meta">Delapan status turunan server, bukan status manual.</p>
          </div>
          <RouterLink to="/admin/schedules" class="secondary">Buka Jadwal</RouterLink>
        </div>
        <div v-if="executionCards.length" class="strip-grid">
          <RouterLink
            v-for="item in executionCards"
            :key="item.status"
            :to="scheduleFilter(item.status)"
            class="strip-item"
            :class="{ zero: item.count === 0 }"
          >
            <strong>{{ item.count }}</strong>
            <span>{{ item.label }}</span>
          </RouterLink>
        </div>
        <p v-else class="meta">
          Ringkasan penugasan belum tersedia.
          <RouterLink to="/admin/schedules">Buka Jadwal</RouterLink>
        </p>
      </section>

      <div class="overview-layout">
        <div class="overview-main">
          <article class="card" :class="{ 'urgent-alert': data.urgent.unacknowledged_count > 0 }" aria-labelledby="overview-urgent-title">
            <div class="urgent-head">
              <div>
                <h2 id="overview-urgent-title">Insiden urgent</h2>
                <p class="meta">{{ data.urgent.active_count }} aktif · {{ data.urgent.unacknowledged_count }} belum ditangani</p>
              </div>
              <RouterLink to="/incidents" class="secondary">Buka semua insiden</RouterLink>
            </div>
            <EmptyState v-if="!groupedUrgentIncidents.length" title="Kosong" message="Tidak ada insiden urgent aktif." />
            <div v-else class="attention-list">
              <RouterLink
                v-for="incident in groupedUrgentIncidents"
                :key="incident.key"
                :to="`/incidents/${incident.latest_id}`"
                class="triage-item attention-item"
              >
                <div class="triage-left">
                  <div class="triage-bar urgent" />
                  <div class="attention-body">
                    <strong class="triage-title">
                      <template v-if="incident.count > 1">{{ incident.count }} SOS</template>
                      <template v-else>{{ incident.title }}</template>
                      <template v-if="incident.reporter_name"> · {{ incident.reporter_name }}</template>
                    </strong>
                    <span class="meta mono">
                      <template v-if="incident.count > 1">Terakhir {{ formatDateTime(incident.latest_at) }}</template>
                      <template v-else>{{ formatDateTime(incident.latest_at) }}</template>
                    </span>
                  </div>
                </div>
                <div class="urgent-actions">
                  <span
                    class="badge"
                    :class="incident.anyMissingRecipient ? 'badge-red urgent-no-recipient' : 'badge-red'"
                  >
                    {{ incident.anyMissingRecipient
                      ? 'Tidak ada penerima'
                      : `Konfirmasi ${incident.recipients_acknowledged}/${incident.recipients_total}` }}
                  </span>
                  <span class="secondary action-link">Tindak lanjut</span>
                </div>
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
                <p class="meta">Sesi yang masih berjalan tetap ditampilkan meski dimulai sebelum hari ini.</p>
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
            <EmptyState v-if="!data.patrol_today.sessions.length" title="Kosong" message="Belum ada sesi patroli hari ini atau yang masih berjalan." />
            <div v-else class="session-list">
              <RouterLink
                v-for="session in data.patrol_today.sessions"
                :key="session.id"
                :to="`/admin/patrol/${session.id}`"
                class="triage-item session-item"
                :class="{ 'stale-patrol': isPatrolStale(session) }"
              >
                <div class="triage-left">
                  <div class="triage-bar" :class="{ important: session.status === 'in_progress', urgent: isPatrolStale(session) }" />
                  <span class="guard-avatar" aria-hidden="true">{{ (session.guard_name ?? '?').slice(0, 1) }}</span>
                  <div class="session-body">
                    <strong class="triage-title">{{ session.guard_name ?? '-' }}</strong>
                    <span class="meta">
                      {{ session.route_name ?? '-' }} · Mulai {{ formatDateTime(session.started_at_server) }}
                      <template v-if="session.completed_at_server"> · Selesai {{ formatDateTime(session.completed_at_server) }}</template>
                    </span>
                    <span v-if="session.status === 'in_progress'" class="meta" :class="{ 'stale-text': isPatrolStale(session) }">
                      Aktivitas terakhir {{ lastActivityLabel(session) }} · Progres {{ patrolProgress(session) }}
                      <template v-if="isPatrolStale(session)"> · Perlu perhatian (>{{ patrolAlertMinutes }} menit tanpa aktivitas)</template>
                    </span>
                  </div>
                </div>
                <span class="badge" :class="isPatrolStale(session) ? 'badge-red' : statusBadgeClass(session.status)">
                  {{ isPatrolStale(session) ? 'Perlu perhatian' : formatStatusLabel(session.status) }}
                </span>
              </RouterLink>
            </div>
          </article>
        </div>

        <div class="overview-aside">
          <article class="card">
            <h2>Petugas online</h2>
            <EmptyState v-if="!data.on_duty.length" title="Kosong" message="Tidak ada petugas yang online saat ini." />
            <ul v-else class="duty-list">
              <li v-for="duty in data.on_duty" :key="duty.id" class="duty-item">
                <span class="guard-avatar" aria-hidden="true">{{ (duty.guard_name ?? '?').slice(0, 1) }}</span>
                <span class="duty-meta">
                  <strong>{{ displayName(duty.guard_name, 'Nama tidak tersedia') }}</strong>
                  <small class="meta">
                    <template v-if="duty.username">{{ duty.username }} · </template>
                    <template v-if="duty.device_name">{{ duty.device_name }} · </template>
                    Terakhir terlihat {{ formatDateTime(duty.last_seen_at) }}
                  </small>
                </span>
                <span class="badge badge-green">Online</span>
              </li>
            </ul>
          </article>

          <article class="card">
            <h2>Perlu perhatian</h2>
            <ul class="attention-rows">
              <li v-if="data.assignment_summary?.by_execution_status.missed > 0">
                <RouterLink :to="scheduleFilter('missed')" class="attention-row">
                  <AlertTriangle class="icon-sm" aria-hidden="true" />
                  <span class="grow">Penugasan terlewat</span>
                  <strong>{{ data.assignment_summary.by_execution_status.missed }}</strong>
                  <ChevronRight class="icon-xs chev" aria-hidden="true" />
                </RouterLink>
              </li>
              <li v-if="data.assignment_summary?.by_execution_status.incomplete > 0">
                <RouterLink :to="scheduleFilter('incomplete')" class="attention-row">
                  <AlertTriangle class="icon-sm" aria-hidden="true" />
                  <span class="grow">Penugasan tidak lengkap</span>
                  <strong>{{ data.assignment_summary.by_execution_status.incomplete }}</strong>
                  <ChevronRight class="icon-xs chev" aria-hidden="true" />
                </RouterLink>
              </li>
              <li v-if="data.assignment_summary?.by_execution_status.not_patrolled > 0">
                <RouterLink :to="scheduleFilter('not_patrolled')" class="attention-row">
                  <AlertTriangle class="icon-sm" aria-hidden="true" />
                  <span class="grow">Patroli tidak dikerjakan</span>
                  <strong>{{ data.assignment_summary.by_execution_status.not_patrolled }}</strong>
                  <ChevronRight class="icon-xs chev" aria-hidden="true" />
                </RouterLink>
              </li>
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
                <MapIcon class="icon-sm" aria-hidden="true" /> Peta & gedung
              </RouterLink>
              <RouterLink to="/incidents" class="quick-link">
                <AlertTriangle class="icon-sm" aria-hidden="true" /> Insiden
              </RouterLink>
              <RouterLink to="/admin/patrol" class="quick-link">
                <Route class="icon-sm" aria-hidden="true" /> Patroli
              </RouterLink>
              <RouterLink to="/admin/duty" class="quick-link">
                <UserCheck class="icon-sm" aria-hidden="true" /> Personel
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

    <footer class="dashboard-footer">
      <span class="meta">Aplikasi Android TVRI Security untuk Admin dan Security.</span>
      <ApkDownloadLink />
    </footer>
  </main>
</template>

<style scoped>
.kpi-grid {
  display: grid;
  grid-template-columns: repeat(5, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 16px;
}
.stat-card.alert {
  border-color: var(--glass-border-color);
  box-shadow: inset 2px 0 0 var(--sem-red);
}
.stat-card.alert .stat-value {
  color: var(--sem-red);
}
.overview-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 320px;
  gap: 16px;
  align-items: start;
}
.dashboard-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-top: 16px;
  padding: 12px 0 0;
  border-top: 1px solid var(--divider-color);
}
.overview-main {
  display: grid;
  gap: 16px;
  min-width: 0;
}
.overview-aside {
  position: sticky;
  top: 12px;
  display: grid;
  gap: 16px;
  min-width: 0;
}
.urgent-alert {
  border-color: var(--glass-border-color);
}
.urgent-head { display:flex; align-items:flex-start; justify-content:space-between; gap:12px; flex-wrap:wrap; }
.urgent-actions { display:flex; align-items:center; gap:8px; flex-wrap:wrap; justify-content:flex-end; }
.action-link { pointer-events:none; }
.urgent-no-recipient {
  background: var(--sem-red);
  color: #fff;
  border-color: var(--sem-red);
  font-weight: 700;
}
.stale-patrol {
  background: color-mix(in srgb, var(--sem-red) 6%, transparent);
}
.stale-text {
  color: var(--sem-red);
  font-weight: 500;
}
.attention-list,
.session-list {
  display: grid;
  margin-top: 8px;
}
.attention-body,
.session-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.guard-avatar {
  flex: 0 0 auto;
  width: 32px;
  height: 32px;
  border-radius: 8px;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 11px;
  font-weight: 500;
  color: var(--text-primary);
}
.patrol-head {
  display: grid;
  gap: 8px;
  margin-bottom: 4px;
}
.progress-track {
  height: 6px;
  border-radius: 3px;
  background: var(--glass-input);
  overflow: hidden;
}
.progress-fill {
  height: 100%;
  border-radius: 3px;
  background: var(--sem-green);
}
.duty-list {
  list-style: none;
  margin: 8px 0 0;
  padding: 0;
  display: grid;
  gap: 8px;
}
.duty-item {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
}
.duty-meta {
  display: grid;
  min-width: 0;
  flex: 1;
}
.duty-meta strong {
  font-weight: 500;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.attention-rows {
  list-style: none;
  margin: 6px 0 0;
  padding: 0;
  display: grid;
  gap: 2px;
}
.attention-row {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 7px 8px;
  border-radius: 6px;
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
.attention-row strong {
  font-weight: 500;
  font-variant-numeric: tabular-nums;
}
.quick-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 4px;
  margin-top: 8px;
}
.quick-link {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 7px 8px;
  border-radius: 6px;
  border: 1px solid transparent;
  background: transparent;
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 500;
  text-decoration: none;
}
.quick-link:hover {
  color: var(--text-primary);
  background: var(--glass-hover);
  text-decoration: none;
}
@media (max-width: 1100px) {
  .kpi-grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }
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
.assignment-strip {
  display: grid;
  gap: 8px;
  margin-bottom: 16px;
}
.strip-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}
.strip-head h2 {
  margin: 0 0 2px;
}
.strip-grid {
  display: grid;
  grid-template-columns: repeat(8, minmax(0, 1fr));
  gap: 4px;
}
.strip-item {
  display: grid;
  gap: 1px;
  padding: 6px 8px;
  border: 1px solid transparent;
  border-radius: 6px;
  background: transparent;
  color: var(--text-secondary);
  text-decoration: none;
}
.strip-item:hover {
  color: var(--text-primary);
  background: var(--glass-hover);
  text-decoration: none;
}
.strip-item.zero {
  opacity: 0.45;
}
.strip-item strong {
  font-size: 17px;
  font-weight: 500;
  color: var(--text-primary);
  font-variant-numeric: tabular-nums;
}
.strip-item span {
  font-size: 11px;
  line-height: 1.2;
}
@media (max-width: 900px) {
  .strip-grid {
    grid-template-columns: repeat(4, minmax(0, 1fr));
  }
}
@media (max-width: 520px) {
  .strip-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
