<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { Download, QrCode } from '@lucide/vue';
import * as admin from '../../api/admin';
import { api } from '../../api/client';
import { formatDateTime } from '../../lib/datetime';
import { downloadPdf, downloadPng, qrFilename, toPngDataUrl } from '../../lib/qr';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type IssuedQr = {
  data: any;
  qr: string;
  print: { checkpoint_code: string; checkpoint_name: string; version: number };
};

const checkpoints = ref<any[]>([]);
const keys = ref<any[]>([]);
const rows = ref<any[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const confirm = ref<any | null>(null);
const checkpoint_id = ref('');
const validity_days = ref(90);
const grace_days = ref(7);
const msg = ref<string | null>(null);
const msgError = ref(false);
const submitting = ref(false);
const issued = ref<IssuedQr | null>(null);
const preview = ref('');

const printMeta = computed(() =>
  issued.value
    ? {
        code: issued.value.print.checkpoint_code,
        name: issued.value.print.checkpoint_name,
        version: issued.value.print.version,
        issuedAt: issued.value.data.activated_at ?? new Date().toISOString(),
      }
    : null,
);
const selectedCheckpoint = computed(() => checkpoints.value.find(checkpoint => checkpoint.id === checkpoint_id.value) ?? null);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    checkpoints.value = await admin.list('/admin/checkpoints', { per_page: 200 });
    const keyResponse = await api.get('/checkpoints/qr-keys');
    keys.value = keyResponse.data.data ?? [];
  } catch {
    error.value = 'Tidak bisa memuat checkpoint atau public key.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

async function loadForCheckpoint() {
  issued.value = null;
  preview.value = '';
  rows.value = [];
  if (!checkpoint_id.value) return;
  try {
    const response = await api.get(`/admin/checkpoints/${checkpoint_id.value}/qr-codes`);
    rows.value = response.data.data ?? [];
  } catch {
    msg.value = 'Tidak bisa memuat QR untuk checkpoint.';
    msgError.value = true;
  }
}

async function issue() {
  if (!checkpoint_id.value) return;
  msg.value = null;
  msgError.value = false;
  submitting.value = true;
  try {
    const result = (await admin.postRaw(`/admin/checkpoints/${checkpoint_id.value}/qr-codes`, {
      validity_days: validity_days.value,
      grace_days: grace_days.value,
    })) as IssuedQr;
    issued.value = result;
    preview.value = await toPngDataUrl(result.qr);
    msg.value = 'QR berhasil diterbitkan. Payload ditandatangani server.';
    await loadForCheckpointRows();
  } catch (cause: any) {
    msg.value = cause?.response?.data?.message ?? 'Gagal menerbitkan QR.';
    msgError.value = true;
  } finally {
    submitting.value = false;
  }
}

async function loadForCheckpointRows() {
  if (!checkpoint_id.value) return;
  try {
    const response = await api.get(`/admin/checkpoints/${checkpoint_id.value}/qr-codes`);
    rows.value = response.data.data ?? [];
  } catch {
    rows.value = [];
  }
}

async function exportPng() {
  if (issued.value && printMeta.value) {
    await downloadPng(issued.value.qr, qrFilename(printMeta.value.name, printMeta.value.version));
  }
}

async function exportPdf() {
  if (issued.value && printMeta.value) {
    await downloadPdf(issued.value.qr, printMeta.value);
  }
}

function historyMeta(qr: any) {
  return {
    code: qr.print?.checkpoint_code ?? selectedCheckpoint.value?.code ?? 'checkpoint',
    name: qr.print?.checkpoint_name ?? selectedCheckpoint.value?.name ?? 'checkpoint',
    version: qr.version,
    issuedAt: qr.activated_at ?? new Date().toISOString(),
  };
}

async function redownloadPng(qr: any) {
  if (qr.qr) await downloadPng(qr.qr, qrFilename(historyMeta(qr).name, qr.version));
}

async function redownloadPdf(qr: any) {
  if (qr.qr) await downloadPdf(qr.qr, historyMeta(qr));
}

async function revoke() {
  if (!confirm.value) return;
  submitting.value = true;
  msg.value = null;
  msgError.value = false;
  try {
    await admin.post(`/admin/qr-codes/${confirm.value.id}/revoke`, {});
    msg.value = 'QR dicabut. Tercatat audit.';
    confirm.value = null;
    issued.value = null;
    preview.value = '';
    await loadForCheckpointRows();
  } catch (cause: any) {
    msg.value = cause?.response?.data?.message ?? 'Gagal mencabut QR.';
    msgError.value = true;
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar
      title="QR code"
      subtitle="Tidak ada private key di UI. Public keys hanya untuk verifikasi. QR berisi payload bertanda tangan dari server."
    />

    <p v-if="msg" role="status" :class="['notice', msgError || msg.startsWith('Gagal') ? 'error' : 'success']">{{ msg }}</p>
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <template v-else>
      <form class="card filters" @submit.prevent="issue">
        <label>
          Checkpoint
          <select v-model="checkpoint_id" @change="loadForCheckpoint">
            <option value="">Pilih</option>
            <option v-for="checkpoint in checkpoints" :key="checkpoint.id" :value="checkpoint.id">
              {{ checkpoint.code }} — {{ checkpoint.name }}
            </option>
          </select>
        </label>
        <label>
          Masa berlaku (hari)
          <input v-model.number="validity_days" type="number" min="1" max="3650" required />
        </label>
        <label>
          Masa tenggang (hari)
          <input v-model.number="grace_days" type="number" min="0" max="365" required />
        </label>
        <button class="primary" type="submit" :disabled="!checkpoint_id || submitting">
          <QrCode class="icon-xs" aria-hidden="true" />
          {{ submitting ? 'Menerbitkan...' : 'Terbitkan QR' }}
        </button>
      </form>

      <section v-if="issued && preview" class="card">
        <div class="detail-heading">
          <div>
            <small class="mono">{{ issued.print.checkpoint_code }}</small>
            <h2>{{ issued.print.checkpoint_name }}</h2>
          </div>
          <span class="badge" :class="statusBadgeClass(issued.data.status)">
            Versi {{ issued.print.version }} · {{ formatStatusLabel(issued.data.status) }}
          </span>
        </div>
        <div style="display:flex; flex-direction:column; align-items:center; gap:14px; padding: 10px 0;">
          <img
            :src="preview"
            :alt="`QR checkpoint ${issued.print.checkpoint_code}, versi ${issued.print.version}`"
            width="280"
            height="280"
            style="border-radius: 14px; background: #fff; padding: 12px;"
          />
          <div class="row-actions">
            <button type="button" class="secondary" @click="exportPng">
              <Download class="icon-xs" aria-hidden="true" /> Unduh PNG
            </button>
            <button type="button" class="secondary" @click="exportPdf">
              <Download class="icon-xs" aria-hidden="true" /> Unduh PDF
            </button>
          </div>
        </div>
      </section>

      <section class="card">
        <h2>Public keys</h2>
        <EmptyState v-if="!keys.length" title="Kosong" message="Belum ada public key." />
        <ul v-else class="stack">
          <li v-for="key in keys" :key="key.key_id">
            <span style="display:flex; align-items:center; gap:8px;">
              <span style="width:7px; height:7px; border-radius:50%; background:var(--sem-green);" aria-hidden="true" />
              <span class="mono">{{ key.key_id }} — {{ key.algorithm }}</span>
            </span>
          </li>
        </ul>
      </section>

      <section v-if="checkpoint_id" class="card">
        <h2>Histori QR</h2>
        <EmptyState v-if="!rows.length" title="Belum ada QR" message="Terbitkan QR untuk checkpoint ini." />
        <div v-else class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Versi</th>
                <th>Status</th>
                <th>Aktif</th>
                <th>Berlaku sampai</th>
                <th>Tenggang</th>
                <th>Dicabut</th>
                <th>Aksi</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="qr in rows" :key="qr.id">
                <td class="mono">v{{ qr.version }}</td>
                <td>
                  <span :class="['status-chip', qr.status === 'active' ? 'st-completed' : 'warn']">
                    {{ formatStatusLabel(qr.status) }}
                  </span>
                </td>
                <td class="mono">{{ formatDateTime(qr.activated_at) }}</td>
                <td class="mono">{{ formatDateTime(qr.expires_at) }}</td>
                <td class="mono">{{ formatDateTime(qr.grace_until) }}</td>
                <td class="mono">{{ formatDateTime(qr.revoked_at) }}</td>
                <td>
                  <div class="row-actions">
                    <button type="button" class="secondary" :disabled="!qr.qr" @click="redownloadPng(qr)">Unduh PNG</button>
                    <button type="button" class="secondary" :disabled="!qr.qr" @click="redownloadPdf(qr)">Unduh PDF</button>
                    <button
                      v-if="qr.status === 'active'"
                      class="danger"
                      type="button"
                      :disabled="submitting"
                      @click="confirm = qr"
                    >
                      Revoke
                    </button>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <ConfirmDialog
        :open="!!confirm"
        title="Revoke QR"
        message="Payload QR ini tidak akan lagi diterima setelah masa tenggang berlaku. Tindakan tercatat di audit."
        danger
        confirm-label="Revoke"
        @update:open="(open: boolean) => !open && (confirm = null)"
        @confirm="revoke"
      />
    </template>
  </main>
</template>
