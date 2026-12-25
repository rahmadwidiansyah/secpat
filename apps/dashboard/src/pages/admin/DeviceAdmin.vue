<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RefreshCw, Search, Smartphone } from '@lucide/vue';
import * as admin from '../../api/admin';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import { watchMessageToast } from '../../composables/useToast';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type Device = {
  id: string;
  user?: { id: string; name: string; username: string };
  user_id: string;
  device_name: string;
  platform: string | null;
  app_version: string | null;
  status: 'active' | 'pending' | 'revoked' | string;
  last_seen_at: string | null;
  revoked_at: string | null;
};

const rows = ref<Device[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);
watchMessageToast(message, messageError);
const filter = ref('');
const query = ref('');
const target = ref<Device | null>(null);
const reason = ref('');
const submitting = ref(false);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    rows.value = await admin.list('/admin/devices');
  } catch {
    error.value = 'Tidak bisa memuat perangkat.';
  } finally {
    loading.value = false;
  }
}

onMounted(load);

const activeCount = computed(() => rows.value.filter((d) => d.status === 'active').length);
const pendingCount = computed(() => rows.value.filter((d) => d.status === 'pending').length);
const revokedCount = computed(() => rows.value.filter((d) => d.status === 'revoked').length);

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter((d) => {
    if (filter.value && d.status !== filter.value) return false;
    if (!q) return true;
    return (
      (d.user?.name ?? '').toLowerCase().includes(q) ||
      (d.device_name ?? '').toLowerCase().includes(q) ||
      (d.platform ?? '').toLowerCase().includes(q)
    );
  });
});

function clearFilters() {
  filter.value = '';
  query.value = '';
}

function openRevoke(device: Device) {
  target.value = device;
  reason.value = '';
}

function closeRevoke() {
  target.value = null;
  reason.value = '';
}

async function revoke() {
  if (!target.value || !reason.value.trim()) return;
  submitting.value = true;
  message.value = null;
  messageError.value = false;
  try {
    await admin.revokeDevice(target.value.id, reason.value.trim());
    message.value = 'Perangkat dicabut.';
    closeRevoke();
    await load();
  } catch (cause: any) {
    message.value = cause?.response?.data?.message ?? cause?.response?.data?.errors?.reason?.[0] ?? 'Gagal mencabut perangkat.';
    messageError.value = true;
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar title="Perangkat" subtitle="Daftar perangkat mobile yang terdaftar untuk patroli">
      <template #actions>
        <button type="button" class="secondary" :disabled="loading" @click="load">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <p v-if="message" role="status" :class="['notice', messageError ? 'error' : 'success']">{{ message }}</p>

    <section class="device-stats" aria-label="Ringkasan perangkat">
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total perangkat</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ activeCount }}</span>
        <span class="stat-label">Aktif</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ pendingCount }}</span>
        <span class="stat-label">Pending</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ revokedCount }}</span>
        <span class="stat-label">Dicabut</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status perangkat
        <select v-model="filter" class="status-select" aria-label="Filter status perangkat">
          <option value="">Semua status ({{ rows.length }})</option>
          <option value="active">Aktif ({{ activeCount }})</option>
          <option value="pending">Menunggu ({{ pendingCount }})</option>
          <option value="revoked">Dicabut ({{ revokedCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari perangkat
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Pemilik, nama perangkat, platform…" aria-label="Cari perangkat" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || filter ? 'Tidak ada perangkat yang cocok dengan filter ini.' : 'Tidak ada perangkat untuk filter ini.'"
    />
    <div v-else class="device-list card">
      <div v-for="device in filteredRows" :key="device.id" class="triage-item device-item">
        <div class="triage-left">
          <div class="triage-bar" :class="{ urgent: device.status === 'revoked', important: device.status === 'pending' }" />
          <span class="device-icon" aria-hidden="true"><Smartphone class="icon-sm" /></span>
          <div class="device-body">
            <strong class="triage-title">{{ device.device_name }}</strong>
            <span class="triage-guard">
              {{ device.user?.name ?? device.user_id }}
              <template v-if="device.user?.username"> · <span class="mono">{{ device.user.username }}</span></template>
            </span>
            <span class="meta mono">
              {{ device.platform || '-' }} · Versi aplikasi {{ device.app_version || '-' }}
            </span>
            <span class="meta mono">
              Terakhir aktif {{ formatDateTime(device.last_seen_at) }}
              <template v-if="device.revoked_at"> · Dicabut {{ formatDateTime(device.revoked_at) }}</template>
            </span>
          </div>
        </div>
        <div class="device-side">
          <span class="badge" :class="statusBadgeClass(device.status)">
            {{ formatStatusLabel(device.status) }}
          </span>
          <button
            v-if="device.status !== 'revoked'"
            type="button"
            class="danger"
            :disabled="submitting"
            @click="openRevoke(device)"
          >
            Cabut
          </button>
        </div>
      </div>
    </div>

    <ConfirmDialog
      :open="!!target"
      title="Cabut perangkat"
      :message="`Akses ${target?.device_name ?? 'perangkat'} milik ${target?.user?.name ?? 'pengguna'} akan dicabut. Alasan wajib diisi.`"
      danger
      confirm-label="Cabut"
      :confirm-disabled="!reason.trim() || submitting"
      @update:open="(open: boolean) => !open && closeRevoke()"
      @confirm="revoke"
    >
      <label class="field" for="revoke-reason">
        Alasan pencabutan
        <textarea id="revoke-reason" v-model="reason" maxlength="500" required rows="3" />
      </label>
    </ConfirmDialog>
  </main>
</template>

<style scoped>
.device-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.device-list {
  padding: 4px 0;
}
.device-icon {
  flex: 0 0 auto;
  width: 36px;
  height: 36px;
  border-radius: 10px;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  color: var(--text-secondary);
}
.device-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.device-side {
  display: flex;
  align-items: center;
  gap: 12px;
  flex-shrink: 0;
  flex-wrap: wrap;
  justify-content: flex-end;
}
@media (max-width: 760px) {
  .device-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
