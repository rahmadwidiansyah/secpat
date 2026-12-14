<script setup lang="ts">
import { onMounted, onUnmounted, ref } from 'vue';
import { RefreshCw } from '@lucide/vue';
import * as admin from '../../api/admin';
import { startVisiblePolling } from '../../lib/polling';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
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

async function load(silent = false) {
  if (!silent) loading.value = true;
  error.value = null;
  try {
    rows.value = await admin.list(
      '/admin/duty-sessions',
      statusFilter.value ? { status: statusFilter.value } : undefined,
    );
  } catch {
    error.value = 'Tidak bisa memuat sesi tugas.';
  } finally {
    if (!silent) loading.value = false;
  }
}

let stopPolling: (() => void) | undefined;

onMounted(() => {
  // Polling senyap supaya tabel tetap terbarui tanpa spinner tiap 30 detik.
  stopPolling = startVisiblePolling(() => load(true), 30_000);
  void load();
});

onUnmounted(() => stopPolling?.());
</script>

<template>
  <main>
    <PageTopbar title="Duty monitor" subtitle="Riwayat check-in dan check-out satpam bertugas">
      <template #actions>
        <button type="button" class="secondary" :disabled="loading" @click="load()">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <div class="filters">
      <label>
        Status sesi
        <select v-model="statusFilter" @change="load()">
          <option value="">Semua status</option>
          <option value="active">Aktif</option>
          <option value="completed">Selesai</option>
        </select>
      </label>
    </div>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada sesi tugas." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Satpam</th>
            <th>Rute</th>
            <th>Perangkat</th>
            <th>Status</th>
            <th>Check-in</th>
            <th>Check-out</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="d in rows" :key="d.id">
            <td>
              <strong>{{ d.guard_user?.name ?? d.guard_user_id }}</strong>
              <span v-if="d.guard_user?.username" class="field-help mono" style="display:block;">
                {{ d.guard_user.username }}
              </span>
            </td>
            <td>
              <template v-if="d.assignment?.route">
                <span class="mono">{{ d.assignment.route.code }}</span> {{ d.assignment.route.name }}
              </template>
              <span v-else class="meta">-</span>
            </td>
            <td>{{ d.device?.device_name ?? '-' }}</td>
            <td>
              <span class="badge" :class="statusBadgeClass(d.status)">
                {{ formatStatusLabel(d.status) }}
              </span>
            </td>
            <td class="mono">{{ formatDateTime(d.check_in_server_at) }}</td>
            <td class="mono">{{ formatDateTime(d.check_out_server_at) }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </main>
</template>
