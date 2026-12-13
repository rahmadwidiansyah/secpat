<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { RouterLink } from 'vue-router';
import { RefreshCw } from '@lucide/vue';
import { listIncidents, type Incident } from '../api/incidents';
import { formatDateTime } from '../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../lib/status';
import PageTopbar from '../components/layout/PageTopbar.vue';
import EmptyState from '../components/state/EmptyState.vue';
import ErrorState from '../components/state/ErrorState.vue';
import LoadingState from '../components/state/LoadingState.vue';

const incidents = ref<Incident[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const listStatus = ref('');
const lastUpdated = ref<Date | null>(null);
let refreshTimer: ReturnType<typeof setInterval> | undefined;

async function load(silent = false) {
  if (!silent) loading.value = true;
  error.value = null;
  try {
    incidents.value = await listIncidents(listStatus.value || undefined);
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
  }, 15000);
});
onUnmounted(() => clearInterval(refreshTimer));

const urgentCount = computed(() =>
  incidents.value.filter(
    (i) => i.priority?.code === 'urgent' && !['resolved', 'closed', 'rejected'].includes(i.status),
  ).length,
);
</script>

<template>
  <main>
    <PageTopbar title="Incident operations" subtitle="Ringkasan triage dan tindak lanjut">
      <template #actions>
        <span class="urgent-count badge" :class="urgentCount > 0 ? 'badge-red' : 'badge-neutral'">
          <strong>{{ urgentCount }}</strong> Urgent aktif
        </span>
      </template>
    </PageTopbar>

    <section class="workspace">
      <div class="incident-panel" aria-label="Daftar insiden">
        <div class="incident-toolbar">
          <div style="width: 220px; max-width: 100%;">
            <label class="field-label" for="incident-status-filter">Status</label>
            <select id="incident-status-filter" v-model="listStatus" class="input-ctrl" @change="load()">
              <option value="">Semua</option>
              <option value="submitted">Terkirim</option>
              <option value="verified">Diterima</option>
              <option value="in_progress">Dalam proses</option>
              <option value="resolved">Selesai</option>
              <option value="closed">Ditutup</option>
              <option value="rejected">Ditolak</option>
            </select>
          </div>
          <span v-if="lastUpdated" class="meta mono">Diperbarui {{ lastUpdated.toLocaleTimeString('id-ID') }}</span>
          <button type="button" class="secondary" :disabled="loading" @click="load()">
            <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
          </button>
        </div>

        <LoadingState v-if="loading" />
        <ErrorState v-else-if="error" :message="error" @retry="load()" />
        <EmptyState v-else-if="!incidents.length" title="Tidak ada insiden" message="Belum ada insiden yang cocok." />
        <div v-else>
          <RouterLink v-for="i in incidents" :key="i.id" class="triage-item" :to="`/incidents/${i.id}`">
            <div class="triage-left">
              <div
                class="triage-bar"
                :class="{
                  urgent: i.priority?.code === 'urgent',
                  important: i.priority?.code === 'high',
                }"
              />
              <div>
                <span class="mono triage-code">{{ i.report_number || 'Belum bernomor' }}</span>
                <strong class="triage-title">{{ i.title }}</strong>
                <span class="triage-guard">
                  {{ i.reporter?.name || 'Pelapor tidak diketahui' }}
                  <template v-if="i.received_at_server"> · {{ formatDateTime(i.received_at_server) }}</template>
                </span>
              </div>
            </div>
            <span class="badge" :class="statusBadgeClass(i.status)">{{ formatStatusLabel(i.status) }}</span>
          </RouterLink>
        </div>
      </div>
    </section>
  </main>
</template>
