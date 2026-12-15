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
const activeQrCount = computed(() => rows.value.filter(qr => qr.status === 'active').length);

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
      title="QR Code"
      subtitle="Terbitkan dan cabut QR checkpoint yang ditandatangani server"
    />

    <p v-if="msg" role="status" :class="['notice', msgError || msg.startsWith('Gagal') ? 'error' : 'success']">{{ msg }}</p>
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <template v-else>
      <section class="qr-stats" aria-label="Ringkasan QR">
        <div class="stat-card card">
          <span class="stat-value">{{ checkpoints.length }}</span>
          <span class="stat-label">Checkpoint</span>
        </div>
        <div class="stat-card card">
          <span class="stat-value">{{ keys.length }}</span>
          <span class="stat-label">Public key</span>
        </div>
        <div class="stat-card card">
          <span class="stat-value">{{ activeQrCount }}</span>
          <span class="stat-label">QR aktif terpilih</span>
        </div>
        <div class="stat-card card">
          <span class="stat-value">{{ rows.length }}</span>
          <span class="stat-label">Total histori QR</span>
        </div>
      </section>

      <div class="qr-layout">
        <div class="qr-main">
          <form class="card issue-form" @submit.prevent="issue">
            <div class="issue-fields">
              <label class="form-field grow">
                Checkpoint
                <select v-model="checkpoint_id" @change="loadForCheckpoint">
                  <option value="">Pilih checkpoint</option>
                  <option v-for="checkpoint in checkpoints" :key="checkpoint.id" :value="checkpoint.id">
                    {{ checkpoint.code }} · {{ checkpoint.name }}
                  </option>
                </select>
              </label>
              <label class="form-field small">
                Masa berlaku (hari)
                <input v-model.number="validity_days" type="number" min="1" max="3650" required />
              </label>
              <label class="form-field small">
                Masa tenggang (hari)
                <input v-model.number="grace_days" type="number" min="0" max="365" required />
              </label>
            </div>
            <p class="field-help">
              Private key tidak pernah tampil di UI. Public key hanya dipakai untuk verifikasi tanda tangan payload.
            </p>
            <div class="actions issue-actions">
              <span v-if="selectedCheckpoint" class="meta selected-hint">
                {{ selectedCheckpoint.code }} · {{ selectedCheckpoint.name }}
              </span>
              <button class="primary" type="submit" :disabled="!checkpoint_id || submitting">
                <QrCode class="icon-xs" aria-hidden="true" />
                {{ submitting ? 'Menerbitkan...' : 'Terbitkan QR' }}
              </button>
            </div>
          </form>

          <section v-if="checkpoint_id" class="card">
            <h2>Histori QR</h2>
            <EmptyState v-if="!rows.length" title="Belum ada QR" message="Terbitkan QR untuk checkpoint ini." />
            <div v-else class="history-list">
              <div v-for="qr in rows" :key="qr.id" class="triage-item history-item">
                <div class="triage-left">
                  <div class="triage-bar" :class="{ important: qr.status === 'active' }" />
                  <span class="version-badge mono">v{{ qr.version }}</span>
                  <div class="history-body">
                    <div class="history-title">
                      <strong>{{ selectedCheckpoint?.name ?? 'Checkpoint' }}</strong>
                      <span :class="['status-chip', qr.status === 'active' ? 'st-completed' : 'warn']">
                        {{ formatStatusLabel(qr.status) }}
                      </span>
                    </div>
                    <span class="meta mono">
                      Aktif {{ formatDateTime(qr.activated_at) }} · Berlaku sampai {{ formatDateTime(qr.expires_at) }}
                    </span>
                    <span class="meta mono">
                      Tenggang {{ formatDateTime(qr.grace_until) }} · Dicabut {{ formatDateTime(qr.revoked_at) }}
                    </span>
                  </div>
                </div>
                <div class="history-actions">
                  <button type="button" class="secondary" :disabled="!qr.qr" @click="redownloadPng(qr)">
                    <Download class="icon-xs" aria-hidden="true" /> PNG
                  </button>
                  <button type="button" class="secondary" :disabled="!qr.qr" @click="redownloadPdf(qr)">
                    <Download class="icon-xs" aria-hidden="true" /> PDF
                  </button>
                  <button
                    v-if="qr.status === 'active'"
                    class="danger"
                    type="button"
                    :disabled="submitting"
                    @click="confirm = qr"
                  >
                    Cabut
                  </button>
                </div>
              </div>
            </div>
          </section>
        </div>

        <aside class="qr-aside">
          <section class="card" aria-labelledby="keys-title">
            <h2 id="keys-title">Public keys</h2>
            <EmptyState v-if="!keys.length" title="Kosong" message="Belum ada public key." />
            <ul v-else class="key-list">
              <li v-for="key in keys" :key="key.key_id" class="key-item">
                <span class="key-dot" aria-hidden="true" />
                <span class="mono key-id">{{ key.key_id }}</span>
                <span class="badge badge-neutral">{{ key.algorithm }}</span>
              </li>
            </ul>
            <p class="meta">Dipakai aplikasi mobile untuk memverifikasi payload QR.</p>
          </section>
        </aside>
      </div>

      <ModalDialog
        :open="issued !== null && !!preview"
        :title="issued ? `QR ${issued.print.checkpoint_code} · versi ${issued.print.version}` : 'QR baru'"
        :subtitle="issued?.print.checkpoint_name"
        size="lg"
        @update:open="(open: boolean) => { if (!open) { issued = null; preview = ''; } }"
      >
        <div v-if="issued && preview" class="print-preview-wrap">
          <div class="print-preview">
            <span class="mono print-code">{{ issued.print.checkpoint_code }}</span>
            <strong class="print-name">{{ issued.print.checkpoint_name }}</strong>
            <img
              :src="preview"
              :alt="`QR checkpoint ${issued.print.checkpoint_code}, versi ${issued.print.version}`"
              width="260"
              height="260"
              class="print-qr"
            />
            <span class="meta mono">Versi {{ issued.print.version }} · Diterbitkan {{ formatDateTime(printMeta?.issuedAt) }}</span>
          </div>
          <div class="actions print-actions">
            <button type="button" class="secondary" @click="exportPng">
              <Download class="icon-xs" aria-hidden="true" /> Unduh PNG
            </button>
            <button type="button" class="secondary" @click="exportPdf">
              <Download class="icon-xs" aria-hidden="true" /> Unduh PDF
            </button>
            <button type="button" class="primary" @click="issued = null; preview = ''">Selesai</button>
          </div>
        </div>
      </ModalDialog>

      <ConfirmDialog
        :open="!!confirm"
        title="Cabut QR"
        message="Payload QR ini tidak akan lagi diterima setelah masa tenggang berlaku. Tindakan tercatat di audit."
        danger
        confirm-label="Cabut"
        :confirm-disabled="submitting"
        @update:open="(open: boolean) => !open && (confirm = null)"
        @confirm="revoke"
      />
    </template>
  </main>
</template>

<style scoped>
.qr-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.qr-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 320px;
  gap: 12px;
  align-items: start;
}
.qr-main {
  display: grid;
  gap: 12px;
  min-width: 0;
}
.qr-aside {
  position: sticky;
  top: 12px;
  min-width: 0;
}
.issue-form {
  display: grid;
  gap: 10px;
  padding: 14px;
}
.issue-fields {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  align-items: end;
}
.form-field {
  display: grid;
  gap: 6px;
  font-size: 12px;
  font-weight: 600;
  color: var(--text-secondary);
  min-width: 0;
}
.form-field.grow {
  flex: 1 1 280px;
}
.form-field.small {
  flex: 0 1 150px;
}
.issue-actions {
  align-items: center;
}
.selected-hint {
  margin-right: auto;
}
.history-list {
  display: grid;
}
.version-badge {
  flex: 0 0 auto;
  min-width: 44px;
  text-align: center;
  padding: 6px 8px;
  border-radius: 8px;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 12px;
  font-weight: 700;
  color: var(--text-primary);
}
.history-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.history-title {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}
.history-actions {
  display: flex;
  gap: 6px;
  flex-wrap: wrap;
  justify-content: flex-end;
  flex-shrink: 0;
}
.history-actions .secondary,
.history-actions .danger {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  font-size: 12px;
  padding: 6px 10px;
}
.key-list {
  list-style: none;
  margin: 0 0 10px;
  padding: 0;
  display: grid;
  gap: 8px;
}
.key-item {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
}
.key-dot {
  flex: 0 0 auto;
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--sem-green);
}
.key-id {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 12px;
}
.print-preview-wrap {
  display: grid;
  gap: 14px;
}
.print-preview {
  justify-self: center;
  display: grid;
  justify-items: center;
  gap: 6px;
  background: #ffffff;
  color: #111827;
  border-radius: 14px;
  padding: 20px 28px;
  text-align: center;
}
.print-code {
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.06em;
  color: #475569;
}
.print-name {
  font-size: 17px;
  color: #111827;
}
.print-qr {
  background: #ffffff;
  border-radius: 8px;
}
.print-actions {
  justify-content: flex-end;
}
@media (max-width: 1024px) {
  .qr-layout {
    grid-template-columns: 1fr;
  }
  .qr-aside {
    position: static;
  }
}
@media (max-width: 760px) {
  .qr-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
