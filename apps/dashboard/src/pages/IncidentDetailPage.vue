<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RouterLink, useRoute } from 'vue-router';
import { ArrowLeft, FileText } from '@lucide/vue';
import {
  addAction,
  assign,
  changePriority,
  changeStatus,
  documentDownloadUrl,
  evidenceUrl,
  generatePdf,
  getIncident,
  listDocuments,
  listIncidentPriorities,
  updateIncidentAssignment,
  type Incident,
  type IncidentDocument,
  type IncidentPriority,
  type IncidentPriorityCode,
  type IncidentStatus,
} from '../api/incidents';
import { list as listAdmin, uploadMedia } from '../api/admin';
import { formatDateTime } from '../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../lib/status';
import PageTopbar from '../components/layout/PageTopbar.vue';
import ConfirmDialog from '../components/state/ConfirmDialog.vue';
import ErrorState from '../components/state/ErrorState.vue';
import LoadingState from '../components/state/LoadingState.vue';
import ValidationSummary from '../components/state/ValidationSummary.vue';

// Daftar jenis aksi yang valid — mencegah typo dari input bebas
const ACTION_TYPES = [
  { value: 'note', label: 'Catatan' },
  { value: 'dispatched', label: 'Satpam dikirim ke lokasi' },
  { value: 'on_site', label: 'Satpam tiba di lokasi' },
  { value: 'contained', label: 'Situasi ditangani' },
  { value: 'resolved', label: 'Insiden diselesaikan' },
  { value: 'escalated', label: 'Eskalasi ke atasan' },
  { value: 'evidence_collected', label: 'Bukti dikumpulkan' },
  { value: 'authority_notified', label: 'Pihak berwenang dihubungi' },
];

const route = useRoute();
const inc = ref<Incident | null>(null);
const docs = ref<IncidentDocument[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const guards = ref<Array<{ id: string; name: string; status: string }>>([]);

const acknowledgedCount = computed(() =>
  inc.value?.recipients?.filter(r => r.acknowledged_at).length ?? 0,
);
const availableGuards = computed(() =>
  guards.value.filter(g => !inc.value?.assignments?.some(a => a.assigned_to_user_id === g.id)),
);

function guardName(id: string): string {
  return guards.value.find(g => g.id === id)?.name ?? id;
}

// triage
const priority = ref<string>('medium');
const priorities = ref<IncidentPriority[]>([]);
const status = ref<IncidentStatus>('submitted');
const reason = ref('');
const triageNote = ref('');
const submitting = ref(false);
const validation = ref<string[]>([]);
const confirmReject = ref(false);
const confirmPdf = ref(false);
const msg = ref<string | null>(null);
const msgError = ref(false);

// assignment
const assigned = ref('');

// action
const actionType = ref('note');
const actionNote = ref('');
const resolutionFile = ref<File | null>(null);
const resolutionInput = ref<HTMLInputElement | null>(null);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    const i = await getIncident(route.params.id as string);
    inc.value = i;
    priority.value = i.priority?.id ?? i.priority?.code ?? 'medium';
    status.value = i.status;
    docs.value = await listDocuments(i.id).catch(() => []);
  } catch {
    error.value = 'Tidak bisa memuat insiden.';
  } finally {
    loading.value = false;
  }
}

onMounted(async () => {
  await load();
  priorities.value = await listIncidentPriorities().catch(() => []);
  guards.value = await listAdmin('/admin/guards', { status: 'active', per_page: 100 }).catch(() => []);
});

function setMsg(text: string, isError = false) {
  msg.value = text;
  msgError.value = isError;
}

async function saveTriage() {
  validation.value = [];
  msg.value = null;
  if (!reason.value.trim()) {
    validation.value = ['Alasan perubahan prioritas wajib diisi.'];
    return;
  }
  if (!inc.value) return;
  submitting.value = true;
  try {
    const sel = priorities.value.find(p => p.id === priority.value);
    if (sel) {
      await changePriority(inc.value.id, sel.id, reason.value, sel.code);
    } else {
      await changePriority(inc.value.id, priority.value, reason.value, priority.value as IncidentPriorityCode);
    }
    await changeStatus(inc.value.id, status.value, triageNote.value);
    setMsg('Triage disimpan.');
    await load();
  } catch (e: any) {
    setMsg(e?.response?.data?.message ?? 'Gagal menyimpan triage.', true);
  } finally {
    submitting.value = false;
  }
}

async function doReject() {
  if (!inc.value) return;
  submitting.value = true;
  try {
    await changeStatus(inc.value.id, 'rejected', triageNote.value);
    setMsg('Insiden ditolak. Tercatat audit.');
    await load();
  } catch (e: any) {
    setMsg(e?.response?.data?.message ?? 'Gagal menolak insiden.', true);
  } finally {
    submitting.value = false;
  }
}

async function doAssign() {
  if (!inc.value || !assigned.value) return;
  submitting.value = true;
  try {
    await assign(inc.value.id, assigned.value);
    setMsg('Penugasan ditambah.');
    assigned.value = '';
    await load();
  } catch (e: any) {
    setMsg(e?.response?.data?.message ?? 'Gagal menambah penugasan.', true);
  } finally {
    submitting.value = false;
  }
}

async function doMarkAssignment(assignmentId: string, newStatus: string) {
  if (!inc.value) return;
  submitting.value = true;
  try {
    await updateIncidentAssignment(inc.value.id, assignmentId, newStatus);
    setMsg('Status penugasan diperbarui.');
    await load();
  } catch (e: any) {
    setMsg(e?.response?.data?.message ?? 'Gagal memperbarui status penugasan.', true);
  } finally {
    submitting.value = false;
  }
}

async function doAddAction() {
  if (!inc.value) return;
  submitting.value = true;
  try {
    const mediaIds = resolutionFile.value
      ? [(await uploadMedia(resolutionFile.value)).id]
      : undefined;
    await addAction(inc.value.id, actionType.value, actionNote.value, mediaIds);
    setMsg('Tindakan dicatat.');
    actionNote.value = '';
    resolutionFile.value = null;
    if (resolutionInput.value) resolutionInput.value.value = '';
    await load();
  } catch (e: any) {
    setMsg(e?.response?.data?.message ?? 'Gagal mencatat tindakan.', true);
  } finally {
    submitting.value = false;
  }
}

async function doPdf() {
  if (!inc.value) return;
  submitting.value = true;
  try {
    await generatePdf(inc.value.id);
    docs.value = await listDocuments(inc.value.id);
    setMsg('Dokumen PDF dibuat.');
  } catch (e: any) {
    setMsg(e?.response?.data?.message ?? 'Gagal membuat PDF.', true);
  } finally {
    submitting.value = false;
  }
}

function actionTypeLabel(type: string): string {
  return ACTION_TYPES.find(t => t.value === type)?.label ?? type.replace(/_/g, ' ');
}
</script>

<template>
  <main>
    <PageTopbar
      title="Detail insiden"
      :subtitle="inc?.report_number ?? 'Triage dan tindak lanjut insiden'"
    >
      <template #actions>
        <RouterLink to="/incidents" class="secondary">
          <ArrowLeft class="icon-xs" aria-hidden="true" /> Kembali
        </RouterLink>
      </template>
    </PageTopbar>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <article v-else-if="inc">
      <p v-if="msg" role="alert" :class="['notice', msgError ? 'error' : 'success']">{{ msg }}</p>

      <!-- Info utama -->
      <div class="card">
        <div class="detail-heading">
          <div>
            <small class="mono">{{ inc.report_number || 'Belum bernomor' }}</small>
            <h1>{{ inc.title }}</h1>
          </div>
          <div style="display:flex;gap:6px;flex-wrap:wrap;justify-content:flex-end;">
            <span class="badge" :class="statusBadgeClass(inc.priority?.code ?? 'neutral')">
              {{ inc.priority?.name ?? 'Prioritas' }}
            </span>
            <span class="badge" :class="statusBadgeClass(inc.status)">
              {{ formatStatusLabel(inc.status) }}
            </span>
          </div>
        </div>
        <dl class="facts">
          <div><dt>Pelapor</dt><dd>{{ inc.reporter?.name || '-' }}</dd></div>
          <div>
            <dt>Ruangan</dt>
            <dd>{{ inc.room ? `${inc.room.name} (${inc.room.room_code})` : '-' }}</dd>
          </div>
          <div>
            <dt>Diterima server</dt>
            <dd class="mono">{{ formatDateTime(inc.received_at_server) }}</dd>
          </div>
          <div v-if="inc.occurred_at_device">
            <dt>Terjadi (perangkat)</dt>
            <dd class="mono">{{ formatDateTime(inc.occurred_at_device) }}</dd>
          </div>
        </dl>
        <p class="description">{{ inc.description }}</p>
      </div>

      <!-- Penerima broadcast -->
      <section
        v-if="inc.recipients?.length"
        class="card"
        aria-labelledby="recipients-title"
      >
        <h2 id="recipients-title">Penerima broadcast</h2>
        <p class="meta">
          {{ acknowledgedCount }} / {{ inc.recipients.length }} sudah konfirmasi
        </p>
        <div class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Nama</th>
                <th>Notifikasi</th>
                <th>Dikirim</th>
                <th>Konfirmasi</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="r in inc.recipients" :key="r.id">
                <td><strong>{{ r.user?.name ?? r.user_id }}</strong></td>
                <td><span class="badge badge-neutral">{{ r.notification_status }}</span></td>
                <td class="mono">{{ formatDateTime(r.sent_at) }}</td>
                <td>
                  <span v-if="r.acknowledged_at" class="status-chip st-accepted mono">
                    {{ formatDateTime(r.acknowledged_at) }}
                  </span>
                  <span v-else class="status-chip warn">Belum</span>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <!-- Lampiran -->
      <section v-if="inc.attachments?.length" class="card" aria-labelledby="attachments-title">
        <h2 id="attachments-title">Lampiran</h2>
        <div class="evidence-grid">
          <div v-for="a in inc.attachments" :key="a.id" class="card">
            <img
              v-if="a.media?.mime_type?.startsWith('image/') && a.media.download_path"
              :src="evidenceUrl(a.media.download_path)"
              :alt="`Lampiran ${a.attachment_type}`"
              loading="lazy"
              class="evidence-thumb"
            />
            <p style="margin-top:8px;">
              <a
                v-if="a.media?.download_path"
                :href="evidenceUrl(a.media.download_path)"
                target="_blank"
                rel="noopener"
              >
                {{ a.caption || a.attachment_type }}
              </a>
              <span v-else class="meta">{{ a.caption || a.attachment_type }}</span>
            </p>
          </div>
        </div>
      </section>

      <!-- Timeline tindakan -->
      <section class="card" aria-labelledby="timeline-title">
        <h2 id="timeline-title">Timeline tindakan</h2>
        <p v-if="!inc.actions?.length" class="meta">Belum ada tindakan yang dicatat.</p>
        <ol v-else class="timeline">
          <li v-for="a in inc.actions" :key="a.id" class="timeline-item">
            <div class="timeline-dot" aria-hidden="true" />
            <div class="timeline-content">
              <div class="timeline-header">
                <strong class="timeline-type">{{ actionTypeLabel(a.action_type) }}</strong>
                <span class="meta timeline-meta">
                  {{ a.actor?.name ?? 'Sistem' }} · {{ formatDateTime(a.created_at) }}
                </span>
              </div>
              <p v-if="a.note" class="timeline-note">{{ a.note }}</p>
              <div v-if="a.media?.length" class="timeline-media">
                <a
                  v-for="m in a.media"
                  :key="m.id"
                  :href="m.media?.download_path ? evidenceUrl(m.media.download_path) : '#'"
                  target="_blank"
                  rel="noopener"
                  class="media-link"
                >
                  Unduh {{ m.media_role }}
                </a>
              </div>
            </div>
          </li>
        </ol>
      </section>

      <div class="panel-grid">
        <!-- Triage & dokumen -->
        <section class="card">
          <h2>Triage &amp; dokumen</h2>
          <ValidationSummary :errors="validation" />
          <div class="triage-grid">
            <label class="field">
              Prioritas
              <select v-model="priority">
                <option v-for="p in priorities" :key="p.id" :value="p.id">{{ p.name }}</option>
                <option v-if="!priorities.length" :value="priority">{{ priority }}</option>
              </select>
            </label>
            <label class="field">
              Status
              <select v-model="status">
                <option value="submitted">Terkirim</option>
                <option value="verified">Diterima</option>
                <option value="in_progress">Dalam proses</option>
                <option value="resolved">Selesai</option>
                <option value="closed">Ditutup</option>
                <option value="rejected">Ditolak</option>
              </select>
            </label>
          </div>
          <label class="field">
            Alasan perubahan prioritas
            <span aria-hidden="true" style="color:var(--danger,#ef4444);"> *</span>
            <input v-model="reason" placeholder="Wajib diisi untuk ubah prioritas" />
          </label>
          <label class="field">
            Catatan triage (opsional)
            <textarea
              v-model="triageNote"
              rows="2"
              placeholder="Catatan tambahan untuk perubahan status..."
            />
          </label>
          <div class="actions">
            <button type="button" class="secondary" :disabled="submitting" @click="confirmPdf = true">
              <FileText class="icon-xs" aria-hidden="true" /> Buat PDF
            </button>
            <button
              type="button"
              class="primary"
              :disabled="!reason.trim() || submitting"
              @click="saveTriage"
            >
              {{ submitting ? 'Menyimpan...' : 'Simpan triage' }}
            </button>
          </div>
          <div v-if="docs.length" style="margin-top:12px;">
            <h3>Versi dokumen</h3>
            <a
              v-for="d in docs"
              :key="d.id"
              :href="documentDownloadUrl(d.id)"
              target="_blank"
              rel="noopener"
              class="doc-link mono"
            >
              v{{ d.version }} · {{ d.document_number }}
            </a>
          </div>
        </section>

        <!-- Penugasan satpam -->
        <section class="card">
          <h2>Penugasan satpam</h2>
          <div v-if="availableGuards.length" class="inline-form" style="margin-bottom:12px;">
            <label class="field">
              <span class="visually-hidden">Satpam</span>
              <select v-model="assigned">
                <option value="">Pilih satpam...</option>
                <option v-for="g in availableGuards" :key="g.id" :value="g.id">{{ g.name }}</option>
              </select>
            </label>
            <button
              type="button"
              class="secondary"
              :disabled="!assigned || submitting"
              @click="doAssign"
            >
              Tugaskan
            </button>
          </div>
          <p v-else-if="!guards.length" class="meta">Tidak ada satpam aktif.</p>

          <p v-if="!inc.assignments?.length" class="meta">Belum ada satpam yang ditugaskan.</p>
          <ul v-else class="assignment-list">
            <li v-for="item in inc.assignments" :key="item.id" class="assignment-item">
              <div class="assignment-info">
                <strong>{{ guardName(item.assigned_to_user_id) }}</strong>
                <small class="meta mono">Ditugaskan {{ formatDateTime(item.assigned_at) }}</small>
              </div>
              <div class="assignment-status">
                <span class="badge" :class="statusBadgeClass(item.status)">
                  {{ formatStatusLabel(item.status) }}
                </span>
                <button
                  v-if="item.status === 'assigned'"
                  type="button"
                  class="secondary"
                  :disabled="submitting"
                  @click="doMarkAssignment(item.id, 'completed')"
                >
                  Selesai
                </button>
                <button
                  v-if="item.status !== 'cancelled' && item.status !== 'completed'"
                  type="button"
                  class="danger"
                  :disabled="submitting"
                  @click="doMarkAssignment(item.id, 'cancelled')"
                >
                  Batalkan
                </button>
              </div>
            </li>
          </ul>
        </section>
      </div>

      <!-- Form tindak lanjut baru -->
      <section class="card">
        <h2>Catat tindakan</h2>
        <div class="triage-grid">
          <label class="field">
            Jenis tindakan
            <select v-model="actionType">
              <option v-for="t in ACTION_TYPES" :key="t.value" :value="t.value">{{ t.label }}</option>
            </select>
          </label>
          <label class="field">
            Foto bukti (opsional)
            <input
              ref="resolutionInput"
              type="file"
              accept="image/jpeg,image/png"
              @change="resolutionFile = ($event.target as HTMLInputElement).files?.[0] ?? null"
            />
          </label>
        </div>
        <label class="field">
          Catatan
          <textarea
            v-model="actionNote"
            rows="3"
            placeholder="Deskripsikan tindakan yang dilakukan..."
          />
        </label>
        <div class="actions">
          <button type="button" class="secondary" :disabled="submitting" @click="doAddAction">
            Catat tindakan
          </button>
        </div>
      </section>

      <!-- Tolak insiden -->
      <section class="card">
        <h2>Tolak insiden</h2>
        <p class="meta" style="margin-bottom:12px;">
          Gunakan hanya jika laporan tidak valid atau duplikat. Tercatat di audit log.
        </p>
        <button
          type="button"
          class="danger"
          :disabled="submitting || inc.status === 'rejected'"
          @click="confirmReject = true"
        >
          Tolak insiden
        </button>
        <p v-if="inc.status === 'rejected'" class="meta" style="margin-top:6px;">
          Insiden ini sudah ditolak.
        </p>
      </section>

      <ConfirmDialog
        v-model:open="confirmPdf"
        title="Buat dokumen PDF"
        message="Membuat versi PDF baru. Versi lama tidak ditimpa."
        confirm-label="Buat PDF"
        @confirm="doPdf"
      />
      <ConfirmDialog
        v-model:open="confirmReject"
        title="Tolak insiden"
        message="Insiden ditandai rejected. Tidak bisa dibatalkan. Tercatat audit."
        danger
        confirm-label="Tolak"
        @confirm="doReject"
      />
    </article>
  </main>
</template>

<style scoped>
/* Timeline */
.timeline {
  list-style: none;
  padding: 0 0 0 24px;
  margin: 0;
  position: relative;
}

.timeline::before {
  content: '';
  position: absolute;
  left: 7px;
  top: 8px;
  bottom: 8px;
  width: 2px;
  background: var(--border, #e2e8f0);
}

.timeline-item {
  position: relative;
  margin-bottom: 16px;
}

.timeline-item:last-child {
  margin-bottom: 0;
}

.timeline-dot {
  position: absolute;
  left: -20px;
  top: 6px;
  width: 10px;
  height: 10px;
  border-radius: 50%;
  background: var(--primary, #2563eb);
  border: 2px solid var(--surface, white);
  box-shadow: 0 0 0 2px var(--border, #e2e8f0);
}

.timeline-content {
  padding: 10px 12px;
  background: var(--surface-alt, #f8fafc);
  border-radius: 8px;
  border: 1px solid var(--border, #e2e8f0);
}

.timeline-header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8px;
  flex-wrap: wrap;
  margin-bottom: 4px;
}

.timeline-type {
  font-size: 0.9rem;
}

.timeline-meta {
  font-size: 0.8rem;
  white-space: nowrap;
}

.timeline-note {
  margin: 4px 0 0;
  font-size: 0.875rem;
}

.timeline-media {
  margin-top: 6px;
  display: flex;
  gap: 10px;
  flex-wrap: wrap;
}

.media-link {
  font-size: 0.8rem;
}

/* Penugasan satpam */
.assignment-list {
  list-style: none;
  padding: 0;
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.assignment-item {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8px;
  padding: 10px 12px;
  background: var(--surface-alt, #f8fafc);
  border-radius: 8px;
  border: 1px solid var(--border, #e2e8f0);
  flex-wrap: wrap;
}

.assignment-info {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.assignment-status {
  display: flex;
  align-items: center;
  gap: 6px;
  flex-wrap: wrap;
}

.doc-link {
  display: block;
  margin-top: 4px;
  font-size: 0.85rem;
}

.visually-hidden {
  position: absolute;
  width: 1px;
  height: 1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  white-space: nowrap;
}
</style>
