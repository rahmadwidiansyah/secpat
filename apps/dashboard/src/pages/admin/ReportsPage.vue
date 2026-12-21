<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { Download } from '@lucide/vue';
import * as admin from '../../api/admin';
import {
  defaultReportRange,
  downloadOperationsCsv,
  getOperationsReport,
  type OperationsReport,
  type ReportFilters,
} from '../../api/reports';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';
import { executionStatusBadgeClass, executionStatusLabel } from '../../lib/assignmentStatus';
import { watchMessageToast } from '../../composables/useToast';

type Option = { id: string; code?: string; name: string; username?: string };

const range = defaultReportRange();
const filters = ref({
  from: range.from,
  to: range.to,
  group_by: 'day',
  building_id: '',
  route_id: '',
  guard_user_id: '',
});
const buildings = ref<Option[]>([]);
const routes = ref<Option[]>([]);
const guards = ref<Option[]>([]);
const report = ref<OperationsReport | null>(null);
const appliedFilters = ref<ReportFilters | null>(null);
const loading = ref(false);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
watchMessageToast(message, true);

const maxCategory = computed(() =>
  Math.max(1, ...(report.value?.incidents_by_category ?? []).map((i) => i.count)),
);
const maxPriority = computed(() =>
  Math.max(1, ...(report.value?.incidents_by_priority ?? []).map((i) => i.count)),
);

const PRIORITY_LABELS: Record<string, string> = {
  urgent: 'Urgent',
  high: 'Tinggi',
  medium: 'Sedang',
  low: 'Rendah',
};

function priorityLabel(priority: string): string {
  return PRIORITY_LABELS[priority.toLowerCase()] ?? priority;
}

onMounted(async () => {
  const [buildingList, routeList, guardList] = await Promise.allSettled([
    admin.list('/admin/buildings', { per_page: 200 }),
    admin.list('/admin/routes', { per_page: 200 }),
    admin.list('/admin/guards', { status: 'active', per_page: 100 }),
  ]);
  if (buildingList.status === 'fulfilled') buildings.value = buildingList.value;
  if (routeList.status === 'fulfilled') routes.value = routeList.value;
  if (guardList.status === 'fulfilled') guards.value = guardList.value;
});

function activeFilters(): ReportFilters {
  const result: ReportFilters = { from: filters.value.from, to: filters.value.to };
  if (filters.value.group_by) result.group_by = filters.value.group_by;
  if (filters.value.building_id) result.building_id = filters.value.building_id;
  if (filters.value.route_id) result.route_id = filters.value.route_id;
  if (filters.value.guard_user_id) result.guard_user_id = filters.value.guard_user_id;
  return result;
}

async function load() {
  loading.value = true;
  error.value = null;
  message.value = null;
  const params = activeFilters();
  try {
    report.value = await getOperationsReport(params);
    appliedFilters.value = params;
  } catch (cause: any) {
    error.value =
      Object.values(cause?.response?.data?.errors ?? {}).flat().join(' ') ||
      cause?.response?.data?.message ||
      'Tidak bisa memuat laporan.';
  } finally {
    loading.value = false;
  }
}

async function exportCsv() {
  if (!appliedFilters.value) return;
  message.value = null;
  try {
    const blob = await downloadOperationsCsv(appliedFilters.value);
    const url = URL.createObjectURL(blob);
    const anchor = document.createElement('a');
    anchor.href = url;
    anchor.download = `operations-${filters.value.from}-${filters.value.to}.csv`;
    anchor.click();
    URL.revokeObjectURL(url);
  } catch {
    message.value = 'Gagal mengunduh CSV.';
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Laporan" subtitle="Rekap kepatuhan patroli, kunjungan checkpoint, dan statistik insiden" />

    <form class="card filter-bar" @submit.prevent="load">
      <label class="filter-field">
        Dari
        <input v-model="filters.from" type="date" required />
      </label>
      <label class="filter-field">
        Sampai
        <input v-model="filters.to" type="date" required />
      </label>
      <label class="filter-field">
        Kelompokkan
        <select v-model="filters.group_by">
          <option value="day">Hari</option>
          <option value="week">Minggu</option>
          <option value="month">Bulan</option>
        </select>
      </label>
      <label class="filter-field">
        Gedung
        <select v-model="filters.building_id">
          <option value="">Semua gedung</option>
          <option v-for="building in buildings" :key="building.id" :value="building.id">
            {{ building.code }} · {{ building.name }}
          </option>
        </select>
      </label>
      <label class="filter-field">
        Rute
        <select v-model="filters.route_id">
          <option value="">Semua rute</option>
          <option v-for="route in routes" :key="route.id" :value="route.id">
            {{ route.code }} · {{ route.name }}
          </option>
        </select>
      </label>
      <label class="filter-field">
        Satpam
        <select v-model="filters.guard_user_id">
          <option value="">Semua satpam</option>
          <option v-for="guard in guards" :key="guard.id" :value="guard.id">
            {{ guard.name }} ({{ guard.username }})
          </option>
        </select>
      </label>
      <div class="report-actions">
        <button type="submit" class="primary" :disabled="loading">Terapkan</button>
        <button type="button" class="secondary" :disabled="!appliedFilters || loading" @click="exportCsv">
          <Download class="icon-xs" aria-hidden="true" /> Ekspor CSV
        </button>
      </div>
    </form>

    <p v-if="message" role="alert" class="notice error">{{ message }}</p>
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!report" title="Belum ada laporan" message="Pilih rentang tanggal lalu terapkan." />

    <template v-else>
      <section class="kpi-grid" aria-label="Ringkasan laporan">
        <article class="stat-card card">
          <span class="stat-value">{{ report.summary.completion_rate }}%</span>
          <span class="stat-label">Kepatuhan penyelesaian</span>
          <span class="stat-sub">{{ report.summary.completed_sessions }} dari {{ report.summary.patrol_sessions }} sesi</span>
        </article>
        <article class="stat-card card">
          <span class="stat-value">{{ report.summary.checkpoint_visit_rate }}%</span>
          <span class="stat-label">Kunjungan checkpoint</span>
          <span class="stat-sub">{{ report.summary.checkpoints_visited }} dari {{ report.summary.checkpoints_expected }}</span>
        </article>
        <article class="stat-card card">
          <span class="stat-value">{{ report.summary.incidents }}</span>
          <span class="stat-label">Total insiden</span>
          <span class="stat-sub">{{ report.summary.resolved_incidents }} selesai atau ditutup</span>
        </article>
        <article class="stat-card card">
          <span class="stat-value">{{ report.summary.avg_resolution_minutes }} mnt</span>
          <span class="stat-label">Rata-rata penyelesaian</span>
          <span class="stat-sub">{{ report.summary.sequence_violations }} pelanggaran urutan</span>
        </article>
      </section>

      <section class="card report-section" aria-labelledby="execution-title">
        <h2 id="execution-title">Eksekusi penugasan</h2>
        <p class="meta">Target putaran, capaian, status turunan server, dan alasan force-complete bila ada.</p>
        <EmptyState v-if="!report.assignment_execution?.rows?.length" title="Kosong" message="Tidak ada penugasan pada rentang ini." />
        <div v-else class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Satpam</th>
                <th>Rute</th>
                <th>Status</th>
                <th>Target</th>
                <th>Selesai</th>
                <th>Sesi</th>
                <th>Force-complete</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in report.assignment_execution.rows" :key="row.assignment_id">
                <td><strong>{{ row.guard }}</strong></td>
                <td class="mono">{{ row.route }}</td>
                <td><span class="badge" :class="executionStatusBadgeClass(row.execution_status)">{{ executionStatusLabel(row.execution_status) }}</span></td>
                <td class="mono">{{ row.target_rounds }}</td>
                <td class="mono">{{ row.completed_rounds }}</td>
                <td class="mono">{{ row.patrol_sessions }}</td>
                <td>{{ row.force_complete_reason || '-' }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="card report-section" aria-labelledby="period-title">
        <h2 id="period-title">Per periode</h2>
        <EmptyState v-if="!report.by_period.length" title="Kosong" message="Tidak ada data pada rentang ini." />
        <div v-else class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Periode</th>
                <th>Sesi</th>
                <th>Selesai</th>
                <th>Kepatuhan</th>
                <th>Checkpoint</th>
                <th>Kunjungan</th>
                <th>Insiden</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in report.by_period" :key="row.period">
                <td class="mono">{{ row.period }}</td>
                <td class="mono">{{ row.patrol_sessions }}</td>
                <td class="mono">{{ row.completed_sessions }}</td>
                <td><span class="badge badge-blue mono">{{ row.completion_rate }}%</span></td>
                <td class="mono">{{ row.checkpoints_expected }}</td>
                <td><span class="badge badge-green mono">{{ row.checkpoint_visit_rate }}%</span></td>
                <td class="mono">{{ row.incidents }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="card report-section" aria-labelledby="guard-title">
        <h2 id="guard-title">Per satpam</h2>
        <EmptyState v-if="!report.by_guard.length" title="Kosong" message="Tidak ada data satpam." />
        <div v-else class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Satpam</th>
                <th>Penugasan</th>
                <th>Sesi</th>
                <th>Selesai</th>
                <th>Kepatuhan</th>
                <th>Insiden</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in report.by_guard" :key="row.guard_user_id">
                <td><strong>{{ row.name ?? row.guard_user_id }}</strong></td>
                <td class="mono">{{ row.assignments }}</td>
                <td class="mono">{{ row.patrol_sessions }}</td>
                <td class="mono">{{ row.completed_sessions }}</td>
                <td><span class="badge badge-blue mono">{{ row.completion_rate }}%</span></td>
                <td class="mono">{{ row.incidents }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="card report-section" aria-labelledby="route-title">
        <h2 id="route-title">Per rute</h2>
        <EmptyState v-if="!report.by_route.length" title="Kosong" message="Tidak ada data rute." />
        <div v-else class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Rute</th>
                <th>Jadwal</th>
                <th>Sesi</th>
                <th>Selesai</th>
                <th>Kepatuhan</th>
                <th>Kunjungan</th>
                <th>Insiden</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in report.by_route" :key="row.route_id">
                <td>
                  <span class="mono">{{ row.code ?? row.route_id }}</span> {{ row.name ?? '' }}
                </td>
                <td class="mono">{{ row.schedules }}</td>
                <td class="mono">{{ row.patrol_sessions }}</td>
                <td class="mono">{{ row.completed_sessions }}</td>
                <td><span class="badge badge-blue mono">{{ row.completion_rate }}%</span></td>
                <td><span class="badge badge-green mono">{{ row.checkpoint_visit_rate }}%</span></td>
                <td class="mono">{{ row.incidents }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="breakdown-grid" aria-label="Rincian insiden">
        <article class="card">
          <h2>Insiden per kategori</h2>
          <EmptyState v-if="!report.incidents_by_category.length" title="Kosong" message="Tidak ada insiden." />
          <ul v-else class="breakdown-list">
            <li v-for="item in report.incidents_by_category" :key="item.category" class="breakdown-row">
              <span class="breakdown-label">{{ item.category }}</span>
              <span class="breakdown-bar"><i :style="{ width: `${Math.round((item.count / maxCategory) * 100)}%` }" /></span>
              <strong class="mono breakdown-count">{{ item.count }}</strong>
            </li>
          </ul>
        </article>
        <article class="card">
          <h2>Insiden per prioritas</h2>
          <EmptyState v-if="!report.incidents_by_priority.length" title="Kosong" message="Tidak ada insiden." />
          <ul v-else class="breakdown-list">
            <li v-for="item in report.incidents_by_priority" :key="item.priority" class="breakdown-row">
              <span class="breakdown-label">{{ priorityLabel(item.priority) }}</span>
              <span class="breakdown-bar"><i :style="{ width: `${Math.round((item.count / maxPriority) * 100)}%` }" /></span>
              <strong class="mono breakdown-count">{{ item.count }}</strong>
            </li>
          </ul>
        </article>
      </section>
    </template>
  </main>
</template>

<style scoped>
.report-actions {
  display: flex;
  gap: 8px;
  margin-left: auto;
  flex-wrap: wrap;
}
.kpi-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.report-section {
  margin-bottom: 12px;
}
.breakdown-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}
.breakdown-list {
  list-style: none;
  margin: 10px 0 0;
  padding: 0;
  display: grid;
  gap: 10px;
}
.breakdown-row {
  display: flex;
  align-items: center;
  gap: 12px;
  min-width: 0;
}
.breakdown-label {
  flex: 0 1 130px;
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 12.5px;
  color: var(--text-secondary);
}
.breakdown-bar {
  flex: 1;
  height: 8px;
  border-radius: 999px;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  overflow: hidden;
  min-width: 60px;
}
.breakdown-bar i {
  display: block;
  height: 100%;
  border-radius: 999px;
  background: var(--sem-blue);
}
.breakdown-count {
  flex: 0 0 auto;
  min-width: 28px;
  text-align: right;
}
@media (max-width: 1024px) {
  .breakdown-grid {
    grid-template-columns: 1fr;
  }
}
@media (max-width: 760px) {
  .kpi-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
