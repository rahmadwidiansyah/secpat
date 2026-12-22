<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RouterLink, useRoute } from 'vue-router';
import { ArrowLeft, ChevronLeft, ChevronRight, Copy, Download, Maximize2 } from '@lucide/vue';
import { api, apiPathFromDownloadPath } from '../../api/client';
import { getPatrolSession, forceCompletePatrolSession, promotePatrolFinding, type PatrolCheckpointDetail, type PatrolFinding, type PatrolMedia, type PatrolSessionDetail } from '../../api/patrol';
import { formatDateTime } from '../../lib/datetime';
import { geotagLabel } from '../../lib/geotag';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import AuthorizedImage from '../../components/media/AuthorizedImage.vue';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';

const route = useRoute();
const session = ref<PatrolSessionDetail | null>(null);
const loading = ref(true);
const error = ref<string | null>(null);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    session.value = await getPatrolSession(route.params.id as string);
  } catch {
    error.value = 'Tidak bisa memuat detail sesi patroli.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

// Supervisor safety valve: the guard's device may be stuck (system error), so
// the round can be closed from here with a mandatory reason.
const canForceComplete = computed(() => session.value?.status === 'in_progress');
const forceCompleted = computed(() => {
  const raw = session.value?.completion_summary?.force_completed;
  return raw && typeof raw === 'object'
    ? raw as { reason?: string; by_user_id?: string; at?: string }
    : null;
});
const summaryEntries = computed(() =>
  Object.entries(session.value?.completion_summary ?? {}).filter(
    ([key, value]) => key !== 'force_completed' && typeof value !== 'object',
  ),
);
const forceOpen = ref(false);
const forceReason = ref('');
const forcing = ref(false);
const forceError = ref<string | null>(null);

function openForceComplete() {
  forceReason.value = '';
  forceError.value = null;
  forceOpen.value = true;
}

async function confirmForceComplete() {
  if (!session.value || forcing.value) return;
  const reason = forceReason.value.trim();
  if (reason.length < 10) {
    forceError.value = 'Alasan wajib diisi, minimal 10 karakter.';
    return;
  }
  forcing.value = true;
  forceError.value = null;
  try {
    await forceCompletePatrolSession(session.value.id, reason);
    forceOpen.value = false;
    await load();
  } catch (e: any) {
    forceError.value = e?.response?.data?.message ?? 'Gagal menandai selesai. Coba lagi.';
  } finally {
    forcing.value = false;
  }
}

const findings = computed<PatrolFinding[]>(() => session.value?.findings ?? []);
const URGENCY_LABELS: Record<string, string> = {
  low: 'Rendah',
  medium: 'Sedang',
  high: 'Tinggi',
  urgent: 'Darurat',
};
function urgencyLabel(urgency: string) {
  return URGENCY_LABELS[urgency] ?? formatStatusLabel(urgency);
}
function handlingLabel(status: string) {
  if (status === 'resolved') return 'Sudah ditangani';
  if (status === 'open') return 'Belum ditangani';
  return formatStatusLabel(status);
}
function sourceLabel(source: string) {
  return source === 'checklist' ? 'Checklist' : 'Manual';
}

const promotingId = ref<string | null>(null);
const promoteError = ref<string | null>(null);

async function promoteFinding(finding: PatrolFinding) {
  if (!session.value || promotingId.value) return;
  const confirmed = window.confirm(
    `Promosikan temuan "${finding.note}" menjadi insiden?`,
  );
  if (!confirmed) return;
  promotingId.value = finding.id;
  promoteError.value = null;
  try {
    await promotePatrolFinding(session.value.id, finding.id);
    await load();
  } catch (e: any) {
    promoteError.value =
      e?.response?.data?.message ?? 'Gagal mempromosikan temuan. Coba lagi.';
  } finally {
    promotingId.value = null;
  }
}

type Evidence = PatrolMedia & { faceResult: string | null; faceReviewStatus: string | null };
const evidenceFilter = ref<'all' | 'checkpoint_photo' | 'random_selfie'>('all');
const evidence = computed<Evidence[]>(() =>
  (session.value?.events ?? []).flatMap(event =>
    (event.media ?? []).map(media => ({
      ...media,
      faceResult: event.face_verification?.result ?? null,
      faceReviewStatus: event.face_verification?.review_status ?? null,
    })),
  ),
);
const filteredEvidence = computed(() =>
  evidenceFilter.value === 'all'
    ? evidence.value
    : evidence.value.filter(item => item.media_role === evidenceFilter.value),
);
function needsReview(item: Evidence) {
  return item.faceResult === 'failed' || item.faceResult === 'manual_review' || item.faceReviewStatus === 'pending';
}

const evidenceRoles = [
  { value: 'all', label: 'Semua' },
  { value: 'checkpoint_photo', label: 'Foto checkpoint' },
  { value: 'random_selfie', label: 'Selfie acak' },
] as const;

function evidenceCount(role: string) {
  return role === 'all'
    ? evidence.value.length
    : evidence.value.filter(item => item.media_role === role).length;
}

function roleLabel(role: string) {
  if (role === 'checkpoint_photo') return 'Foto checkpoint';
  if (role === 'random_selfie') return 'Selfie acak';
  return role;
}

function shortHash(hash: string) {
  return `${hash.slice(0, 10)}…${hash.slice(-6)}`;
}

function gpsLabel(item: { latitude?: number | null; longitude?: number | null; gps_accuracy_m?: number | null }) {
  if (item.latitude == null || item.longitude == null) return 'Tidak tersedia';
  const accuracy = item.gps_accuracy_m ? ` ±${item.gps_accuracy_m}m` : '';
  return `${item.latitude}, ${item.longitude}${accuracy}`;
}

function timeOnly(value?: string | null) {
  if (!value) return '-';
  const date = new Date(value);
  return Number.isNaN(date.getTime())
    ? '-'
    : date.toLocaleTimeString('id-ID', { hour: '2-digit', minute: '2-digit' });
}

const selectedEvidence = ref<Evidence | null>(null);
const copiedHash = ref<string | null>(null);

async function copyHash(hash?: string | null) {
  if (!hash) return;
  try {
    await navigator.clipboard.writeText(hash);
    copiedHash.value = hash;
    setTimeout(() => {
      if (copiedHash.value === hash) copiedHash.value = null;
    }, 1600);
  } catch {
    // Clipboard bisa diblokir browser; jangan tampilkan konfirmasi palsu.
  }
}

async function downloadEvidence(item: PatrolMedia) {
  if (!item.download_path) return;
  try {
    const { data } = await api.get(apiPathFromDownloadPath(item.download_path), {
      responseType: 'blob',
    });
    const url = URL.createObjectURL(data as Blob);
    const anchor = document.createElement('a');
    anchor.href = url;
    anchor.download = `${item.media_role}-${item.id}.${item.mime_type?.split('/')[1] ?? 'bin'}`;
    anchor.click();
    URL.revokeObjectURL(url);
  } catch {
    // Kegagalan unduh tidak boleh membuat halaman macet.
  }
}

const selfieChallengeIds = computed(
  () => new Set(session.value?.route_snapshot?.selfie_challenges ?? []),
);
function checkpointRequirements(checkpoint: { photo_required: boolean; checkpoint_id: string }) {
  const requirements: string[] = [];
  if (checkpoint.photo_required) requirements.push('Foto wajib');
  if (selfieChallengeIds.value.has(checkpoint.checkpoint_id)) requirements.push('Selfie acak');
  return requirements;
}

const selectedCheckpoint = ref<PatrolCheckpointDetail | null>(null);

const visitedCount = computed(() =>
  (session.value?.checkpoints ?? []).filter(
    (c) => c.status === 'visited' || Boolean(c.visited_at_device),
  ).length,
);
const totalCheckpoints = computed(() => session.value?.checkpoints.length ?? 0);
const progressPercent = computed(() =>
  totalCheckpoints.value ? Math.round((visitedCount.value / totalCheckpoints.value) * 100) : 0,
);

const durationLabel = computed(() => {
  const start = session.value?.started_at_server;
  const end = session.value?.completed_at_server;
  if (!start || !end) return '-';
  const ms = new Date(end).getTime() - new Date(start).getTime();
  if (Number.isNaN(ms) || ms < 0) return '-';
  const minutes = Math.round(ms / 60000);
  const hours = Math.floor(minutes / 60);
  const rest = minutes % 60;
  return hours > 0 ? `${hours} jam ${rest} menit` : `${rest} menit`;
});

const EVENT_TYPE_LABELS: Record<string, string> = {
  session_started: 'Sesi dimulai',
  session_completed: 'Sesi selesai',
  session_cancelled: 'Sesi dibatalkan',
  checkpoint_visited: 'Checkpoint dikunjungi',
  checkpoint_completed: 'Checkpoint selesai',
  photo_captured: 'Foto diambil',
  selfie_challenge: 'Tantangan selfie',
  incident_reported: 'Insiden dilaporkan',
};

function eventTypeLabel(type: string): string {
  return EVENT_TYPE_LABELS[type] ?? type.replace(/_/g, ' ');
}

const VALIDATION_LABELS: Record<string, string> = {
  valid: 'Valid',
  invalid: 'Tidak valid',
  warning: 'Peringatan',
};

function validationLabel(status: string): string {
  return VALIDATION_LABELS[status] ?? formatStatusLabel(status);
}

const CHECKLIST_RESULT_LABELS: Record<string, string> = {
  pass: 'Lulus',
  passed: 'Lulus',
  fail: 'Tidak lulus',
  failed: 'Gagal',
  ok: 'Baik',
  yes: 'Ya',
  no: 'Tidak',
};

function checklistResultLabel(result: string): string {
  return CHECKLIST_RESULT_LABELS[result] ?? formatStatusLabel(result);
}

const evidenceIndex = computed(() =>
  selectedEvidence.value
    ? filteredEvidence.value.findIndex((item) => item.id === selectedEvidence.value?.id)
    : -1,
);

function stepEvidence(delta: number) {
  const list = filteredEvidence.value;
  if (!list.length || evidenceIndex.value < 0) return;
  selectedEvidence.value = list[(evidenceIndex.value + delta + list.length) % list.length];
}
</script>

<template>
  <main>
    <PageTopbar title="Detail patroli" :subtitle="session ? `${session.route?.code ?? ''} ${session.route?.name ?? ''}` : 'Rincian checkpoint, timeline, dan bukti'">
      <template #actions>
        <RouterLink to="/admin/patrol" class="secondary">
          <ArrowLeft class="icon-xs" aria-hidden="true" /> Kembali ke monitor
        </RouterLink>
      </template>
    </PageTopbar>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!session" title="Tidak ditemukan" message="Sesi patroli tidak ditemukan." />
    <template v-else>
      <section class="card session-head">
        <div class="detail-heading">
          <div class="guard-head">
            <span class="guard-avatar" aria-hidden="true">{{ (session.guard?.name ?? '?').slice(0, 1) }}</span>
            <div>
              <h2>{{ session.guard?.name ?? session.guard_user_id }}</h2>
              <p class="meta">
                <span class="mono">{{ session.route?.code }}</span> {{ session.route?.name }} · Mode {{ formatStatusLabel(session.sequence_mode_snapshot) }}
              </p>
            </div>
          </div>
          <div class="head-actions">
            <span class="badge" :class="statusBadgeClass(session.status)">{{ formatStatusLabel(session.status) }}</span>
            <button
              v-if="canForceComplete"
              type="button"
              class="danger"
              @click="openForceComplete"
            >
              Tandai selesai
            </button>
          </div>
        </div>
        <div class="progress-row">
          <div
            class="progress-track"
            role="progressbar"
            :aria-valuenow="progressPercent"
            aria-valuemin="0"
            aria-valuemax="100"
            :aria-label="`Progress checkpoint ${progressPercent} persen`"
          >
            <div class="progress-fill" :style="{ width: `${progressPercent}%` }" />
          </div>
          <span class="meta">{{ visitedCount }} dari {{ totalCheckpoints }} checkpoint dikunjungi</span>
        </div>
      </section>

      <div class="detail-layout">
        <div class="detail-main">
          <section class="card" aria-labelledby="checkpoints-title">
            <h2 id="checkpoints-title">Checkpoint</h2>
            <EmptyState v-if="!session.checkpoints.length" title="Kosong" message="Sesi ini tidak punya checkpoint." />
            <ul v-else class="checkpoint-list">
              <li v-for="c in session.checkpoints" :key="c.id" class="checkpoint-item">
                <span class="checkpoint-order mono">{{ c.planned_order ?? '-' }}</span>
                <div class="checkpoint-main">
                  <div class="checkpoint-title">
                    <strong><span class="mono">{{ c.code }}</span> {{ c.name }}</strong>
                    <span class="badge" :class="statusBadgeClass(c.status)">{{ formatStatusLabel(c.status) }}</span>
                  </div>
                  <span class="meta">
                    {{ c.zone_name ?? '-' }} / {{ c.building_name ?? '-' }}
                    <template v-if="c.visited_at_device"> · {{ formatDateTime(c.visited_at_device) }}</template>
                  </span>
                  <div v-if="checkpointRequirements(c).length" class="chip-row">
                    <span
                      v-for="requirement in checkpointRequirements(c)"
                      :key="requirement"
                      class="status-chip warn"
                    >{{ requirement }}</span>
                  </div>
                  <ul v-if="c.checklist_results.length" class="stack checklist-mini">
                    <li v-for="r in c.checklist_results" :key="r.item_key">
                      <span>{{ r.label }}: <strong>{{ checklistResultLabel(r.result) }}</strong><span v-if="r.note"> ({{ r.note }})</span></span>
                    </li>
                  </ul>
                </div>
                <button type="button" class="secondary detail-btn" @click="selectedCheckpoint = c">Detail</button>
              </li>
            </ul>
          </section>

          <section class="card" aria-labelledby="findings-title">
            <h2 id="findings-title">Temuan</h2>
            <p v-if="promoteError" class="field-error" role="alert">{{ promoteError }}</p>
            <EmptyState v-if="!findings.length" title="Kosong" message="Tidak ada temuan patroli pada sesi ini." />
            <ul v-else class="findings-list">
              <li v-for="f in findings" :key="f.id" class="finding-item" :data-testid="`finding-${f.id}`">
                <div class="finding-head">
                  <strong>{{ f.note }}</strong>
                  <span class="badge" :class="f.urgency === 'urgent' || f.urgency === 'high' ? 'danger' : 'warn'">
                    Urgensi: {{ urgencyLabel(f.urgency) }}
                  </span>
                  <span class="badge" :class="f.handling_status === 'resolved' ? 'success' : 'warn'">
                    {{ handlingLabel(f.handling_status) }}
                  </span>
                  <span class="badge">{{ sourceLabel(f.source) }}</span>
                </div>
                <span class="meta">
                  ID: <span class="mono">{{ f.id }}</span>
                  <template v-if="f.checkpoint_name"> · {{ f.checkpoint_name }}</template>
                  <template v-if="f.zone_name"> · {{ f.zone_name }}</template>
                  · {{ f.photo_count }} foto
                  <template v-if="f.occurred_at_device"> · {{ formatDateTime(f.occurred_at_device) }}</template>
                </span>
                <p v-if="f.resolution_note" class="meta">Penyelesaian: {{ f.resolution_note }}</p>
                <p v-if="f.incident" class="meta">
                  Insiden tertaut:
                  <RouterLink :to="`/admin/incidents/${f.incident.id}`">
                    {{ f.incident.report_number ?? f.incident.title }}
                  </RouterLink>
                  · {{ formatStatusLabel(f.incident.status) }}
                </p>
                <button
                  v-if="f.can_promote"
                  type="button"
                  class="secondary detail-btn"
                  :disabled="promotingId === f.id"
                  @click="promoteFinding(f)"
                >
                  {{ promotingId === f.id ? 'Mempromosikan…' : 'Promosikan ke insiden' }}
                </button>
              </li>
            </ul>
          </section>

          <section class="card" aria-labelledby="timeline-title">
            <h2 id="timeline-title">Timeline event</h2>
            <EmptyState v-if="!session.events.length" title="Kosong" message="Belum ada event pada sesi ini." />
            <ol v-else class="timeline">
              <li v-for="e in session.events" :key="e.id" class="timeline-item">
                <div class="timeline-dot" aria-hidden="true" />
                <div class="timeline-content">
                  <div class="timeline-header">
                    <strong class="timeline-type">{{ eventTypeLabel(e.event_type) }}</strong>
                    <span class="meta timeline-meta mono">
                      {{ timeOnly(e.occurred_at_device) }} · {{ formatDateTime(e.received_at_server) }}
                    </span>
                  </div>
                  <div class="timeline-facts">
                    <span class="badge" :class="statusBadgeClass(e.validation_status)">{{ validationLabel(e.validation_status) }}</span>
                    <span v-if="e.validation_reason" class="meta">{{ e.validation_reason }}</span>
                    <span class="meta mono">
                      GPS {{ e.latitude ?? '-' }}, {{ e.longitude ?? '-' }}<template v-if="e.gps_accuracy_m"> ±{{ e.gps_accuracy_m }}m</template>
                    </span>
                    <span v-if="e.face_verification" class="meta">
                      Wajah: {{ formatStatusLabel(e.face_verification.result) }}
                      <span
                        v-if="e.face_verification.review_status === 'pending' || e.face_verification.result === 'failed' || e.face_verification.result === 'manual_review'"
                        class="status-chip warn"
                      >
                        Perlu review
                      </span>
                    </span>
                  </div>
                  <div v-if="e.media.length" class="timeline-media">
                    <template v-for="m in e.media" :key="m.id">
                      <button
                        v-if="m.mime_type?.startsWith('image/') && m.download_path"
                        type="button"
                        class="evidence-open-btn"
                        :aria-label="`Lihat bukti ${roleLabel(m.media_role)}`"
                        @click="selectedEvidence = { ...m, faceResult: e.face_verification?.result ?? null, faceReviewStatus: e.face_verification?.review_status ?? null }"
                      >
                        <AuthorizedImage
                          :path="m.download_path"
                          :alt="`Bukti ${roleLabel(m.media_role)}`"
                          class="timeline-thumb"
                        />
                      </button>
                      <button
                        v-if="m.download_path"
                        type="button"
                        class="secondary"
                        @click="downloadEvidence(m)"
                      >
                        <Download class="icon-xs" aria-hidden="true" /> {{ roleLabel(m.media_role) }}
                      </button>
                      <span v-else class="meta">{{ roleLabel(m.media_role) }} (media tidak tersedia)</span>
                    </template>
                  </div>
                </div>
              </li>
            </ol>
          </section>

      <section class="card" aria-labelledby="gallery-title">
        <div class="detail-heading" style="margin-bottom: 14px;">
          <div>
            <h2 id="gallery-title">Galeri bukti</h2>
            <p class="meta">Verifikasi hash dan unduh dokumentasi lapangan.</p>
          </div>
          <div class="filter-tabs" role="tablist" aria-label="Filter bukti">
            <button
              v-for="role in evidenceRoles"
              :key="role.value"
              type="button"
              role="tab"
              class="filter-tab"
              :class="{ active: evidenceFilter === role.value }"
              :aria-selected="evidenceFilter === role.value"
              @click="evidenceFilter = role.value"
            >
              {{ role.label }} ({{ evidenceCount(role.value) }})
            </button>
          </div>
        </div>
        <EmptyState v-if="!filteredEvidence.length" title="Kosong" message="Belum ada bukti foto pada sesi ini." />
        <div v-else class="evidence-grid">
          <article
            v-for="(item, index) in filteredEvidence"
            :key="item.id"
            class="card evidence-card"
            :class="{ 'needs-review': needsReview(item) }"
            :data-testid="needsReview(item) ? 'evidence-needs-review' : 'evidence-item'"
          >
            <button type="button" class="evidence-cover" @click="selectedEvidence = item">
              <AuthorizedImage
                v-if="item.mime_type?.startsWith('image/') && item.download_path"
                :path="item.download_path"
                :alt="`Bukti ${roleLabel(item.media_role)}`"
              />
              <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
              <span class="evidence-cover-overlay">
                <span class="evidence-cover-badges">
                  <span class="badge">{{ roleLabel(item.media_role) }}</span>
                  <span class="badge mono">#{{ index + 1 }}</span>
                </span>
                <span class="evidence-cover-caption">
                  <strong>{{ item.caption || roleLabel(item.media_role) }}</strong>
                  <small>Klik untuk perbesar bukti</small>
                  <small v-if="geotagLabel(item)" class="mono evidence-geotag">{{ geotagLabel(item) }}</small>
                </span>
              </span>
            </button>
            <div class="evidence-body">
              <div class="evidence-facts">
                <span>GPS: <strong class="mono">{{ gpsLabel(item) }}</strong></span>
                <span class="mono">{{ timeOnly(item.captured_at_device) }}</span>
              </div>
              <button
                v-if="item.sha256"
                type="button"
                class="hash-pill"
                :title="`Klik untuk menyalin SHA-256 lengkap`"
                @click="copyHash(item.sha256)"
              >
                <span class="mono">
                  {{ copiedHash === item.sha256 ? 'Hash tersalin' : `SHA: ${shortHash(item.sha256)}` }}
                </span>
                <Copy class="icon-xs" aria-hidden="true" />
              </button>
              <div class="evidence-actions">
                <button type="button" class="secondary" @click="selectedEvidence = item">
                  <Maximize2 class="icon-xs" aria-hidden="true" /> Detail
                </button>
                <button
                  v-if="item.download_path"
                  type="button"
                  class="secondary"
                  @click="downloadEvidence(item)"
                >
                  <Download class="icon-xs" aria-hidden="true" /> Unduh
                </button>
              </div>
            </div>
          </article>
        </div>
      </section>

      <section class="card" aria-labelledby="unlinked-title">
        <div class="detail-heading" style="margin-bottom: 14px;">
          <div>
            <h2 id="unlinked-title">Bukti belum tertaut</h2>
            <p class="meta">Foto/selfie yang terunggah tetapi belum bisa dihubungkan ke checkpoint tertentu.</p>
          </div>
        </div>
        <EmptyState
          v-if="!session.unlinked_media?.length"
          title="Kosong"
          message="Semua bukti sesi ini sudah tertaut ke event patroli."
        />
        <div v-else class="evidence-grid">
          <article
            v-for="item in session.unlinked_media"
            :key="item.media_id ?? item.id"
            class="card evidence-card"
            data-testid="unlinked-evidence"
          >
            <button type="button" class="evidence-cover" @click="selectedEvidence = { ...item, faceResult: null, faceReviewStatus: null }">
              <AuthorizedImage
                v-if="item.mime_type?.startsWith('image/') && item.download_path"
                :path="item.download_path"
                alt="Bukti belum tertaut"
              />
              <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
              <span class="evidence-cover-overlay">
                <span class="evidence-cover-badges">
                  <span class="badge">{{ roleLabel(item.media_role ?? 'media') }}</span>
                </span>
                <span class="evidence-cover-caption">
                  <strong>Belum tertaut</strong>
                  <small>Klik untuk perbesar bukti</small>
                  <small v-if="geotagLabel(item)" class="mono evidence-geotag">{{ geotagLabel(item) }}</small>
                </span>
              </span>
            </button>
            <div class="evidence-body">
              <div class="evidence-facts">
                <span>GPS: <strong class="mono">{{ gpsLabel(item) }}</strong></span>
                <span class="mono">{{ timeOnly(item.captured_at_device) }}</span>
              </div>
              <button
                v-if="item.sha256"
                type="button"
                class="hash-pill"
                title="Klik untuk menyalin SHA-256 lengkap"
                @click="copyHash(item.sha256)"
              >
                <span class="mono">
                  {{ copiedHash === item.sha256 ? 'Hash tersalin' : `SHA: ${shortHash(item.sha256)}` }}
                </span>
                <Copy class="icon-xs" aria-hidden="true" />
              </button>
              <div class="evidence-actions">
                <button
                  v-if="item.download_path"
                  type="button"
                  class="secondary"
                  @click="downloadEvidence(item)"
                >
                  <Download class="icon-xs" aria-hidden="true" /> Unduh
                </button>
              </div>
            </div>
          </article>
        </div>
      </section>

        </div>

        <div class="detail-aside">
          <section class="card" aria-labelledby="summary-title">
            <h2 id="summary-title">Ringkasan sesi</h2>
            <dl class="facts aside-facts">
              <div><dt>Mulai (perangkat)</dt><dd class="mono">{{ formatDateTime(session.started_at_device) }}</dd></div>
              <div><dt>Mulai (server)</dt><dd class="mono">{{ formatDateTime(session.started_at_server) }}</dd></div>
              <div><dt>Selesai (perangkat)</dt><dd class="mono">{{ formatDateTime(session.completed_at_device) }}</dd></div>
              <div><dt>Selesai (server)</dt><dd class="mono">{{ formatDateTime(session.completed_at_server) }}</dd></div>
              <div><dt>Durasi</dt><dd>{{ durationLabel }}</dd></div>
              <div><dt>Mode urutan</dt><dd>{{ formatStatusLabel(session.sequence_mode_snapshot) }}</dd></div>
              <div v-for="([key, value]) in summaryEntries" :key="key">
                <dt>{{ formatStatusLabel(String(key)) }}</dt>
                <dd>{{ typeof value === 'boolean' ? (value ? 'Ya' : 'Tidak') : value }}</dd>
              </div>
              <div v-if="forceCompleted">
                <dt>Dihentikan supervisor</dt>
                <dd>
                  {{ forceCompleted.reason }}
                  <span class="meta mono">· {{ formatDateTime(forceCompleted.at) }}</span>
                </dd>
              </div>
            </dl>
          </section>

          <section class="card" aria-labelledby="face-title">
            <h2 id="face-title">Verifikasi wajah</h2>
            <EmptyState v-if="!session.face_verifications.length" title="Kosong" message="Tidak ada verifikasi wajah pada sesi ini." />
            <ul v-else class="stack">
              <li v-for="f in session.face_verifications" :key="f.id" class="face-item">
                <span class="badge" :class="statusBadgeClass(f.result)">{{ formatStatusLabel(f.result) }}</span>
                <span class="meta">Liveness {{ formatStatusLabel(f.liveness_result ?? '-') }} · {{ f.model_version ?? '-' }}</span>
                <span class="meta mono">{{ formatDateTime(f.performed_at_device) }}</span>
                <span
                  v-if="f.review_status === 'pending' || f.result === 'failed' || f.result === 'manual_review'"
                  class="status-chip warn"
                >
                  Perlu review
                </span>
                <span v-else class="meta">Review: {{ formatStatusLabel(f.review_status) }}</span>
                <p v-if="f.review_note" class="meta face-note">{{ f.review_note }}</p>
              </li>
            </ul>
          </section>
        </div>
      </div>
    </template>
    <ModalDialog
      :open="selectedCheckpoint !== null"
      :title="selectedCheckpoint ? `${selectedCheckpoint.code} · ${selectedCheckpoint.name}` : 'Detail checkpoint'"
      size="lg"
      @update:open="(open: boolean) => { if (!open) selectedCheckpoint = null; }"
    >
      <template v-if="selectedCheckpoint">
        <dl class="facts">
          <div><dt>Urutan</dt><dd class="mono">{{ selectedCheckpoint.planned_order ?? '-' }}</dd></div>
          <div><dt>Zona / Gedung</dt><dd>{{ selectedCheckpoint.zone_name ?? '-' }} / {{ selectedCheckpoint.building_name ?? '-' }}</dd></div>
          <div>
            <dt>Status</dt>
            <dd><span class="badge" :class="statusBadgeClass(selectedCheckpoint.status)">{{ formatStatusLabel(selectedCheckpoint.status) }}</span></dd>
          </div>
          <div><dt>Dikunjungi</dt><dd class="mono">{{ formatDateTime(selectedCheckpoint.visited_at_device) }}</dd></div>
          <div><dt>Jumlah kunjungan</dt><dd>{{ selectedCheckpoint.visit_count }}</dd></div>
          <div><dt>Jeda minimum</dt><dd>{{ selectedCheckpoint.minimum_dwell_seconds }} detik</dd></div>
          <div>
            <dt>Kewajiban</dt>
            <dd>
              <span v-if="checkpointRequirements(selectedCheckpoint).length" class="chip-row">
                <span
                  v-for="requirement in checkpointRequirements(selectedCheckpoint)"
                  :key="requirement"
                  class="status-chip warn"
                >{{ requirement }}</span>
              </span>
              <span v-else class="meta">-</span>
            </dd>
          </div>
        </dl>
        <h3 class="modal-sub">Hasil checklist</h3>
        <p v-if="!selectedCheckpoint.checklist_results.length" class="meta">Tidak ada hasil checklist.</p>
        <ul v-else class="stack">
          <li v-for="r in selectedCheckpoint.checklist_results" :key="r.item_key">
            <span>{{ r.label }}: <strong>{{ checklistResultLabel(r.result) }}</strong><span v-if="r.note"> ({{ r.note }})</span></span>
            <span class="meta mono">{{ formatDateTime(r.checked_at_device) }}</span>
          </li>
        </ul>
        <div class="actions">
          <button type="button" class="secondary" @click="selectedCheckpoint = null">Tutup</button>
        </div>
      </template>
    </ModalDialog>

    <ModalDialog
      :open="selectedEvidence !== null"
      :title="selectedEvidence ? roleLabel(selectedEvidence.media_role) : 'Detail bukti'"
      :subtitle="selectedEvidence?.caption ?? 'Pratinjau bukti patroli'"
      size="lg"
      @update:open="(open: boolean) => { if (!open) selectedEvidence = null; }"
    >
      <template v-if="selectedEvidence">
        <div class="evidence-modal-preview">
          <AuthorizedImage
            v-if="selectedEvidence.mime_type?.startsWith('image/') && selectedEvidence.download_path"
            :path="selectedEvidence.download_path"
            :alt="`Bukti ${roleLabel(selectedEvidence.media_role)}`"
          />
          <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
          <span
            v-if="geotagLabel(selectedEvidence)"
            class="mono evidence-geotag modal-chip"
          >{{ geotagLabel(selectedEvidence) }}</span>
        </div>
        <dl class="facts">
          <div><dt>Jenis</dt><dd>{{ roleLabel(selectedEvidence.media_role) }}</dd></div>
          <div><dt>GPS</dt><dd class="mono">{{ gpsLabel(selectedEvidence) }}</dd></div>
          <div><dt>Diambil</dt><dd class="mono">{{ formatDateTime(selectedEvidence.captured_at_device) }}</dd></div>
          <div v-if="selectedEvidence.sha256">
            <dt>SHA-256</dt>
            <dd class="mono hash-full">{{ selectedEvidence.sha256 }}</dd>
          </div>
        </dl>
        <div class="evidence-actions" style="margin-top: 14px;">
          <button
            v-if="evidenceIndex >= 0 && filteredEvidence.length > 1"
            type="button"
            class="secondary"
            @click="stepEvidence(-1)"
          >
            <ChevronLeft class="icon-xs" aria-hidden="true" /> Sebelumnya
          </button>
          <button
            type="button"
            class="secondary"
            :disabled="!selectedEvidence.sha256"
            @click="copyHash(selectedEvidence.sha256)"
          >
            <Copy class="icon-xs" aria-hidden="true" />
            {{ copiedHash === selectedEvidence.sha256 ? 'Hash tersalin' : 'Salin hash' }}
          </button>
          <button
            v-if="selectedEvidence.download_path"
            type="button"
            class="secondary"
            @click="downloadEvidence(selectedEvidence)"
          >
            <Download class="icon-xs" aria-hidden="true" /> Unduh bukti
          </button>
          <button
            v-if="evidenceIndex >= 0 && filteredEvidence.length > 1"
            type="button"
            class="secondary"
            @click="stepEvidence(1)"
          >
            Berikutnya <ChevronRight class="icon-xs" aria-hidden="true" />
          </button>
          <span v-if="evidenceIndex >= 0" class="meta mono evidence-counter">
            {{ evidenceIndex + 1 }} / {{ filteredEvidence.length }}
          </span>
        </div>
      </template>
    </ModalDialog>

    <ModalDialog
      :open="forceOpen"
      title="Tandai sesi patroli selesai"
      subtitle="Gunakan hanya saat perangkat satpam bermasalah dan putaran tidak bisa diselesaikan sendiri."
      @update:open="(open: boolean) => { if (!open) forceOpen = false; }"
    >
      <label for="force-reason" class="meta">Alasan (tercatat di audit log)</label>
      <textarea
        id="force-reason"
        v-model="forceReason"
        rows="3"
        maxlength="500"
        placeholder="Contoh: aplikasi satpam force close saat scan checkpoint terakhir."
      />
      <p v-if="forceError" class="meta" role="alert">{{ forceError }}</p>
      <div class="actions">
        <button type="button" class="secondary" :disabled="forcing" @click="forceOpen = false">
          Batal
        </button>
        <button type="button" class="danger" :disabled="forcing" @click="confirmForceComplete">
          {{ forcing ? 'Memproses…' : 'Tandai selesai' }}
        </button>
      </div>
    </ModalDialog>
  </main>
</template>

<style scoped>
.filter-tabs {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}
.filter-tab {
  border: 1px solid var(--glass-border-color);
  background: transparent;
  color: var(--text-secondary);
  border-radius: 999px;
  padding: 6px 12px;
  font-size: 12px;
  cursor: pointer;
}
.filter-tab.active {
  background: var(--primary-bg);
  color: var(--primary-fg);
  border-color: transparent;
}
.evidence-card {
  display: flex;
  flex-direction: column;
  overflow: hidden;
  padding: 0;
}
.evidence-cover {
  position: relative;
  display: block;
  width: 100%;
  height: 140px;
  padding: 0;
  border: 0;
  border-bottom: 1px solid var(--glass-border-color);
  background: #0b111e;
  overflow: hidden;
  cursor: pointer;
  color: inherit;
}
.evidence-cover img {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: center;
}
.evidence-cover-empty {
  display: flex;
  align-items: center;
  justify-content: center;
  height: 100%;
  min-height: 80px;
  color: var(--text-muted);
  font-size: 12px;
}
.evidence-cover-overlay {
  position: absolute;
  inset: 0;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  padding: 10px;
  text-align: left;
  background: linear-gradient(to top, rgba(9, 13, 22, 0.85), rgba(9, 13, 22, 0.15) 55%, rgba(9, 13, 22, 0.45));
}
.evidence-cover-badges {
  display: flex;
  justify-content: space-between;
  gap: 6px;
}
.evidence-cover-caption strong {
  display: block;
  color: #f8fafc;
  font-size: 12px;
}
.evidence-cover-caption small {
  color: #cbd5e1;
  font-size: 10.5px;
}
.evidence-body {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 8px;
  padding: 12px 14px;
}
.evidence-facts {
  display: flex;
  justify-content: space-between;
  gap: 8px;
  font-size: 11.5px;
  color: var(--text-secondary);
}
.hash-pill {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 6px;
  width: 100%;
  padding: 6px 8px;
  border: 1px dashed var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: transparent;
  color: var(--text-secondary);
  font-size: 11px;
  cursor: pointer;
}
.hash-pill:hover {
  color: var(--text-primary);
  border-style: solid;
}
.evidence-actions {
  display: flex;
  gap: 6px;
  margin-top: auto;
}
.evidence-actions > * {
  flex: 1;
  justify-content: center;
}
.evidence-modal-preview {
  position: relative;
  height: 340px;
  margin-bottom: 14px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-md);
  overflow: hidden;
  background: #090d16;
}
.evidence-modal-preview img {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: contain;
}
.hash-full {
  word-break: break-all;
  font-size: 11.5px;
}
.evidence-geotag {
  display: inline-block;
  margin-top: 3px;
  padding: 2px 6px;
  border-radius: 4px;
  background: rgba(9, 13, 22, 0.55);
  color: #e2e8f0;
  font-size: 10px;
}
.evidence-geotag.modal-chip {
  position: absolute;
  left: 10px;
  bottom: 10px;
  margin-top: 0;
}
@media (max-width: 640px) {
  .evidence-facts {
    flex-direction: column;
  }
}

.detail-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 340px;
  gap: 12px;
  align-items: start;
}
.head-actions {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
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
.guard-head {
  display: flex;
  align-items: center;
  gap: 12px;
  min-width: 0;
}
.guard-avatar {
  flex: 0 0 auto;
  width: 44px;
  height: 44px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 16px;
  font-weight: 700;
  color: var(--text-primary);
}
.progress-row {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-top: 14px;
}
.progress-track {
  flex: 1;
  height: 8px;
  border-radius: 999px;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  overflow: hidden;
}
.progress-fill {
  height: 100%;
  border-radius: 999px;
  background: var(--sem-green);
  transition: width var(--dur-med) ease;
}
.aside-facts {
  grid-template-columns: 1fr;
}
.checkpoint-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  gap: 8px;
}
.checkpoint-item {
  display: flex;
  align-items: flex-start;
  gap: 12px;
  padding: 10px 12px;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
}
.checkpoint-order {
  flex: 0 0 auto;
  width: 28px;
  height: 28px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 12px;
  font-weight: 700;
  color: var(--text-primary);
}
.checkpoint-main {
  flex: 1;
  min-width: 0;
  display: grid;
  gap: 4px;
}
.checkpoint-title {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  flex-wrap: wrap;
}
.checkpoint-item .detail-btn {
  flex-shrink: 0;
}
.checklist-mini {
  margin-top: 2px;
}
.findings-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  gap: 8px;
}
.finding-item {
  display: grid;
  gap: 6px;
  padding: 10px 12px;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
}
.finding-head {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px;
}
.finding-item .detail-btn {
  justify-self: start;
}
.field-error {
  color: var(--sem-red);
  font-size: 13px;
  margin: 0 0 8px;
}
.timeline-facts {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 10px;
  margin-top: 4px;
}
.timeline-thumb {
  display: block;
  width: 96px;
  height: 72px;
  object-fit: cover;
}
.evidence-open-btn {
  padding: 0;
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
  overflow: hidden;
  background: var(--glass-input);
  cursor: zoom-in;
  display: block;
}
.face-item {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 10px;
  padding: 10px 12px;
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  border-radius: 10px;
}
.face-note {
  width: 100%;
  margin: 0;
}
.modal-sub {
  margin: 14px 0 8px;
  font-size: 13px;
}
.evidence-counter {
  align-self: center;
  margin-left: auto;
}
.evidence-card.needs-review {
  border-color: var(--sem-amber);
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
