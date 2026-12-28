<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { RouterLink, useRoute } from 'vue-router';
import {
  ArrowLeft,
  ChevronLeft,
  ChevronRight,
  ClipboardList,
  Download,
  FileText,
  SlidersHorizontal,
  UserPlus,
  X,
} from '@lucide/vue';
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
import { errorMessage } from '../api/errors';
import { formatDateTime } from '../lib/datetime';
import { displayName, formatActionTypeLabel, formatPriorityLabel } from '../lib/display';
import { formatStatusLabel, incidentAssignmentStatusLabel, statusBadgeClass } from '../lib/status';
import PageTopbar from '../components/layout/PageTopbar.vue';
import ModalDialog from '../components/ui/ModalDialog.vue';
import AuthorizedImage from '../components/media/AuthorizedImage.vue';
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
  guards.value.filter(g => !inc.value?.assignments?.some(a => a.assigned_to_user_id === g.id && a.status !== 'cancelled')),
);

function guardName(id: string): string {
  return displayName(guards.value.find(g => g.id === id)?.name, 'Petugas tidak diketahui');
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

const STATUS_LABELS: Record<IncidentStatus, string> = {
  submitted: 'Terkirim',
  verified: 'Diterima',
  in_progress: 'Dalam proses',
  resolved: 'Selesai',
  closed: 'Ditutup',
  rejected: 'Ditolak',
};
const allowedStatusOptions = computed(
  () => inc.value?.allowed_status_transitions ?? [],
);
const needsStatusReason = computed(() => {
  const before = inc.value?.status;
  const after = status.value;
  return after === 'rejected' ||
    (before === 'resolved' && after === 'in_progress') ||
    (before === 'closed' && after === 'in_progress') ||
    (before === 'rejected' && after === 'submitted');
});

// assignment
const assigned = ref('');
const pendingAssignment = ref<{ id: string; status: 'completed' | 'cancelled'; note: string } | null>(null);

function askMarkAssignment(id: string, status: 'completed' | 'cancelled') {
  pendingAssignment.value = { id, status, note: '' };
}

// action
const actionType = ref('note');
const actionNote = ref('');
const resolutionFile = ref<File | null>(null);
const resolutionInput = ref<HTMLInputElement | null>(null);

// --- popup: status, prioritas, penugasan, tindakan, lightbox bukti ---
const statusOpen = ref(false);
const priorityOpen = ref(false);
const assignOpen = ref(false);
const actionOpen = ref(false);
const lightboxIndex = ref(-1);

const MEDIA_ROLE_LABELS: Record<string, string> = {
  resolution: 'Foto penyelesaian',
  evidence: 'Bukti',
  attachment: 'Lampiran',
};

function mediaRoleLabel(role: string): string {
  return MEDIA_ROLE_LABELS[role] ?? role.replace(/_/g, ' ');
}

const NOTIFICATION_LABELS: Record<string, string> = {
  queued: 'Antre',
  sent: 'Terkirim',
  delivered: 'Terkirim',
  failed: 'Gagal',
  acknowledged: 'Dikonfirmasi',
};

function notificationLabel(status: string): string {
  return NOTIFICATION_LABELS[status] ?? 'Status tidak dikenal';
}

const galleryItems = computed(() => {
  const items: Array<{ path: string; caption: string; meta: string }> = [];
  for (const a of inc.value?.attachments ?? []) {
    if (a.media?.mime_type?.startsWith('image/') && a.media.download_path) {
      items.push({
        path: a.media.download_path,
        caption: a.caption || a.attachment_type,
        meta: a.media.sha256 ? `SHA-256 ${a.media.sha256.slice(0, 12)}…` : a.attachment_type,
      });
    }
  }
  for (const act of inc.value?.actions ?? []) {
    for (const m of act.media ?? []) {
      if (m.media?.mime_type?.startsWith('image/') && m.media.download_path) {
        items.push({
          path: m.media.download_path,
          caption: actionTypeLabel(act.action_type),
          meta: act.actor?.name ?? 'Sistem',
        });
      }
    }
  }
  return items;
});

const lightboxItem = computed(() =>
  lightboxIndex.value >= 0 ? galleryItems.value[lightboxIndex.value] : null,
);

function openLightbox(path: string) {
  const idx = galleryItems.value.findIndex((item) => item.path === path);
  if (idx >= 0) lightboxIndex.value = idx;
}

function stepLightbox(delta: number) {
  const n = galleryItems.value.length;
  if (!n) return;
  lightboxIndex.value = (lightboxIndex.value + delta + n) % n;
}

function onLightboxKey(event: KeyboardEvent) {
  if (lightboxIndex.value < 0) return;
  if (event.key === 'Escape') lightboxIndex.value = -1;
  if (event.key === 'ArrowRight') stepLightbox(1);
  if (event.key === 'ArrowLeft') stepLightbox(-1);
}

onMounted(() => window.addEventListener('keydown', onLightboxKey));
onUnmounted(() => window.removeEventListener('keydown', onLightboxKey));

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

async function saveStatus() {
  validation.value = [];
  msg.value = null;
  if (needsStatusReason.value && !triageNote.value.trim()) {
    validation.value = ['Alasan perubahan status wajib diisi.'];
    return;
  }
  if (!inc.value) return;
  submitting.value = true;
  try {
    await changeStatus(inc.value.id, status.value, triageNote.value);
    setMsg('Status disimpan.');
    statusOpen.value = false;
    await load();
  } catch (e: any) {
    setMsg(errorMessage(e, 'Gagal menyimpan status.'), true);
  } finally {
    submitting.value = false;
  }
}

async function savePriority() {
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
    setMsg('Prioritas disimpan.');
    priorityOpen.value = false;
    await load();
  } catch (e: any) {
    setMsg(errorMessage(e, 'Gagal menyimpan prioritas.'), true);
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
    setMsg(errorMessage(e, 'Gagal menolak insiden.'), true);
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
    assignOpen.value = false;
    await load();
  } catch (e: any) {
    setMsg(errorMessage(e, 'Gagal menambah penugasan.'), true);
  } finally {
    submitting.value = false;
  }
}

async function doMarkAssignment() {
  const pending = pendingAssignment.value;
  if (!inc.value || !pending) return;
  if (pending.status === 'completed' && !pending.note.trim()) {
    setMsg('Catatan penyelesaian wajib diisi.', true);
    return;
  }
  submitting.value = true;
  try {
    await updateIncidentAssignment(inc.value.id, pending.id, pending.status, pending.note.trim() || undefined);
    setMsg('Status tindak lanjut diperbarui.');
    pendingAssignment.value = null;
    await load();
  } catch (e: any) {
    setMsg(errorMessage(e, 'Gagal memperbarui status tindak lanjut.'), true);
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
    actionOpen.value = false;
    await load();
  } catch (e: any) {
    setMsg(errorMessage(e, 'Gagal mencatat tindakan.'), true);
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
    setMsg(errorMessage(e, 'Gagal membuat PDF.'), true);
  } finally {
    submitting.value = false;
  }
}

function actionTypeLabel(type: string): string {
  return formatActionTypeLabel(type);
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

    <LoadingState v-if="loading && !inc" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <article v-else-if="inc">
      <p v-if="msg" role="alert" :class="['notice', msgError ? 'error' : 'success']">{{ msg }}</p>

      <div class="detail-layout">
        <div class="detail-main">
          <!-- Info utama -->
          <div class="card">
            <div class="detail-heading">
              <div>
                <small class="mono">{{ inc.report_number || 'Belum bernomor' }}</small>
                <h1>{{ inc.title === 'SOS: butuh bantuan' ? ['SOS: butuh bantuan', inc.reporter?.name, inc.room?.name].filter(Boolean).join(' · ') : inc.title }}</h1>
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
              <div v-if="inc.category">
                <dt>Kategori</dt>
                <dd>{{ inc.category.name }}</dd>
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

          <!-- Lampiran -->
          <section v-if="inc.attachments?.length" class="card" aria-labelledby="attachments-title">
            <h2 id="attachments-title">Lampiran</h2>
            <div class="evidence-grid">
              <div v-for="a in inc.attachments" :key="a.id" class="evidence-cell">
                <button
                  v-if="a.media?.mime_type?.startsWith('image/') && a.media.download_path"
                  type="button"
                  class="evidence-thumb-btn"
                  :aria-label="`Lihat ${a.caption || a.attachment_type}`"
                  @click="openLightbox(a.media.download_path)"
                >
                  <AuthorizedImage
                    :path="a.media.download_path"
                    :alt="a.caption || a.attachment_type"
                    class="evidence-thumb"
                  />
                </button>
                <div v-else class="evidence-file">
                  <FileText class="icon-sm" aria-hidden="true" />
                  <a
                    v-if="a.media?.download_path"
                    :href="evidenceUrl(a.media.download_path)"
                    target="_blank"
                    rel="noopener"
                  >
                    {{ a.caption || a.attachment_type }}
                  </a>
                  <span v-else class="meta">{{ a.caption || a.attachment_type }}</span>
                </div>
                <p v-if="a.media?.mime_type?.startsWith('image/')" class="meta evidence-caption">
                  {{ a.caption || a.attachment_type }}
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
                    <template v-for="m in a.media" :key="m.id">
                      <button
                        v-if="m.media?.mime_type?.startsWith('image/') && m.media.download_path"
                        type="button"
                        class="evidence-thumb-btn small"
                        :aria-label="`Lihat ${mediaRoleLabel(m.media_role)}`"
                        @click="openLightbox(m.media.download_path)"
                      >
                        <AuthorizedImage
                          :path="m.media.download_path"
                          :alt="mediaRoleLabel(m.media_role)"
                          class="evidence-thumb small"
                        />
                      </button>
                      <a
                        v-else-if="m.media?.download_path"
                        :href="evidenceUrl(m.media.download_path)"
                        target="_blank"
                        rel="noopener"
                        class="media-link"
                      >
                        <Download class="icon-xs" aria-hidden="true" /> Unduh {{ mediaRoleLabel(m.media_role) }}
                      </a>
                    </template>
                  </div>
                </div>
              </li>
            </ol>
          </section>
        </div>

        <div class="detail-aside">
          <section class="card quick-actions" aria-labelledby="quick-actions-title">
            <h2 id="quick-actions-title">Tindakan cepat</h2>
            <button type="button" class="secondary quick-btn" @click="statusOpen = true">
              <SlidersHorizontal class="icon-sm" aria-hidden="true" /> Ubah status
            </button>
            <button type="button" class="secondary quick-btn" @click="priorityOpen = true">
              <SlidersHorizontal class="icon-sm" aria-hidden="true" /> Ubah prioritas
            </button>
            <button type="button" class="secondary quick-btn" @click="assignOpen = true">
              <UserPlus class="icon-sm" aria-hidden="true" /> Tugaskan satpam
            </button>
            <button type="button" class="secondary quick-btn" @click="actionOpen = true">
              <ClipboardList class="icon-sm" aria-hidden="true" /> Catat tindakan
            </button>
            <button type="button" class="secondary quick-btn" @click="confirmPdf = true">
              <FileText class="icon-sm" aria-hidden="true" /> Buat PDF
            </button>
            <div v-if="docs.length" class="docs-list">
              <h3>Dokumen</h3>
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
            <ul class="recipient-list">
              <li v-for="r in inc.recipients" :key="r.id" class="recipient-item">
                <span class="recipient-avatar" aria-hidden="true">{{ (r.user?.name ?? '?').slice(0, 1) }}</span>
                <span class="recipient-meta">
                  <strong>{{ displayName(r.user?.name, 'Pengguna tidak diketahui') }}</strong>
                  <small class="meta">{{ notificationLabel(r.notification_status) }}</small>
                </span>
                <span v-if="r.acknowledged_at" class="recipient-ack meta mono">
                  {{ formatDateTime(r.acknowledged_at) }}
                </span>
                <span v-else class="recipient-ack status-chip warn">Belum</span>
              </li>
            </ul>
          </section>

          <!-- Tindak lanjut insiden -->
          <section class="card" aria-labelledby="assignments-title">
            <h2 id="assignments-title">Tindak lanjut insiden</h2>
            <p v-if="!inc.assignments?.length" class="meta">Belum ada satpam yang ditugaskan.</p>
            <ul v-else class="assignment-list">
              <li v-for="item in inc.assignments" :key="item.id" class="assignment-item">
                <div class="assignment-info">
                  <strong>{{ guardName(item.assigned_to_user_id) }}</strong>
                  <small class="meta mono">Ditugaskan {{ formatDateTime(item.assigned_at) }}</small>
                </div>
                <div class="assignment-status">
                  <span class="badge" :class="statusBadgeClass(item.status)">
                    {{ incidentAssignmentStatusLabel(item.status) }}
                  </span>
                  <button
                    v-if="item.status !== 'completed' && item.status !== 'cancelled'"
                    type="button"
                    class="secondary"
                    :disabled="submitting"
                    @click="askMarkAssignment(item.id, 'completed')"
                  >
                    Tandai selesai
                  </button>
                  <button
                    v-if="item.status !== 'completed' && item.status !== 'cancelled'"
                    type="button"
                    class="danger"
                    :disabled="submitting"
                    @click="askMarkAssignment(item.id, 'cancelled')"
                  >
                    Batalkan
                  </button>
                </div>
              </li>
            </ul>
          </section>

          <!-- Tolak insiden -->
          <section class="card danger-zone" aria-labelledby="reject-title">
            <h2 id="reject-title">Tolak insiden</h2>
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
        </div>
      </div>

      <ModalDialog
        :open="statusOpen"
        title="Ubah status"
        size="lg"
        @update:open="(open: boolean) => { if (!open) statusOpen = false; }"
      >
        <form class="modal-form incident-modal-form" @submit.prevent="saveStatus">
          <ValidationSummary :errors="validation" />
          <label class="field">
            Status
            <select v-model="status">
              <option v-for="option in allowedStatusOptions" :key="option" :value="option">
                {{ STATUS_LABELS[option] }}
              </option>
            </select>
          </label>
          <p class="meta">Perubahan status akan divalidasi server.</p>
          <label class="field">
            Catatan status {{ needsStatusReason ? '(wajib)' : '(opsional)' }}
            <textarea
              v-model="triageNote"
              rows="2"
              placeholder="Catatan tambahan untuk perubahan status..."
            />
          </label>
          <div class="actions">
            <button type="button" class="secondary" @click="statusOpen = false">Batal</button>
            <button type="submit" class="primary" :disabled="submitting">
              {{ submitting ? 'Menyimpan...' : 'Simpan status' }}
            </button>
          </div>
        </form>
      </ModalDialog>

      <ModalDialog
        :open="priorityOpen"
        title="Ubah prioritas"
        size="lg"
        @update:open="(open: boolean) => { if (!open) priorityOpen = false; }"
      >
        <form class="modal-form incident-modal-form" @submit.prevent="savePriority">
          <ValidationSummary :errors="validation" />
          <label class="field">
            Prioritas
            <select v-model="priority">
              <option v-for="p in priorities" :key="p.id" :value="p.id">{{ p.name }}</option>
              <option v-if="!priorities.length" :value="priority">{{ priority }}</option>
            </select>
          </label>
          <label class="field">
            Alasan perubahan prioritas
            <span aria-hidden="true" style="color:var(--danger,#ef4444);"> *</span>
            <input v-model="reason" placeholder="Wajib diisi untuk ubah prioritas" />
          </label>
          <div class="actions">
            <button type="button" class="secondary" @click="priorityOpen = false">Batal</button>
            <button
              type="submit"
              class="primary"
              :disabled="!reason.trim() || submitting"
            >
              {{ submitting ? 'Menyimpan...' : 'Simpan prioritas' }}
            </button>
          </div>
        </form>
      </ModalDialog>

      <ModalDialog
        :open="assignOpen"
        title="Tugaskan satpam"
        size="lg"
        @update:open="(open: boolean) => { if (!open) assignOpen = false; }"
      >
        <form class="modal-form incident-modal-form" @submit.prevent="doAssign">
          <label class="field">
            Satpam
            <select v-model="assigned">
              <option value="">Pilih satpam...</option>
              <option v-for="g in availableGuards" :key="g.id" :value="g.id">{{ g.name }}</option>
            </select>
          </label>
          <p v-if="!guards.length" class="meta">Tidak ada satpam aktif.</p>
          <p v-else-if="!availableGuards.length" class="meta">Semua satpam aktif sudah ditugaskan.</p>
          <div class="actions">
            <button type="button" class="secondary" @click="assignOpen = false">Batal</button>
            <button type="submit" class="primary" :disabled="!assigned || submitting">
              {{ submitting ? 'Menugaskan...' : 'Tugaskan' }}
            </button>
          </div>
        </form>
      </ModalDialog>

      <ModalDialog
        :open="actionOpen"
        title="Catat tindakan"
        size="lg"
        @update:open="(open: boolean) => { if (!open) actionOpen = false; }"
      >
        <form class="modal-form incident-modal-form" @submit.prevent="doAddAction">
          <div class="form-grid-2">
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
              <span v-if="resolutionFile" class="meta">{{ resolutionFile.name }}</span>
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
            <button type="button" class="secondary" @click="actionOpen = false">Batal</button>
            <button type="submit" class="primary" :disabled="submitting">
              {{ submitting ? 'Mencatat...' : 'Catat tindakan' }}
            </button>
          </div>
        </form>
      </ModalDialog>

      <ModalDialog
        :open="lightboxIndex >= 0"
        :title="lightboxItem?.caption ?? 'Bukti visual'"
        size="lg"
        @update:open="(open: boolean) => { if (!open) lightboxIndex = -1; }"
      >
        <div v-if="lightboxItem" class="lightbox">
          <AuthorizedImage :path="lightboxItem.path" :alt="lightboxItem.caption" class="lightbox-img" />
          <div class="lightbox-meta">
            <span>{{ lightboxItem.meta }}</span>
            <span>{{ lightboxIndex + 1 }} / {{ galleryItems.length }}</span>
          </div>
          <div class="lightbox-actions">
            <button v-if="galleryItems.length > 1" type="button" class="secondary" @click="stepLightbox(-1)">
              <ChevronLeft class="icon-xs" aria-hidden="true" /> Sebelumnya
            </button>
            <a class="secondary" :href="evidenceUrl(lightboxItem.path)" target="_blank" rel="noopener">
              <Download class="icon-xs" aria-hidden="true" /> Unduh asli
            </a>
            <button v-if="galleryItems.length > 1" type="button" class="secondary" @click="stepLightbox(1)">
              Berikutnya <ChevronRight class="icon-xs" aria-hidden="true" />
            </button>
          </div>
        </div>
      </ModalDialog>

      <ConfirmDialog
        v-model:open="confirmPdf"
        title="Buat dokumen PDF"
        message="Membuat versi PDF baru. Versi lama tidak ditimpa."
        confirm-label="Buat PDF"
        @confirm="doPdf"
      />
      <ConfirmDialog
        :open="pendingAssignment !== null"
        title="Ubah status tindak lanjut"
        :message="pendingAssignment?.status === 'cancelled'
          ? 'Batalkan tindak lanjut ini? Status batal bersifat final.'
          : 'Tandai tindak lanjut ini selesai?'"
        :danger="pendingAssignment?.status === 'cancelled'"
        :confirm-label="pendingAssignment?.status === 'cancelled' ? 'Batalkan' : 'Tandai selesai'"
        :confirm-disabled="pendingAssignment?.status === 'completed' && !pendingAssignment?.note.trim()"
        @update:open="(open: boolean) => { if (!open) pendingAssignment = null; }"
        @confirm="doMarkAssignment"
      >
        <label v-if="pendingAssignment?.status === 'completed'" class="field">
          Catatan penyelesaian
          <textarea
            rows="3"
            :value="pendingAssignment?.note ?? ''"
            placeholder="Jelaskan hasil tindak lanjut..."
            @input="pendingAssignment && (pendingAssignment.note = ($event.target as HTMLTextAreaElement).value)"
          />
        </label>
      </ConfirmDialog>
      <ConfirmDialog
        v-model:open="confirmReject"
        title="Tolak insiden"
        message="Insiden akan ditandai sebagai ditolak dan tidak bisa dibatalkan. Tercatat audit."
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
  background: var(--glass-border-color);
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
  background: var(--sem-blue);
  border: 2px solid var(--bg-canvas);
  box-shadow: 0 0 0 2px var(--glass-border-strong);
}

.timeline-content {
  padding: 10px 12px;
  background: var(--glass-input);
  border-radius: 8px;
  border: 1px solid var(--glass-border-color);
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
  background: var(--glass-input);
  border-radius: 8px;
  border: 1px solid var(--glass-border-color);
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

.detail-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 340px;
  gap: 12px;
  align-items: start;
}
.detail-main {
  display: grid;
  gap: 12px;
  min-width: 0;
}
.detail-aside {
  position: sticky;
  top: 12px;
  display: grid;
  gap: 12px;
  min-width: 0;
}
.quick-actions {
  display: grid;
  gap: 8px;
}
.quick-btn {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  justify-content: flex-start;
}
.docs-list {
  display: grid;
  gap: 4px;
  border-top: 1px solid var(--divider-color);
  padding-top: 10px;
}
.docs-list h3 {
  margin: 0;
  font-size: 11px;
  font-weight: 500;
  letter-spacing: 0;
  color: var(--text-muted);
}
.recipient-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  gap: 10px;
}
.recipient-item {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 0;
}
.recipient-avatar {
  flex: 0 0 auto;
  width: 30px;
  height: 30px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 11px;
  font-weight: 500;
  color: var(--text-primary);
}
.recipient-meta {
  display: grid;
  min-width: 0;
}
.recipient-meta strong {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.recipient-ack {
  margin-left: auto;
  flex-shrink: 0;
  font-size: 11px;
}
.evidence-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(150px, 1fr));
  gap: 10px;
}
.evidence-cell {
  display: grid;
  gap: 6px;
  min-width: 0;
}
.evidence-thumb-btn {
  display: block;
  width: 100%;
  padding: 0;
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
  overflow: hidden;
  background: var(--glass-input);
  cursor: zoom-in;
}
.evidence-thumb-btn.small {
  width: 96px;
}
.evidence-thumb {
  display: block;
  width: 100%;
  height: 118px;
  object-fit: cover;
}
.evidence-thumb.small {
  height: 72px;
}
.evidence-caption {
  margin: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.evidence-file {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 12px;
  border: 1px dashed var(--glass-border-strong);
  border-radius: 10px;
  min-width: 0;
}
.danger-zone {
  border-color: var(--sem-red-border, var(--glass-border-color));
}
.incident-modal-form {
  grid-template-columns: 1fr;
}
.form-grid-2 {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}
@media (max-width: 560px) {
  .form-grid-2 {
    grid-template-columns: 1fr;
  }
}
.lightbox {
  display: grid;
  gap: 10px;
}
.lightbox-img {
  width: 100%;
  max-height: 62vh;
  object-fit: contain;
  border-radius: 10px;
  background: var(--glass-input);
}
.lightbox-meta {
  display: flex;
  justify-content: space-between;
  gap: 8px;
  color: var(--text-muted);
  font-size: 11.5px;
  min-width: 0;
}
.lightbox-meta span:first-child {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.lightbox-actions {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
  justify-content: space-between;
}
.lightbox-actions .secondary {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}
@media (max-width: 1024px) {
  .detail-layout {
    grid-template-columns: 1fr;
  }
  .detail-aside {
    position: static;
  }
}
</style>
