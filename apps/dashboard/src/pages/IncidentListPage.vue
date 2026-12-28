<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { RouterLink } from 'vue-router';
import { RefreshCw, Search } from '@lucide/vue';
import { listIncidents, type Incident } from '../api/incidents';
import { formatDateTime } from '../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../lib/status';
import { INCIDENT_LIST_REFRESH_MS } from '../lib/refreshCadence';
import PageTopbar from '../components/layout/PageTopbar.vue';
import AuthorizedImage from '../components/media/AuthorizedImage.vue';
import EmptyState from '../components/state/EmptyState.vue';
import ErrorState from '../components/state/ErrorState.vue';
import LoadingState from '../components/state/LoadingState.vue';

const STATUS_FILTERS = [
  { value: '', label: 'Semua' },
  { value: 'submitted', label: 'Terkirim' },
  { value: 'verified', label: 'Diterima' },
  { value: 'in_progress', label: 'Dalam proses' },
  { value: 'resolved', label: 'Selesai' },
  { value: 'closed', label: 'Ditutup' },
  { value: 'rejected', label: 'Ditolak' },
];

const incidents = ref<Incident[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const listStatus = ref('');
const query = ref('');
const lastUpdated = ref<Date | null>(null);
const page = ref(1);
const pageSize = 20;
let refreshTimer: ReturnType<typeof setInterval> | undefined;

async function load(silent = false) {
  if (!silent) loading.value = true;
  error.value = null;
  try {
    incidents.value = await listIncidents();
    lastUpdated.value = new Date();
  } catch {
    error.value = 'Tidak bisa memuat insiden.';
  } finally {
    if (!silent) loading.value = false;
  }
}
onMounted(() => {
  load();
  refreshTimer = setInterval(() => {
    if (document.visibilityState === 'visible') load(true);
  }, INCIDENT_LIST_REFRESH_MS);
});
onUnmounted(() => clearInterval(refreshTimer));

const urgentCount = computed(() =>
  incidents.value.filter(
    (i) => i.priority?.code === 'urgent' && !['resolved', 'closed', 'rejected'].includes(i.status),
  ).length,
);

const inProgressCount = computed(() =>
  incidents.value.filter((i) => i.status === 'in_progress').length,
);

const resolvedCount = computed(() =>
  incidents.value.filter((i) => i.status === 'resolved' || i.status === 'closed').length,
);

function countFor(value: string): number {
  if (!value) return incidents.value.length;
  return incidents.value.filter((i) => i.status === value).length;
}

const filteredIncidents = computed(() => {
  const q = query.value.trim().toLowerCase();
  return incidents.value.filter((i) => {
    if (listStatus.value && i.status !== listStatus.value) return false;
    if (!q) return true;
    return (
      i.title.toLowerCase().includes(q) ||
      (i.report_number ?? '').toLowerCase().includes(q) ||
      (i.reporter?.name ?? '').toLowerCase().includes(q) ||
      (i.category?.name ?? '').toLowerCase().includes(q) ||
      (i.room?.name ?? '').toLowerCase().includes(q)
    );
  });
});

const totalPages = computed(() => Math.max(1, Math.ceil(filteredIncidents.value.length / pageSize)));
const pagedIncidents = computed(() => {
  const start = (page.value - 1) * pageSize;
  return filteredIncidents.value.slice(start, start + pageSize);
});

const groupedIncidents = computed(() => {
  const groups = new Map<string, Incident[]>();
  for (const incident of pagedIncidents.value) {
    const key = incident.received_at_server
      ? new Date(incident.received_at_server).toLocaleDateString('id-ID', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })
      : 'Tanggal tidak diketahui';
    const list = groups.get(key) ?? [];
    list.push(incident);
    groups.set(key, list);
  }
  return [...groups.entries()].map(([label, items]) => ({ label, items }));
});

function firstImagePath(i: Incident): string | null {
  const att = i.attachments?.find(
    (a) => a.media?.mime_type?.startsWith('image/') && a.media.download_path,
  );
  return att?.media?.download_path ?? null;
}

function incidentTitle(i: Incident): string {
  if (i.title === 'SOS: butuh bantuan') {
    const parts = ['SOS: butuh bantuan'];
    if (i.reporter?.name) parts.push(i.reporter.name);
    if (i.room?.name) parts.push(i.room.name);
    return parts.join(' · ');
  }
  return i.title;
}

function resetFilters() {
  listStatus.value = '';
  query.value = '';
  page.value = 1;
}

function setStatusFilter(value: string) {
  listStatus.value = value;
  page.value = 1;
}
</script>

<template>
  <main>
    <PageTopbar title="Insiden" subtitle="Ringkasan triage dan tindak lanjut" />

    <section class="incident-stats" aria-label="Ringkasan insiden">
      <div class="stat-card card" :class="{ alert: urgentCount > 0 }">
        <span class="stat-value">{{ urgentCount }}</span>
        <span class="stat-label">Urgent aktif</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ incidents.length }}</span>
        <span class="stat-label">Total insiden</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ inProgressCount }}</span>
        <span class="stat-label">Dalam proses</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ resolvedCount }}</span>
        <span class="stat-label">Selesai / ditutup</span>
      </div>
    </section>

    <section class="workspace">
      <div class="incident-panel card" aria-label="Daftar insiden">
        <div class="incident-toolbar">
          <label class="status-filter">
            <span class="visually-hidden">Filter status insiden</span>
            <select v-model="listStatus" class="status-select" aria-label="Filter status insiden" @change="page = 1">
              <option v-for="f in STATUS_FILTERS" :key="f.value || 'all'" :value="f.value">
                {{ f.label }} ({{ countFor(f.value) }})
              </option>
            </select>
          </label>
          <label class="incident-search search-input">
            <Search class="icon-sm" aria-hidden="true" />
            <input
              v-model="query"
              type="search"
              placeholder="Cari judul, nomor, pelapor…"
              aria-label="Cari insiden"
              @input="page = 1"
            />
          </label>
          <div class="toolbar-right">
            <span v-if="lastUpdated" class="meta mono updated-at">Diperbarui {{ lastUpdated.toLocaleTimeString('id-ID') }}</span>
            <button
              type="button"
              class="secondary"
              :disabled="!listStatus && !query"
              @click="resetFilters"
            >
              Atur ulang
            </button>
            <button type="button" class="secondary" :disabled="loading" @click="load()">
              <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
            </button>
          </div>
        </div>

        <LoadingState v-if="loading && !incidents.length" />
        <ErrorState v-else-if="error" :message="error" @retry="load()" />
        <EmptyState
          v-else-if="!filteredIncidents.length"
          title="Tidak ada insiden"
          message="Tidak ada insiden yang cocok dengan filter ini."
        />
        <div v-else>
          <section v-for="group in groupedIncidents" :key="group.label" class="incident-group">
            <h2 class="group-title">{{ group.label }}</h2>
            <RouterLink v-for="i in group.items" :key="i.id" class="triage-item" :to="`/incidents/${i.id}`">
              <div class="triage-left">
                <div
                  class="triage-bar"
                  :class="{
                    urgent: i.priority?.code === 'urgent',
                    important: i.priority?.code === 'high',
                  }"
                />
                <AuthorizedImage
                  v-if="firstImagePath(i)"
                  :path="firstImagePath(i)"
                  :alt="i.title"
                  class="triage-thumb"
                />
                <div class="triage-body">
                  <span class="mono triage-code">{{ i.report_number || 'Belum bernomor' }}</span>
                  <strong class="triage-title">{{ incidentTitle(i) }}</strong>
                  <span class="triage-guard">
                    {{ i.reporter?.name || 'Pelapor tidak diketahui' }}
                    <template v-if="i.received_at_server"> · {{ formatDateTime(i.received_at_server) }}</template>
                    <template v-if="i.category"> · {{ i.category.name }}</template>
                    <template v-else-if="i.room"> · {{ i.room.name }}</template>
                  </span>
                </div>
              </div>
              <span class="triage-badges">
                <span
                  v-if="i.priority?.code === 'urgent' || i.priority?.code === 'high'"
                  class="badge"
                  :class="statusBadgeClass(i.priority?.code)"
                >
                  {{ i.priority?.name }}
                </span>
                <span
                  v-if="(i.recipients_total ?? 0) > 0"
                  class="badge badge-blue"
                >
                  Konfirmasi {{ i.recipients_acknowledged ?? 0 }}/{{ i.recipients_total }}
                </span>
                <span
                  v-else-if="i.priority?.code === 'urgent'"
                  class="badge badge-red no-recipient"
                >
                  Tidak ada penerima
                </span>
                <span class="badge" :class="statusBadgeClass(i.status)">{{ formatStatusLabel(i.status) }}</span>
              </span>
            </RouterLink>
          </section>
          <div v-if="totalPages > 1" class="pager" aria-label="Paginasi insiden">
            <button type="button" class="secondary" :disabled="page <= 1" @click="page -= 1">Sebelumnya</button>
            <span class="meta">Halaman {{ page }} / {{ totalPages }} ({{ filteredIncidents.length }} insiden)</span>
            <button type="button" class="secondary" :disabled="page >= totalPages" @click="page += 1">Berikutnya</button>
          </div>
        </div>
      </div>
    </section>
  </main>
</template>

<style scoped>
.incident-stats {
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
.incident-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 10px;
  padding: 12px;
  border-bottom: 1px solid var(--divider-color);
}
.status-filter {
  flex: 0 1 190px;
  min-width: 160px;
}
.incident-search {
  flex: 0 1 280px;
  max-width: 320px;
}
.toolbar-right {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-shrink: 0;
  margin-left: auto;
}
.updated-at {
  white-space: nowrap;
}
.visually-hidden {
  position: absolute;
  width: 1px;
  height: 1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  white-space: nowrap;
}
.triage-body {
  display: grid;
  min-width: 0;
}
.triage-thumb {
  width: 56px;
  height: 56px;
  flex: 0 0 auto;
  object-fit: cover;
  border-radius: 10px;
  border: 1px solid var(--glass-border-color);
  background: var(--glass-input);
}
.triage-badges {
  display: flex;
  gap: 6px;
  flex-wrap: wrap;
  justify-content: flex-end;
  flex-shrink: 0;
}
.no-recipient {
  background: var(--sem-red);
  color: #fff;
  border-color: var(--sem-red);
  font-weight: 700;
}
.incident-group + .incident-group { border-top: 1px solid var(--divider-color); }
.group-title {
  margin: 0;
  padding: 10px 14px 6px;
  font-size: 12px;
  font-weight: 600;
  color: var(--text-muted);
  text-transform: capitalize;
}
.pager {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 12px 14px;
  border-top: 1px solid var(--divider-color);
}
@media (max-width: 900px) {
  .incident-toolbar {
    flex-wrap: wrap;
  }
  .incident-search {
    flex: 1 1 100%;
    max-width: none;
    order: 3;
  }
  .toolbar-right {
    width: 100%;
    justify-content: flex-end;
    order: 4;
  }
}
@media (max-width: 640px) {
  .status-filter { flex: 1 1 100%; }
  .updated-at { display: none; }
}
@media (max-width: 760px) {
  .incident-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
