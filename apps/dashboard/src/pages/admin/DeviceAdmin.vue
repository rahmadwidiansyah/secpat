<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { RefreshCw } from '@lucide/vue';
import * as admin from '../../api/admin';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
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
const filter = ref('');
const target = ref<Device | null>(null);
const reason = ref('');
const submitting = ref(false);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    rows.value = await admin.list('/admin/devices', filter.value ? { status: filter.value } : undefined);
  } catch {
    error.value = 'Tidak bisa memuat perangkat.';
  } finally {
    loading.value = false;
  }
}

onMounted(load);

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

    <div class="filters">
      <label>
        Status perangkat
        <select v-model="filter" @change="load">
          <option value="">Semua status</option>
          <option value="active">Aktif</option>
          <option value="pending">Menunggu</option>
          <option value="revoked">Dicabut</option>
        </select>
      </label>
    </div>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Tidak ada perangkat untuk filter ini." />
    <div v-else class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Pemilik</th>
            <th>Perangkat</th>
            <th>Platform</th>
            <th>Versi aplikasi</th>
            <th>Status</th>
            <th>Terakhir aktif</th>
            <th>Dicabut</th>
            <th>Aksi</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="device in rows" :key="device.id">
            <td><strong>{{ device.user?.name ?? device.user_id }}</strong></td>
            <td>{{ device.device_name }}</td>
            <td class="mono">{{ device.platform || '-' }}</td>
            <td class="mono">{{ device.app_version || '-' }}</td>
            <td>
              <span class="badge" :class="statusBadgeClass(device.status)">
                {{ formatStatusLabel(device.status) }}
              </span>
            </td>
            <td class="mono">{{ formatDateTime(device.last_seen_at) }}</td>
            <td class="mono">{{ formatDateTime(device.revoked_at) }}</td>
            <td>
              <button
                v-if="device.status !== 'revoked'"
                type="button"
                class="danger"
                :disabled="submitting"
                @click="openRevoke(device)"
              >
                Revoke
              </button>
              <span v-else class="meta">—</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <ConfirmDialog
      :open="!!target"
      title="Revoke perangkat"
      :message="`Cabut akses ${target?.device_name ?? 'perangkat'}? Alasan wajib diisi.`"
      danger
      confirm-label="Revoke"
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
