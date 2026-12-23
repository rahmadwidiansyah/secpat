<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RouterLink, useRoute } from 'vue-router';
import { ArrowLeft, ChevronLeft, ChevronRight, Copy, Download, Maximize2 } from '@lucide/vue';
import { api, apiPathFromDownloadPath } from '../../api/client';
import {
  getPatrolSession,
  forceCompletePatrolSession,
  promotePatrolFinding,
  type PatrolCheckpointDetail,
  type PatrolEventDetail,
  type PatrolFinding,
  type PatrolMedia,
  type PatrolSessionDetail,
} from '../../api/patrol';
import { formatDateTime } from '../../lib/datetime';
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

const pageSubtitle = computed(() => {
  if (!session.value) return 'Checkpoint, temuan, bukti, dan timeline';
  const parts = [session.value.route?.code, session.value.route?.name].filter(Boolean);
  return parts.length ? parts.join(' · ') : 'Detail sesi patroli';
});

// Supervisor safety valve: the guard's device may be stuck (system error), so
// the round can be closed from here with a mandatory reason.
const canForceComplete = computed(() => session.value?.status === 'in_progress');
const forceCompleted = computed(() => {
  const raw = session.value?.completion_summary?.force_completed;
  return raw && typeof raw === 'object'
    ? raw as { reason?: string; by_user_id?: string; at?: string }
    : null;
});

function durationFromSeconds(totalSeconds: number) {
  const minutes = Math.max(0, Math.round(totalSeconds / 60));
  const hours = Math.floor(minutes / 60);
  const rest = minutes % 60;
  return hours > 0 ? `${hours} jam ${rest} menit` : `${rest} menit`;
}

const durationLabel = computed(() => {
  const start = session.value?.started_at_server;
  const end = session.value?.completed_at_server;
  if (!start) return '-';
  if (!end) return session.value?.status === 'in_progress' ? 'Sedang berjalan' : '-';
  const ms = new Date(end).getTime() - new Date(start).getTime();
  if (Number.isNaN(ms) || ms < 0) return '-';
  return durationFromSeconds(ms / 1000);
});

const SUMMARY_LABELS: Record<string, string> = {
  total_checkpoints: 'Total checkpoint',
  visited: 'Dikunjungi',
  skipped: 'Dilewati',
  exception: 'Eksepsi',
  pending: 'Menunggu',
  photo_exceptions: 'Foto tidak tersedia',
  selfie_exceptions: 'Selfie tidak tersedia',
  sequence_mode: 'Mode urutan',
  duration_seconds: 'Durasi',
};
const SUMMARY_HIDDEN = new Set([
  'force_completed',
  'forced_by_supervisor',
  'sequence_mode',
  'duration_seconds',
]);

function formatSummaryValue(key: string, value: unknown): string {
  if (typeof value === 'boolean') return value ? 'Ya' : 'Tidak';
  if (key === 'sequence_mode') return formatStatusLabel(String(value));
  if (key === 'duration_seconds' && typeof value === 'number') return durationFromSeconds(value);
  return String(value ?? '-');
}

const summaryEntries = computed(() =>
  Object.entries(session.value?.completion_summary ?? {})
    .filter(([key, value]) => !SUMMARY_HIDDEN.has(key) && value !== null && typeof value !== 'object')
    .map(([key, value]) => ({
      key,
      label: SUMMARY_LABELS[key] ?? formatStatusLabel(key),
      value: formatSummaryValue(key, value),
    })),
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
const openFindings = computed(() =>
  findings.value.filter((finding) => finding.handling_status !== 'resolved'),
);
const URGENCY_LABELS: Record<string, string> = {
  low: 'Rendah',
  medium: 'Sedang',
  high: 'Tinggi',
  urgent: 'Darurat',
};
const URGENCY_RANK: Record<string, number> = {
  urgent: 4,
  high: 3,
  medium: 2,
  low: 1,
};
function urgencyLabel(urgency: string) {
  return URGENCY_LABELS[urgency] ?? formatStatusLabel(urgency);
}
function urgencyBadgeClass(urgency: string) {
  if (urgency === 'urgent' || urgency === 'high') return 'badge-red';
  if (urgency === 'medium') return 'badge-amber';
  return 'badge-neutral';
}
function handlingLabel(status: string) {
  if (status === 'resolved') return 'Sudah ditangani';
  if (status === 'open') return 'Belum ditangani';
  return formatStatusLabel(status);
}
function sourceLabel(source: string) {
  return source === 'checklist' ? 'Checklist' : 'Manual';
}
const sortedFindings = computed(() =>
  [...findings.value].sort((a, b) => {
    const aOpen = a.handling_status === 'resolved' ? 1 : 0;
    const bOpen = b.handling_status === 'resolved' ? 1 : 0;
    if (aOpen !== bOpen) return aOpen - bOpen;
    const rank = (URGENCY_RANK[b.urgency] ?? 0) - (URGENCY_RANK[a.urgency] ?? 0);
    if (rank !== 0) return rank;
    return new Date(b.occurred_at_device ?? 0).getTime()
      - new Date(a.occurred_at_device ?? 0).getTime();
  }),
);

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

function faceNeedsReview(face: { result?: string | null; review_status?: string | null }) {
  if (face.review_status === 'pending') return true;
  if (face.review_status === 'reviewed') return false;
  return face.result === 'failed' || face.result === 'manual_review';
}

function needsReview(item: Evidence) {
  return faceNeedsReview({ result: item.faceResult, review_status: item.faceReviewStatus });
}

function eventNeedsReview(event: PatrolEventDetail) {
  return event.face_verification ? faceNeedsReview(event.face_verification) : false;
}

const pendingFaceReviews = computed(() =>
  (session.value?.face_verifications ?? []).filter((face) => faceNeedsReview(face)),
);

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

function roleLabel(role?: string | null) {
  if (role === 'checkpoint_photo') return 'Foto checkpoint';
  if (role === 'random_selfie') return 'Selfie acak';
  if (role === 'finding_photo') return 'Foto temuan';
  if (role === 'finding_resolution_photo') return 'Foto penyelesaian';
  return role ? role.replace(/_/g, ' ') : 'Bukti belum tertaut';
}

function shortHash(hash: string) {
  return `${hash.slice(0, 10)}…${hash.slice(-6)}`;
}

function gpsLabel(item: { latitude?: number | null; longitude?: number | null; gps_accuracy_m?: number | null }) {
  if (item.latitude == null || item.longitude == null) return 'Tidak tersedia';
  const accuracy = item.gps_accuracy_m != null ? ` ±${item.gps_accuracy_m} m` : '';
  return `${item.latitude}, ${item.longitude}${accuracy}`;
}

function eventGpsLabel(event: PatrolEventDetail) {
  if (event.latitude == null || event.longitude == null) return 'tidak tersedia';
  const accuracy = event.gps_accuracy_m != null ? ` ±${event.gps_accuracy_m} m` : '';
  return `${event.latitude}, ${event.longitude}${accuracy}`;
}

const selectedEvidence = ref<Evidence | null>(null);
const copiedHash = ref<string | null>(null);

function openEventMedia(event: PatrolEventDetail, media: PatrolMedia) {
  selectedEvidence.value = {
    ...media,
    faceResult: event.face_verification?.result ?? null,
    faceReviewStatus: event.face_verification?.review_status ?? null,
  };
}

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
    anchor.download = `${item.media_role ?? 'bukti'}-${item.media_id ?? item.id}.${item.mime_type?.split('/')[1] ?? 'bin'}`;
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

const checkpointStatusSummary = computed(() => {
  const list = session.value?.checkpoints ?? [];
  const skipped = list.filter((checkpoint) => checkpoint.status === 'skipped').length;
  const exception = list.filter((checkpoint) => checkpoint.status === 'exception').length;
  const pending = list.filter((checkpoint) => checkpoint.status === 'pending').length;
  const parts: string[] = [];
  if (skipped) parts.push(`${skipped} dilewati`);
  if (exception) parts.push(`${exception} eksepsi`);
  if (pending) parts.push(`${pending} menunggu`);
  if (!parts.length && list.length && visitedCount.value >= list.length) {
    return 'Semua checkpoint selesai';
  }
  return parts.join(' · ');
});

const attentionItems = computed(() => {
  const items: Array<{ target: string; label: string; count: number }> = [];
  if (openFindings.value.length) {
    items.push({
      target: 'findings-section',
      label: 'Temuan terbuka',
      count: openFindings.value.length,
    });
  }
  if (pendingFaceReviews.value.length) {
    items.push({
      target: 'face-section',
      label: 'Verifikasi wajah perlu review',
      count: pendingFaceReviews.value.length,
    });
  }
  const flaggedEvents = (session.value?.events ?? []).filter((event) =>
    ['warning', 'rejected', 'invalid'].includes(event.validation_status),
  );
  if (flaggedEvents.length) {
    items.push({
      target: 'timeline-section',
      label: 'Event perlu dicek',
      count: flaggedEvents.length,
    });
  }
  const unlinkedCount = session.value?.unlinked_media?.length ?? 0;
  if (unlinkedCount) {
    items.push({
      target: 'unlinked-section',
      label: 'Bukti belum tertaut',
      count: unlinkedCount,
    });
  }
  return items;
});

function jumpToSection(id: string) {
  const target = document.getElementById(id);
  if (!target) return;
  const reduceMotion = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
  target.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
}

const EVENT_TYPE_LABELS: Record<string, string> = {
  session_started: 'Sesi dimulai',
  session_completed: 'Sesi selesai',
  session_cancelled: 'Sesi dibatalkan',
  checkpoint_visited: 'Checkpoint dikunjungi',
  checkpoint_completed: 'Checkpoint selesai',
  photo_captured: 'Foto diambil',
  selfie_challenge: 'Tantangan selfie',
  incident_reported: 'Insiden dilaporkan',
  'patrol.started': 'Patroli dimulai',
  'patrol.completed': 'Patroli selesai',
  'patrol.force_completed': 'Dihentikan supervisor',
  'patrol.checkpoint_scanned': 'Checkpoint dipindai',
  'patrol.checkpoint_skipped': 'Checkpoint dilewati',
  'checklist.submitted': 'Checklist dikirim',
  'patrol.checklist': 'Checklist dikirim',
  'face.verification_completed': 'Verifikasi wajah lulus',
  'face.verification_failed': 'Verifikasi wajah gagal',
  'face.verification_recorded': 'Verifikasi wajah dicatat',
  'patrol.finding_created': 'Temuan dicatat',
  'patrol.finding_recorded': 'Temuan dicatat',
  'patrol.finding_promoted': 'Temuan dipromosikan',
};

const FACE_RESULT_EVENT_LABELS: Record<string, string> = {
  passed: 'Verifikasi wajah lulus',
  failed: 'Verifikasi wajah gagal',
  manual_review: 'Verifikasi wajah tinjau manual',
  unavailable: 'Verifikasi wajah tidak tersedia',
};

function eventTypeLabel(type: string, faceResult?: string | null): string {
  if (type.startsWith('face.verification') && faceResult && FACE_RESULT_EVENT_LABELS[faceResult]) {
    return FACE_RESULT_EVENT_LABELS[faceResult];
  }
  if (EVENT_TYPE_LABELS[type]) return EVENT_TYPE_LABELS[type];
  const fallback = type.replace(/[._]+/g, ' ').trim();
  return fallback ? fallback.charAt(0).toUpperCase() + fallback.slice(1) : '-';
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

function checklistResultClass(result: string) {
  if (['fail', 'failed', 'no'].includes(result)) return 'result-fail';
  if (['pass', 'passed', 'ok', 'yes'].includes(result)) return 'result-pass';
  return '';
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
    <PageTopbar title="Detail patroli" :subtitle="pageSubtitle">
      <template #actions>
        <RouterLink to="/admin/patrol" class="secondary">
          <ArrowLeft class="icon-xs" aria-hidden="true" /> Kembali ke monitor
        </RouterLink>
      </template>
    </PageTopbar>

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!session" title="Tidak ditemukan" message="Sesi patroli tidak ditemukan" />
    <template v-else>
      <section class="card session-head">
        <div class="session-top">
          <div class="guard-head">
            <span class="guard-avatar" aria-hidden="true">{{ (session.guard?.name ?? '?').slice(0, 1) }}</span>
            <div class="guard-info">
              <h2>{{ session.guard?.name ?? session.guard_user_id }}</h2>
              <p class="meta guard-meta">
                <span class="mono">{{ session.route?.code ?? '-' }}</span>
                {{ session.route?.name ?? '-' }}
                <template v-if="session.run_number != null"> · Putaran {{ session.run_number }}</template>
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
          <div class="progress-copy">
            <strong class="progress-title">{{ visitedCount }} dari {{ totalCheckpoints }} checkpoint dikunjungi</strong>
            <span v-if="checkpointStatusSummary" class="meta">{{ checkpointStatusSummary }}</span>
          </div>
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
          <span class="progress-percent mono">{{ progressPercent }}%</span>
        </div>
      </section>

      <section v-if="attentionItems.length" class="card attention-strip" aria-label="Perlu perhatian">
        <span class="attention-label">Perlu perhatian</span>
        <div class="attention-links">
          <button
            v-for="item in attentionItems"
            :key="item.target"
            type="button"
            class="attention-link"
            @click="jumpToSection(item.target)"
          >
            <span class="attention-dot" aria-hidden="true" />
            {{ item.label }}
            <strong>{{ item.count }}</strong>
          </button>
        </div>
      </section>

      <div class="detail-layout">
        <div class="detail-main">
          <section id="checkpoints-section" class="card" aria-labelledby="checkpoints-title">
            <div class="section-head">
              <div>
                <h2 id="checkpoints-title">Checkpoint</h2>
                <p class="meta">Urutan kunjungan dan hasil checklist lapangan</p>
              </div>
            </div>
            <EmptyState v-if="!session.checkpoints.length" title="Belum ada checkpoint" message="Sesi ini tidak memiliki checkpoint" />
            <ol v-else class="checkpoint-list">
              <li v-for="c in session.checkpoints" :key="c.id" class="checkpoint-item">
                <span class="checkpoint-order mono">{{ c.planned_order ?? '-' }}</span>
                <div class="checkpoint-main">
                  <div class="checkpoint-title">
                    <div class="checkpoint-name">
                      <span class="mono checkpoint-code">{{ c.code }}</span>
                      <strong>{{ c.name }}</strong>
                    </div>
                    <span class="badge" :class="statusBadgeClass(c.status)">{{ formatStatusLabel(c.status) }}</span>
                  </div>
                  <div class="checkpoint-meta">
                    <span>{{ c.zone_name ?? '-' }} / {{ c.building_name ?? '-' }}</span>
                    <span v-if="c.visited_at_device" class="mono">{{ formatDateTime(c.visited_at_device) }}</span>
                  </div>
                  <div v-if="checkpointRequirements(c).length" class="chip-row">
                    <span
                      v-for="requirement in checkpointRequirements(c)"
                      :key="requirement"
                      class="status-chip"
                    >{{ requirement }}</span>
                  </div>
                  <ul v-if="c.checklist_results.length" class="checklist-mini">
                    <li v-for="r in c.checklist_results" :key="r.item_key">
                      <span class="checklist-label">{{ r.label }}</span>
                      <span class="checklist-result" :class="checklistResultClass(r.result)">{{ checklistResultLabel(r.result) }}</span>
                      <span v-if="r.note" class="checklist-note">Catatan: {{ r.note }}</span>
                    </li>
                  </ul>
                </div>
                <button
                  type="button"
                  class="secondary compact-btn checkpoint-btn"
                  @click="selectedCheckpoint = c"
                >
                  Detail
                </button>
              </li>
            </ol>
          </section>

          <section id="findings-section" class="card" aria-labelledby="findings-title">
            <div class="section-head">
              <div>
                <h2 id="findings-title">Temuan</h2>
                <p class="meta">{{ findings.length }} temuan · {{ openFindings.length }} belum ditangani</p>
              </div>
            </div>
            <p v-if="promoteError" class="field-error" role="alert">{{ promoteError }}</p>
            <EmptyState v-if="!findings.length" title="Tidak ada temuan" message="Tidak ada temuan patroli pada sesi ini" />
            <ul v-else class="findings-list">
              <li
                v-for="f in sortedFindings"
                :key="f.id"
                class="finding-item"
                :class="{ 'is-open': f.handling_status !== 'resolved' }"
                :data-testid="`finding-${f.id}`"
              >
                <div class="finding-top">
                  <strong class="finding-note">{{ f.note }}</strong>
                  <div class="finding-badges">
                    <span class="badge" :class="urgencyBadgeClass(f.urgency)">
                      Urgensi: {{ urgencyLabel(f.urgency) }}
                    </span>
                    <span class="badge" :class="f.handling_status === 'resolved' ? 'badge-green' : 'badge-amber'">
                      {{ handlingLabel(f.handling_status) }}
                    </span>
                  </div>
                </div>
                <div class="finding-meta">
                  <span v-if="f.checkpoint_name">{{ f.checkpoint_name }}<template v-if="f.zone_name"> · {{ f.zone_name }}</template></span>
                  <span>{{ sourceLabel(f.source) }}</span>
                  <span>{{ f.photo_count }} foto</span>
                  <span v-if="f.occurred_at_device" class="mono">{{ formatDateTime(f.occurred_at_device) }}</span>
                  <span class="mono finding-id" :title="f.id">{{ f.id.slice(0, 8) }}</span>
                </div>
                <p v-if="f.resolution_note" class="finding-line">
                  <span class="meta">Penyelesaian</span>
                  {{ f.resolution_note }}
                </p>
                <p v-if="f.incident" class="finding-line">
                  <span class="meta">Insiden tertaut</span>
                  <RouterLink :to="`/admin/incidents/${f.incident.id}`">
                    {{ f.incident.report_number ?? f.incident.title }}
                  </RouterLink>
                  <span class="meta">· {{ formatStatusLabel(f.incident.status) }}</span>
                </p>
                <div v-if="f.can_promote" class="finding-actions">
                  <button
                    type="button"
                    class="secondary compact-btn"
                    :disabled="promotingId === f.id"
                    @click="promoteFinding(f)"
                  >
                    {{ promotingId === f.id ? 'Mempromosikan…' : 'Promosikan ke insiden' }}
                  </button>
                </div>
              </li>
            </ul>
          </section>

          <section id="gallery-section" class="card" aria-labelledby="gallery-title">
            <div class="section-head">
              <div>
                <h2 id="gallery-title">Galeri bukti</h2>
                <p class="meta">{{ evidence.length }} bukti · klik untuk memperbesar, salin hash, atau unduh</p>
              </div>
              <div class="filter-tabs" role="group" aria-label="Filter bukti">
                <button
                  v-for="role in evidenceRoles"
                  :key="role.value"
                  type="button"
                  class="filter-tab"
                  :class="{ active: evidenceFilter === role.value }"
                  :aria-pressed="evidenceFilter === role.value"
                  @click="evidenceFilter = role.value"
                >
                  {{ role.label }}
                  <span class="filter-count">{{ evidenceCount(role.value) }}</span>
                </button>
              </div>
            </div>
            <EmptyState v-if="!filteredEvidence.length" title="Belum ada bukti" message="Belum ada bukti foto pada filter ini" />
            <div v-else class="evidence-grid">
              <article
                v-for="(item, index) in filteredEvidence"
                :key="item.id"
                class="card evidence-card"
                :class="{ 'needs-review': needsReview(item) }"
                :data-testid="needsReview(item) ? 'evidence-needs-review' : 'evidence-item'"
              >
                <button
                  type="button"
                  class="evidence-cover"
                  :aria-label="`Lihat bukti ${roleLabel(item.media_role)}`"
                  @click="selectedEvidence = item"
                >
                  <AuthorizedImage
                    v-if="item.mime_type?.startsWith('image/') && item.download_path"
                    :path="item.download_path"
                    :alt="`Bukti ${roleLabel(item.media_role)}`"
                  />
                  <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
                </button>
                <div class="evidence-body">
                  <div class="evidence-top">
                    <span class="meta evidence-role">{{ roleLabel(item.media_role) }} · #{{ index + 1 }}</span>
                    <span v-if="needsReview(item)" class="status-chip warn">Perlu review</span>
                  </div>
                  <strong class="evidence-caption">{{ item.caption || roleLabel(item.media_role) }}</strong>
                  <div class="evidence-meta">
                    <span class="mono">{{ formatDateTime(item.captured_at_device) }}</span>
                    <span class="mono">GPS {{ gpsLabel(item) }}</span>
                  </div>
                  <button
                    v-if="item.sha256"
                    type="button"
                    class="hash-row"
                    title="Klik untuk menyalin SHA-256 lengkap"
                    @click="copyHash(item.sha256)"
                  >
                    <span class="meta">SHA-256</span>
                    <span class="mono">{{ copiedHash === item.sha256 ? 'Tersalin' : shortHash(item.sha256) }}</span>
                    <Copy class="icon-xs" aria-hidden="true" />
                  </button>
                  <div class="evidence-actions">
                    <button type="button" class="secondary compact-btn" @click="selectedEvidence = item">
                      <Maximize2 class="icon-xs" aria-hidden="true" /> Detail
                    </button>
                    <button
                      v-if="item.download_path"
                      type="button"
                      class="secondary compact-btn"
                      @click="downloadEvidence(item)"
                    >
                      <Download class="icon-xs" aria-hidden="true" /> Unduh
                    </button>
                  </div>
                </div>
              </article>
            </div>
          </section>

          <section
            v-if="session.unlinked_media?.length"
            id="unlinked-section"
            class="card"
            aria-labelledby="unlinked-title"
          >
            <div class="section-head">
              <div>
                <h2 id="unlinked-title">Bukti belum tertaut</h2>
                <p class="meta">{{ session.unlinked_media.length }} media belum terhubung ke checkpoint</p>
              </div>
            </div>
            <div class="evidence-grid">
              <article
                v-for="item in session.unlinked_media"
                :key="item.media_id ?? item.id"
                class="card evidence-card"
                data-testid="unlinked-evidence"
              >
                <button
                  type="button"
                  class="evidence-cover"
                  aria-label="Lihat bukti belum tertaut"
                  @click="selectedEvidence = { ...item, faceResult: null, faceReviewStatus: null }"
                >
                  <AuthorizedImage
                    v-if="item.mime_type?.startsWith('image/') && item.download_path"
                    :path="item.download_path"
                    alt="Bukti belum tertaut"
                  />
                  <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
                </button>
                <div class="evidence-body">
                  <div class="evidence-top">
                    <span class="meta evidence-role">Belum tertaut</span>
                  </div>
                  <strong class="evidence-caption">{{ item.caption || 'Bukti belum tertaut' }}</strong>
                  <div class="evidence-meta">
                    <span class="mono">{{ formatDateTime(item.captured_at_device) }}</span>
                    <span class="mono">GPS {{ gpsLabel(item) }}</span>
                  </div>
                  <button
                    v-if="item.sha256"
                    type="button"
                    class="hash-row"
                    title="Klik untuk menyalin SHA-256 lengkap"
                    @click="copyHash(item.sha256)"
                  >
                    <span class="meta">SHA-256</span>
                    <span class="mono">{{ copiedHash === item.sha256 ? 'Tersalin' : shortHash(item.sha256) }}</span>
                    <Copy class="icon-xs" aria-hidden="true" />
                  </button>
                  <div class="evidence-actions">
                    <button
                      type="button"
                      class="secondary compact-btn"
                      @click="selectedEvidence = { ...item, faceResult: null, faceReviewStatus: null }"
                    >
                      <Maximize2 class="icon-xs" aria-hidden="true" /> Detail
                    </button>
                    <button
                      v-if="item.download_path"
                      type="button"
                      class="secondary compact-btn"
                      @click="downloadEvidence(item)"
                    >
                      <Download class="icon-xs" aria-hidden="true" /> Unduh
                    </button>
                  </div>
                </div>
              </article>
            </div>
          </section>

          <section id="timeline-section" class="card" aria-labelledby="timeline-title">
            <div class="section-head">
              <div>
                <h2 id="timeline-title">Timeline event</h2>
                <p class="meta">{{ session.events.length }} event tercatat · waktu perangkat dan server</p>
              </div>
            </div>
            <EmptyState v-if="!session.events.length" title="Belum ada event" message="Belum ada event tercatat pada sesi ini" />
            <ol v-else class="event-timeline">
              <li
                v-for="e in session.events"
                :key="e.id"
                class="event-item"
                :class="`validation-${e.validation_status}`"
              >
                <span class="event-dot" aria-hidden="true" />
                <div class="event-body">
                  <div class="event-head">
                    <strong class="event-title">{{ eventTypeLabel(e.event_type, e.face_verification?.result) }}</strong>
                    <span class="badge" :class="statusBadgeClass(e.validation_status)">
                      {{ formatStatusLabel(e.validation_status) }}
                    </span>
                    <span class="event-time">
                      <span class="meta-label">Perangkat</span>
                      <span class="mono">{{ formatDateTime(e.occurred_at_device) }}</span>
                    </span>
                  </div>
                  <p v-if="e.validation_reason" class="event-reason">{{ e.validation_reason }}</p>
                  <div class="event-meta">
                    <span><span class="meta-label">Server</span> <span class="mono">{{ formatDateTime(e.received_at_server) }}</span></span>
                    <span class="mono">GPS {{ eventGpsLabel(e) }}</span>
                  </div>
                  <div v-if="e.face_verification" class="event-face">
                    <span class="meta-label">Wajah</span>
                    <span class="badge" :class="statusBadgeClass(e.face_verification.result)">
                      {{ formatStatusLabel(e.face_verification.result) }}
                    </span>
                    <span v-if="eventNeedsReview(e)" class="status-chip warn">Perlu review</span>
                    <span v-else class="meta">Review: {{ formatStatusLabel(e.face_verification.review_status) }}</span>
                  </div>
                  <div v-if="e.media.length" class="event-media">
                    <template v-for="m in e.media" :key="m.id">
                      <button
                        v-if="m.mime_type?.startsWith('image/') && m.download_path"
                        type="button"
                        class="media-action"
                        @click="openEventMedia(e, m)"
                      >
                        <Maximize2 class="icon-xs" aria-hidden="true" />
                        Lihat {{ roleLabel(m.media_role).toLowerCase() }}
                      </button>
                      <button
                        v-if="m.download_path"
                        type="button"
                        class="media-action"
                        @click="downloadEvidence(m)"
                      >
                        <Download class="icon-xs" aria-hidden="true" />
                        Unduh {{ roleLabel(m.media_role).toLowerCase() }}
                      </button>
                      <span v-else class="meta">{{ roleLabel(m.media_role) }} tidak tersedia</span>
                    </template>
                  </div>
                </div>
              </li>
            </ol>
          </section>
        </div>

        <div class="detail-aside">
          <section id="face-section" class="card" aria-labelledby="face-title">
            <div class="section-head">
              <div>
                <h2 id="face-title">Verifikasi wajah</h2>
                <p class="meta">{{ session.face_verifications.length }} pemeriksaan</p>
              </div>
              <span v-if="pendingFaceReviews.length" class="status-chip warn">Perlu review {{ pendingFaceReviews.length }}</span>
            </div>
            <EmptyState v-if="!session.face_verifications.length" title="Belum ada verifikasi" message="Tidak ada verifikasi wajah pada sesi ini" />
            <ul v-else class="face-list">
              <li
                v-for="f in session.face_verifications"
                :key="f.id"
                class="face-item"
                :class="{ 'needs-review': faceNeedsReview(f) }"
              >
                <div class="face-top">
                  <span class="badge" :class="statusBadgeClass(f.result)">{{ formatStatusLabel(f.result) }}</span>
                  <span v-if="faceNeedsReview(f)" class="status-chip warn">Perlu review</span>
                  <span v-else class="meta">Review: {{ formatStatusLabel(f.review_status) }}</span>
                </div>
                <div class="face-meta">
                  <span>Liveness: {{ formatStatusLabel(f.liveness_result ?? '-') }}</span>
                  <span class="mono">{{ f.model_version ?? '-' }}</span>
                  <span class="mono">{{ formatDateTime(f.performed_at_device) }}</span>
                </div>
                <p v-if="f.review_note" class="face-note">{{ f.review_note }}</p>
              </li>
            </ul>
          </section>

          <section id="summary-section" class="card" aria-labelledby="summary-title">
            <div class="section-head">
              <div>
                <h2 id="summary-title">Ringkasan sesi</h2>
                <p class="meta">Waktu perangkat dan server</p>
              </div>
            </div>
            <div v-if="forceCompleted" class="force-note">
              <strong>Dihentikan supervisor</strong>
              <p>{{ forceCompleted.reason }}</p>
              <span class="meta mono">{{ formatDateTime(forceCompleted.at) }}</span>
            </div>
            <dl class="summary-list">
              <div class="summary-row">
                <dt>Mulai</dt>
                <dd>
                  <span class="summary-line">
                    <span class="summary-tag">Perangkat</span>
                    <span class="mono">{{ formatDateTime(session.started_at_device) }}</span>
                  </span>
                  <span class="summary-line">
                    <span class="summary-tag">Server</span>
                    <span class="mono">{{ formatDateTime(session.started_at_server) }}</span>
                  </span>
                </dd>
              </div>
              <div class="summary-row">
                <dt>Selesai</dt>
                <dd>
                  <span class="summary-line">
                    <span class="summary-tag">Perangkat</span>
                    <span class="mono">{{ formatDateTime(session.completed_at_device) }}</span>
                  </span>
                  <span class="summary-line">
                    <span class="summary-tag">Server</span>
                    <span class="mono">{{ formatDateTime(session.completed_at_server) }}</span>
                  </span>
                </dd>
              </div>
              <div class="summary-row">
                <dt>Durasi</dt>
                <dd>{{ durationLabel }}</dd>
              </div>
              <div class="summary-row">
                <dt>Mode urutan</dt>
                <dd>{{ formatStatusLabel(session.sequence_mode_snapshot) }}</dd>
              </div>
            </dl>
            <div v-if="summaryEntries.length" class="summary-extra">
              <h3 class="summary-subtitle">Ringkasan penyelesaian</h3>
              <dl class="summary-grid">
                <div v-for="entry in summaryEntries" :key="entry.key">
                  <dt>{{ entry.label }}</dt>
                  <dd>{{ entry.value }}</dd>
                </div>
              </dl>
            </div>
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
                  class="status-chip"
                >{{ requirement }}</span>
              </span>
              <span v-else class="meta">-</span>
            </dd>
          </div>
        </dl>
        <h3 class="modal-sub">Hasil checklist</h3>
        <p v-if="!selectedCheckpoint.checklist_results.length" class="meta">Tidak ada hasil checklist</p>
        <ul v-else class="modal-checklist">
          <li v-for="r in selectedCheckpoint.checklist_results" :key="r.item_key">
            <div class="check-row">
              <span>{{ r.label }}</span>
              <span class="checklist-result" :class="checklistResultClass(r.result)">{{ checklistResultLabel(r.result) }}</span>
              <span v-if="r.note" class="checklist-note">{{ r.note }}</span>
            </div>
            <span class="meta mono">{{ formatDateTime(r.checked_at_device) }}</span>
          </li>
        </ul>
        <div class="modal-actions">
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
        <div class="modal-actions">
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
      subtitle="Gunakan hanya saat perangkat petugas bermasalah dan putaran tidak bisa diselesaikan sendiri"
      @update:open="(open: boolean) => { if (!open) forceOpen = false; }"
    >
      <label for="force-reason" class="force-label">Alasan (tercatat di audit log)</label>
      <textarea
        id="force-reason"
        v-model="forceReason"
        rows="3"
        maxlength="500"
        placeholder="Contoh: aplikasi petugas force close saat scan checkpoint terakhir"
      />
      <p v-if="forceError" class="field-error force-error" role="alert">{{ forceError }}</p>
      <div class="modal-actions">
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
/* Shared section rhythm */
.detail-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 340px;
  gap: 16px;
  align-items: start;
}
.detail-main {
  display: grid;
  gap: 16px;
  min-width: 0;
}
.detail-aside {
  position: sticky;
  top: 76px;
  display: grid;
  gap: 16px;
  min-width: 0;
}
section[id] {
  scroll-margin-top: 96px;
}
.section-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 8px 16px;
  margin-bottom: 12px;
}
.section-head h2 {
  margin: 0;
}
.section-head h2 + p {
  margin-top: 2px;
}
.compact-btn {
  min-height: 32px;
  padding: 4px 12px;
  font-size: 12px;
}
.field-error {
  margin: 0 0 12px;
  padding: 8px 12px;
  border: 1px solid var(--sem-red-border);
  border-radius: var(--radius-sm);
  background: var(--sem-red-bg);
  color: var(--sem-red);
  font-size: 12.5px;
}

/* Session header */
.session-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 12px 16px;
}
.guard-head {
  display: flex;
  align-items: center;
  gap: 12px;
  min-width: 0;
}
.guard-avatar {
  flex: 0 0 auto;
  width: 40px;
  height: 40px;
  border-radius: var(--radius-sm);
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 15px;
  font-weight: 500;
  color: var(--text-primary);
}
.guard-info {
  display: grid;
  gap: 2px;
  min-width: 0;
}
.guard-info h2 {
  margin: 0;
  font-size: 16px;
}
.guard-info h2 + p {
  margin-top: 0;
}
.guard-meta {
  overflow-wrap: anywhere;
}
.head-actions {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
}
.progress-row {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px 16px;
  margin-top: 16px;
  padding-top: 16px;
  border-top: 1px solid var(--divider-color);
}
.progress-copy {
  display: grid;
  gap: 2px;
  flex: 0 1 auto;
}
.progress-title {
  font-size: 12.5px;
  font-weight: 500;
  color: var(--text-primary);
}
.progress-track {
  flex: 1 1 160px;
  height: 6px;
  border-radius: var(--radius-xs);
  background: var(--glass-input);
  overflow: hidden;
}
.progress-fill {
  height: 100%;
  border-radius: var(--radius-xs);
  background: var(--sem-green);
}
.progress-percent {
  flex: 0 0 auto;
  min-width: 32px;
  text-align: right;
  color: var(--text-secondary);
  font-variant-numeric: tabular-nums;
}

/* Attention strip */
.attention-strip {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 16px;
  padding: 12px 16px;
}
.attention-label {
  font-size: 11.5px;
  font-weight: 500;
  color: var(--text-muted);
}
.attention-links {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px 8px;
}
.attention-link {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  min-height: 32px;
  padding: 4px 8px;
  border: 1px solid transparent;
  border-radius: var(--radius-sm);
  background: transparent;
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 500;
}
.attention-link:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
}
.attention-link strong {
  color: var(--text-primary);
  font-weight: 500;
  font-variant-numeric: tabular-nums;
}
.attention-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--sem-amber);
  flex-shrink: 0;
}

/* Checkpoints */
.checkpoint-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
}
.checkpoint-item {
  display: grid;
  grid-template-columns: 28px minmax(0, 1fr) auto;
  gap: 12px;
  align-items: start;
  padding: 12px 0;
  border-top: 1px solid var(--divider-color);
}
.checkpoint-item:first-child {
  border-top: 0;
  padding-top: 0;
}
.checkpoint-item:last-child {
  padding-bottom: 0;
}
.checkpoint-order {
  width: 28px;
  height: 28px;
  display: grid;
  place-items: center;
  border-radius: var(--radius-sm);
  background: var(--glass-input);
  border: 1px solid var(--glass-border-color);
  font-size: 11.5px;
  font-weight: 500;
  color: var(--text-secondary);
}
.checkpoint-main {
  display: grid;
  gap: 4px;
  min-width: 0;
}
.checkpoint-title {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 4px 8px;
}
.checkpoint-name {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 4px 8px;
  min-width: 0;
}
.checkpoint-name strong {
  font-weight: 500;
  overflow-wrap: anywhere;
}
.checkpoint-code {
  font-size: 11.5px;
  color: var(--text-muted);
}
.checkpoint-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 4px 12px;
  color: var(--text-secondary);
  font-size: 12px;
}
.checkpoint-btn {
  align-self: start;
}
.checklist-mini {
  list-style: none;
  margin: 4px 0 0;
  padding: 8px 0 0;
  border-top: 1px dashed var(--divider-color);
  display: grid;
  gap: 4px;
}
.checklist-mini li {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 4px 8px;
  font-size: 12px;
}
.checklist-label {
  color: var(--text-secondary);
}
.checklist-result {
  font-weight: 500;
  color: var(--text-secondary);
}
.checklist-result.result-pass {
  color: var(--sem-green);
}
.checklist-result.result-fail {
  color: var(--sem-red);
}
.checklist-note {
  color: var(--text-muted);
}

/* Findings */
.findings-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
}
.finding-item {
  display: grid;
  gap: 8px;
  padding: 12px 0 12px 12px;
  border-top: 1px solid var(--divider-color);
  border-left: 2px solid transparent;
}
.finding-item:first-child {
  border-top: 0;
  padding-top: 0;
}
.finding-item:last-child {
  padding-bottom: 0;
}
.finding-item.is-open {
  border-left-color: var(--sem-amber);
}
.finding-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 8px 12px;
}
.finding-note {
  font-size: 13.5px;
  font-weight: 500;
  line-height: 1.4;
  overflow-wrap: anywhere;
}
.finding-badges {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px 12px;
}
.finding-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px 12px;
  color: var(--text-secondary);
  font-size: 12px;
}
.finding-meta .mono {
  font-size: 11.5px;
}
.finding-id {
  color: var(--text-muted);
}
.finding-line {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 4px 8px;
  font-size: 12.5px;
  color: var(--text-primary);
  overflow-wrap: anywhere;
}
.finding-line .meta {
  color: var(--text-muted);
}
.finding-line a {
  text-decoration: underline;
  text-underline-offset: 2px;
}
.finding-actions {
  margin-top: 2px;
}

/* Evidence */
.filter-tabs {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}
.filter-tab {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  min-height: 32px;
  padding: 4px 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: transparent;
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 500;
  transition: background-color var(--dur-fast) ease, color var(--dur-fast) ease;
}
.filter-tab:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
}
.filter-tab.active {
  background: var(--primary-bg);
  color: var(--primary-fg);
  border-color: transparent;
}
.filter-count {
  font-family: "JetBrains Mono", ui-monospace, monospace;
  font-size: 11px;
  color: var(--text-muted);
}
.filter-tab.active .filter-count {
  color: inherit;
  opacity: 0.75;
}
.evidence-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 16px;
}
.evidence-card {
  display: flex;
  flex-direction: column;
  overflow: hidden;
  padding: 0;
}
.evidence-card.needs-review {
  border-color: var(--sem-amber-border);
}
.evidence-cover {
  position: relative;
  display: block;
  width: 100%;
  aspect-ratio: 16 / 10;
  min-height: 140px;
  padding: 0;
  border: 0;
  border-bottom: 1px solid var(--divider-color);
  background: var(--glass-input);
  overflow: hidden;
  cursor: zoom-in;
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
  min-height: 140px;
  color: var(--text-muted);
  font-size: 12px;
}
.evidence-body {
  display: grid;
  gap: 8px;
  padding: 12px;
}
.evidence-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 4px 8px;
}
.evidence-role {
  font-size: 11.5px;
  color: var(--text-muted);
}
.evidence-caption {
  font-size: 13px;
  font-weight: 500;
  color: var(--text-primary);
  overflow-wrap: anywhere;
}
.evidence-meta {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 4px 8px;
  color: var(--text-secondary);
  font-size: 11.5px;
}
.evidence-meta .mono {
  font-size: 11px;
  color: var(--text-secondary);
}
.hash-row {
  display: flex;
  align-items: center;
  gap: 8px;
  width: 100%;
  padding: 4px 8px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: transparent;
  color: var(--text-secondary);
  font-size: 11px;
  text-align: left;
  cursor: pointer;
  transition: background-color var(--dur-fast) ease, color var(--dur-fast) ease;
}
.hash-row:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
}
.hash-row .meta {
  color: var(--text-muted);
  font-size: 11px;
}
.hash-row .mono {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 11px;
  color: var(--text-secondary);
}
.evidence-actions {
  display: flex;
  gap: 8px;
  margin-top: 4px;
}
.evidence-actions > * {
  flex: 1;
}
.evidence-modal-preview {
  display: flex;
  align-items: center;
  justify-content: center;
  height: 340px;
  margin-bottom: 16px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  overflow: hidden;
  background: var(--glass-input);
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
  font-weight: 400;
}

/* Timeline event */
.event-timeline {
  list-style: none;
  margin: 0;
  padding: 0;
}
.event-item {
  position: relative;
  padding: 0 0 16px 24px;
}
.event-item:last-child {
  padding-bottom: 0;
}
.event-item:not(:last-child)::before {
  content: '';
  position: absolute;
  left: 3px;
  top: 9px;
  width: 1px;
  height: 100%;
  background: var(--divider-color);
}
.event-dot {
  position: absolute;
  left: 0;
  top: 6px;
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: var(--text-muted);
  box-shadow: 0 0 0 4px var(--glass-card);
  z-index: 1;
}
.event-item.validation-warning .event-dot {
  background: var(--sem-amber);
}
.event-item.validation-rejected .event-dot,
.event-item.validation-invalid .event-dot {
  background: var(--sem-red);
}
.event-body {
  display: grid;
  gap: 4px;
  min-width: 0;
}
.event-head {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 8px;
}
.event-title {
  font-size: 13.5px;
  font-weight: 500;
  color: var(--text-primary);
}
.event-time {
  margin-left: auto;
  display: inline-flex;
  align-items: baseline;
  flex-wrap: wrap;
  gap: 4px;
  color: var(--text-muted);
  font-size: 11.5px;
  font-variant-numeric: tabular-nums;
}
.event-time .mono {
  color: var(--text-secondary);
  font-size: 11.5px;
}
.event-reason {
  color: var(--sem-amber);
  font-size: 12.5px;
}
.event-item.validation-rejected .event-reason,
.event-item.validation-invalid .event-reason {
  color: var(--sem-red);
}
.event-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 4px 12px;
  margin-top: 2px;
  color: var(--text-secondary);
  font-size: 12px;
}
.event-meta .mono {
  font-size: 11.5px;
  color: var(--text-secondary);
}
.meta-label {
  color: var(--text-muted);
  font-size: 11.5px;
}
.event-face {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 8px;
  margin-top: 4px;
}
.event-media {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
  margin-top: 4px;
}
.media-action {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  min-height: 32px;
  padding: 4px 12px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: transparent;
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 500;
  transition: background-color var(--dur-fast) ease, color var(--dur-fast) ease;
}
.media-action:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
}

/* Aside: face verification and session summary */
.face-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
}
.face-item {
  display: grid;
  gap: 4px;
  padding: 12px 0 12px 12px;
  border-top: 1px solid var(--divider-color);
  border-left: 2px solid transparent;
}
.face-item:first-child {
  border-top: 0;
  padding-top: 0;
}
.face-item:last-child {
  padding-bottom: 0;
}
.face-item.needs-review {
  border-left-color: var(--sem-amber);
}
.face-top {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 12px;
}
.face-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 4px 12px;
  color: var(--text-secondary);
  font-size: 12px;
}
.face-meta .mono {
  font-size: 11.5px;
  color: var(--text-secondary);
}
.face-note {
  color: var(--text-primary);
  font-size: 12.5px;
  margin-top: 2px;
}
.force-note {
  display: grid;
  gap: 4px;
  margin-bottom: 12px;
  padding: 12px;
  border: 1px solid var(--sem-amber-border);
  border-radius: var(--radius-sm);
  background: var(--sem-amber-bg);
}
.force-note strong {
  font-size: 12.5px;
  font-weight: 500;
  color: var(--sem-amber);
}
.force-note p {
  font-size: 12.5px;
  color: var(--text-primary);
}
.force-note .meta {
  font-size: 11px;
  color: var(--text-secondary);
}
.summary-list {
  margin: 0;
  display: grid;
}
.summary-row {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
  padding: 8px 0;
  border-top: 1px solid var(--divider-color);
  font-size: 12.5px;
}
.summary-row:first-child {
  border-top: 0;
  padding-top: 0;
}
.summary-row:last-child {
  padding-bottom: 0;
}
.summary-row dt {
  flex: 0 0 auto;
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 500;
}
.summary-row dd {
  margin: 0;
  min-width: 0;
  display: grid;
  gap: 2px;
  text-align: right;
  color: var(--text-primary);
}
.summary-line {
  display: flex;
  align-items: baseline;
  justify-content: flex-end;
  flex-wrap: wrap;
  gap: 4px 8px;
}
.summary-tag {
  min-width: 56px;
  text-align: right;
  color: var(--text-muted);
  font-size: 11px;
}
.summary-line .mono {
  font-size: 11.5px;
  color: var(--text-primary);
}
.summary-extra {
  margin-top: 12px;
  padding-top: 12px;
  border-top: 1px solid var(--divider-color);
}
.summary-subtitle {
  margin: 0 0 8px;
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 500;
}
.summary-grid {
  margin: 0;
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 8px 12px;
}
.summary-grid div {
  display: grid;
  gap: 1px;
}
.summary-grid dt {
  color: var(--text-muted);
  font-size: 11px;
}
.summary-grid dd {
  margin: 0;
  font-size: 12.5px;
  font-weight: 500;
  color: var(--text-primary);
  font-variant-numeric: tabular-nums;
}

/* Modals */
.modal-sub {
  margin: 16px 0 8px;
  font-size: 13px;
}
.modal-checklist {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
}
.modal-checklist li {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
  padding: 8px 0;
  border-top: 1px solid var(--divider-color);
  font-size: 12.5px;
}
.modal-checklist li:first-child {
  border-top: 0;
}
.check-row {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 4px 8px;
}
.modal-checklist .meta {
  flex: 0 0 auto;
  font-size: 11px;
  color: var(--text-muted);
}
.modal-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
  margin-top: 16px;
}
.evidence-counter {
  align-self: center;
  margin-left: auto;
  color: var(--text-muted);
  font-variant-numeric: tabular-nums;
}
.force-label {
  display: block;
  margin-bottom: 8px;
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 500;
}
.force-error {
  margin: 8px 0 0;
}

@media (max-width: 1024px) {
  .detail-layout {
    grid-template-columns: 1fr;
  }
  .detail-aside {
    position: static;
  }
}
@media (max-width: 760px) {
  .evidence-grid {
    grid-template-columns: 1fr;
  }
}
@media (max-width: 640px) {
  .checkpoint-item {
    grid-template-columns: 28px minmax(0, 1fr);
  }
  .event-time {
    margin-left: 0;
  }
  .checkpoint-btn {
    grid-column: 2;
    justify-self: start;
  }
  .progress-copy {
    flex: 1 1 100%;
  }
  .evidence-meta {
    justify-content: flex-start;
  }
  .summary-row {
    flex-direction: column;
    gap: 4px;
  }
  .summary-row dd {
    width: 100%;
    text-align: left;
  }
  .summary-line {
    justify-content: flex-start;
  }
  .summary-tag {
    text-align: left;
  }
}
</style>
