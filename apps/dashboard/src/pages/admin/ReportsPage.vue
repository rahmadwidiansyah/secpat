<script setup lang="ts">
import { onMounted, ref } from 'vue';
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
    <PageTopbar title="Laporan operasional" subtitle="Rekap kepatuhan patroli, kunjungan checkpoint, dan statistik insiden" />

    <form class="card filters" @submit.prevent="load">
      <label>Dari<input v-model="filters.from" type="date" required /></label>
      <label>Sampai<input v-model="filters.to" type="date" required /></label>
      <label>
        Kelompokkan
        <select v-model="filters.group_by">
          <option value="day">Hari</option>
          <option value="week">Minggu</option>
          <option value="month">Bulan</option>
        </select>
      </label>
      <label>
        Gedung
        <select v-model="filters.building_id">
          <option value="">Semua gedung</option>
          <option v-for="building in buildings" :key="building.id" :value="building.id">
            {{ building.code }} — {{ building.name }}
          </option>
        </select>
      </label>
      <label>
        Rute
        <select v-model="filters.route_id">
          <option value="">Semua rute</option>
          <option v-for="route in routes" :key="route.id" :value="route.id">
            {{ route.code }} — {{ route.name }}
          </option>
        </select>
      </label>
      <label>
        Satpam
        <select v-model="filters.guard_user_id">
          <option value="">Semua satpam</option>
          <option v-for="guard in guards" :key="guard.id" :value="guard.id">
            {{ guard.name }} ({{ guard.username }})
          </option>
        </select>
      </label>
      <div class="actions">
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
        <article class="kpi">
          <span class="kpi-label">Kepatuhan penyelesaian</span>
          <strong>{{ report.summary.completion_rate }}%</strong>
          <small>{{ report.summary.completed_sessions }} dari {{ report.summary.patrol_sessions }} sesi</small>
        </article>
        <article class="kpi">
          <span class="kpi-label">Kunjungan checkpoint</span>
          <strong>{{ report.summary.checkpoint_visit_rate }}%</strong>
          <small>{{ report.summary.checkpoints_visited }} dari {{ report.summary.checkpoints_expected }}</small>
        </article>
        <article class="kpi">
          <span class="kpi-label">Total insiden</span>
          <strong>{{ report.summary.incidents }}</strong>
          <small>{{ report.summary.resolved_incidents }} resolved/closed</small>
        </article>
        <article class="kpi">
          <span class="kpi-label">Rata-rata penyelesaian</span>
          <strong>{{ report.summary.avg_resolution_minutes }} mnt</strong>
          <small>{{ report.summary.sequence_violations }} pelanggaran urutan</small>
        </article>
      </section>

      <section class="card" aria-labelledby="period-title">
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

      <section class="card" aria-labelledby="guard-title">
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

      <section class="card" aria-labelledby="route-title">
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

      <section class="panel-grid" aria-label="Rincian insiden">
        <article class="card">
          <h2>Insiden per kategori</h2>
          <EmptyState v-if="!report.incidents_by_category.length" title="Kosong" message="Tidak ada insiden." />
          <ul v-else class="stack">
            <li v-for="item in report.incidents_by_category" :key="item.category">
              <span class="grow">{{ item.category }}</span>
              <strong class="mono">{{ item.count }}</strong>
            </li>
          </ul>
        </article>
        <article class="card">
          <h2>Insiden per prioritas</h2>
          <EmptyState v-if="!report.incidents_by_priority.length" title="Kosong" message="Tidak ada insiden." />
          <ul v-else class="stack">
            <li v-for="item in report.incidents_by_priority" :key="item.priority">
              <span class="grow">{{ item.priority }}</span>
              <strong class="mono">{{ item.count }}</strong>
            </li>
          </ul>
        </article>
      </section>
    </template>
  </main>
</template>
