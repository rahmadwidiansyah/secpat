<script setup lang="ts">
import { computed, nextTick, onMounted, ref, watch } from 'vue';
import { RouterLink, useRoute, useRouter } from 'vue-router';
import {
  ArrowLeft,
  ArrowRight,
  ChevronLeft,
  ChevronRight,
  Copy,
  Download,
  Maximize2,
  Printer,
  Search,
} from '@lucide/vue';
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
import {
  alertCountForTab,
  eventMediaLabel,
  evidenceSubtitle,
  evidenceTitle,
  formatEventCheckpointTitle,
  mediaRoleLabel,
  resolveEventCheckpoint,
  type PatrolMediaWithCheckpoint,
} from '../../lib/patrolDetail';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import AuthorizedImage from '../../components/media/AuthorizedImage.vue';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';

const route = useRoute();
const router = useRouter();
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
    revealTab(activeTab.value);
  }
}
onMounted(load);

type DetailTab = 'checkpoint' | 'evidence' | 'findings' | 'activity';
const DETAIL_TABS: ReadonlyArray<{ id: DetailTab; label: string }> = [
  { id: 'checkpoint', label: 'Checkpoint' },
  { id: 'evidence', label: 'Bukti patroli' },
  { id: 'findings', label: 'Temuan' },
  { id: 'activity', label: 'Aktivitas & audit' },
];
const SECTION_TABS: Record<string, DetailTab> = {
  'checkpoints-section': 'checkpoint',
  'gallery-section': 'evidence',
  'unlinked-section': 'evidence',
  'findings-section': 'findings',
  'timeline-section': 'activity',
};

function tabFromQuery(value: unknown): DetailTab {
  const raw = Array.isArray(value) ? value[0] : value;
  return DETAIL_TABS.find((tab) => tab.id === raw)?.id ?? 'checkpoint';
}

const activeTab = ref<DetailTab>(tabFromQuery(route.query.tab));
const detailMainRef = ref<HTMLElement | null>(null);

function syncTabQuery(tab: DetailTab) {
  if (tabFromQuery(route.query.tab) === tab && route.query.tab === tab) return;
  if (!route.query.tab && tab === 'checkpoint') return;
  void router.push({ query: { ...route.query, tab } });
}

watch(
  () => route.query.tab,
  (tab) => {
    activeTab.value = tabFromQuery(tab);
    revealTab(activeTab.value);
  },
);

function revealTab(tab: DetailTab) {
  const scrollTabIntoView = () => {
    const el = document.getElementById(`patrol-tab-${tab}`);
    const list = el?.closest<HTMLElement>('.detail-tabs');
    if (!el || !list) return;
    const elRect = el.getBoundingClientRect();
    const listRect = list.getBoundingClientRect();
    if (elRect.left < listRect.left) list.scrollLeft -= listRect.left - elRect.left + 4;
    else if (elRect.right > listRect.right) list.scrollLeft += elRect.right - listRect.right + 4;
  };
  void nextTick(() => {
    requestAnimationFrame(() => {
      scrollTabIntoView();
      // Webfont metrics can widen a tab after first paint; re-check once ready.
      void document.fonts?.ready.then(scrollTabIntoView);
    });
  });
}

function activateTab(tab: DetailTab) {
  activeTab.value = tab;
  syncTabQuery(tab);
  revealTab(tab);
}

async function selectTab(tab: DetailTab) {
  const changed = activeTab.value !== tab;
  activateTab(tab);
  if (!changed) return;
  await nextTick();
  const mainTop = detailMainRef.value?.getBoundingClientRect().top;
  if (mainTop == null || mainTop >= 84) return;
  const reduceMotion = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
  window.scrollTo({
    top: Math.max(0, window.scrollY + mainTop - 84),
    behavior: reduceMotion ? 'auto' : 'smooth',
  });
}

function onTabKeydown(event: KeyboardEvent, index: number) {
  if (!['ArrowLeft', 'ArrowRight', 'Home', 'End'].includes(event.key)) return;
  event.preventDefault();
  let next = index;
  if (event.key === 'ArrowRight') next = (index + 1) % DETAIL_TABS.length;
  if (event.key === 'ArrowLeft') next = (index - 1 + DETAIL_TABS.length) % DETAIL_TABS.length;
  if (event.key === 'Home') next = 0;
  if (event.key === 'End') next = DETAIL_TABS.length - 1;
  const tab = DETAIL_TABS[next].id;
  void selectTab(tab);
  void nextTick(() => document.getElementById(`patrol-tab-${tab}`)?.focus());
}

function printSummary() {
  window.print();
}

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

const findingQuery = ref('');
const findingStatusFilter = ref('all');
const filteredFindings = computed(() => {
  const q = findingQuery.value.trim().toLowerCase();
  return sortedFindings.value.filter((finding) => {
    const matchesStatus =
      findingStatusFilter.value === 'all' ||
      (findingStatusFilter.value === 'open' && finding.handling_status !== 'resolved') ||
      (findingStatusFilter.value === 'resolved' && finding.handling_status === 'resolved');
    if (!matchesStatus) return false;
    if (!q) return true;
    const haystack = [
      finding.note,
      finding.checkpoint_name,
      finding.zone_name,
      finding.resolution_note,
      finding.incident?.report_number,
    ]
      .filter(Boolean)
      .join(' ')
      .toLowerCase();
    return haystack.includes(q);
  });
});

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

type Evidence = PatrolMediaWithCheckpoint & {
  faceResult: string | null;
  faceReviewStatus: string | null;
  checkpoint: PatrolCheckpointDetail | null;
  gpsSource?: 'media' | 'event' | null;
};
function evidenceFromEvent(event: PatrolEventDetail, media: PatrolMedia): Evidence {
  const hasMediaGps = media.latitude != null && media.longitude != null;
  const hasEventGps = event.latitude != null && event.longitude != null;
  return {
    ...media,
    latitude: hasMediaGps ? media.latitude : event.latitude ?? null,
    longitude: hasMediaGps ? media.longitude : event.longitude ?? null,
    gps_accuracy_m: hasMediaGps ? media.gps_accuracy_m ?? null : event.gps_accuracy_m ?? null,
    gpsSource: hasMediaGps ? 'media' : hasEventGps ? 'event' : null,
    checkpoint: resolveEventCheckpoint(event, session.value?.checkpoints ?? []),
    faceResult: event.face_verification?.result ?? null,
    faceReviewStatus: event.face_verification?.review_status ?? null,
  };
}
const evidenceFilter = ref<'all' | 'checkpoint_photo' | 'random_selfie'>('all');
const evidenceQuery = ref('');
const evidence = computed<Evidence[]>(() =>
  (session.value?.events ?? []).flatMap(event =>
    (event.media ?? []).map(media => evidenceFromEvent(event, media)),
  ),
);
const searchedEvidence = computed(() => {
  const q = evidenceQuery.value.trim().toLowerCase();
  if (!q) return evidence.value;
  return evidence.value.filter((item) => {
    const haystack = [
      item.caption,
      item.checkpoint?.name,
      item.checkpoint?.code,
      roleLabel(item.media_role),
      item.media_id,
      item.id,
      item.mime_type,
    ]
      .filter(Boolean)
      .join(' ')
      .toLowerCase();
    return haystack.includes(q);
  });
});
const filteredEvidence = computed(() =>
  evidenceFilter.value === 'all'
    ? searchedEvidence.value
    : searchedEvidence.value.filter(item => item.media_role === evidenceFilter.value),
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
const unlinkedCount = computed(() => session.value?.unlinked_media?.length ?? 0);

const selfieEvidenceCount = computed(() =>
  evidence.value.filter((item) => item.media_role === 'random_selfie').length,
);

const faceVerificationMismatch = computed(() =>
  selfieEvidenceCount.value > 0 && (session.value?.face_verifications?.length ?? 0) === 0,
);

const suspiciouslyFastVisit = computed(() => {
  const visits = (session.value?.checkpoints ?? [])
    .map((c) => c.visited_at_device)
    .filter((v): v is string => typeof v === 'string' && !!v)
    .map((v) => new Date(v).getTime())
    .filter((v) => !Number.isNaN(v))
    .sort((a, b) => a - b);
  if (visits.length < 4) return null;
  const spanMs = visits[visits.length - 1] - visits[0];
  const spanMinutes = spanMs / 60000;
  // Heuristik: 8 checkpoint dalam ~5 menit atau rata-rata < 45 detik/checkpoint.
  const avgSeconds = spanMs / Math.max(1, visits.length - 1) / 1000;
  if (spanMinutes <= 10 && avgSeconds < 60) {
    return {
      count: visits.length,
      spanMinutes: Math.max(1, Math.round(spanMinutes)),
      avgSeconds: Math.max(1, Math.round(avgSeconds)),
    };
  }
  return null;
});

const evidenceRoles = [
  { value: 'all', label: 'Semua' },
  { value: 'checkpoint_photo', label: 'Foto checkpoint' },
  { value: 'random_selfie', label: 'Selfie acak' },
] as const;

function evidenceCount(role: string) {
  return role === 'all'
    ? searchedEvidence.value.length
    : searchedEvidence.value.filter(item => item.media_role === role).length;
}

function tabCount(tab: DetailTab) {
  if (tab === 'checkpoint') return session.value?.checkpoints.length ?? 0;
  if (tab === 'evidence') return evidence.value.length + unlinkedCount.value;
  if (tab === 'findings') return findings.value.length;
  return session.value?.events.length ?? 0;
}

const roleLabel = mediaRoleLabel;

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

function validationReasonLabel(reason?: string | null): string {
  if (!reason) return '';
  const labels: Record<string, string> = {
    GPS_NOT_CAPTURED: 'Scan tanpa GPS. Lokasi tidak terekam saat checkpoint dipindai.',
    GPS_REQUIRED: 'GPS wajib, tetapi tidak tersedia.',
    OUTSIDE_GEOFENCE: 'Lokasi scan berada di luar radius checkpoint.',
    MINIMUM_DWELL_NOT_MET: 'Waktu tinggal di checkpoint kurang dari minimum.',
    FIXED_ROUTE_ORDER_VIOLATION: 'Urutan checkpoint tidak sesuai rute tetap.',
    CHECKPOINT_REVISITED: 'Checkpoint dipindai ulang.',
    CHECKPOINT_NOT_IN_SESSION: 'Checkpoint tidak termasuk dalam sesi ini.',
  };
  return labels[reason] ?? reason;
}

const selectedEvidence = ref<Evidence | null>(null);
const copiedHash = ref<string | null>(null);

function openEventMedia(event: PatrolEventDetail, media: PatrolMedia) {
  selectedEvidence.value = evidenceFromEvent(event, media);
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

const CHECKPOINT_STATUS_FILTERS = [
  { value: 'all', label: 'Semua status' },
  { value: 'visited', label: 'Dikunjungi' },
  { value: 'pending', label: 'Menunggu' },
  { value: 'skipped', label: 'Dilewati' },
  { value: 'exception', label: 'Eksepsi' },
];

const checkpointQuery = ref('');
const checkpointStatusFilter = ref('all');
const filteredCheckpoints = computed(() => {
  const q = checkpointQuery.value.trim().toLowerCase();
  return (session.value?.checkpoints ?? []).filter((checkpoint) => {
    const matchesStatus =
      checkpointStatusFilter.value === 'all' || checkpoint.status === checkpointStatusFilter.value;
    if (!matchesStatus) return false;
    if (!q) return true;
    const haystack = [
      checkpoint.name,
      checkpoint.code,
      checkpoint.zone_name,
      checkpoint.building_name,
    ]
      .filter(Boolean)
      .join(' ')
      .toLowerCase();
    return haystack.includes(q);
  });
});

const selectedCheckpoint = ref<PatrolCheckpointDetail | null>(null);
const selectedCheckpointEvidence = computed<Evidence[]>(() => {
  const checkpoint = selectedCheckpoint.value;
  if (!checkpoint) return [];
  return evidence.value.filter(
    (item) => item.checkpoint?.id === checkpoint.id
      || item.checkpoint?.checkpoint_id === checkpoint.checkpoint_id,
  );
});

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

const alertCounts = computed(() => ({
  unlinkedMedia: unlinkedCount.value,
  openFindings: openFindings.value.length,
  flaggedEvents: (session.value?.events ?? []).filter(
    (event) => event.validation_status !== 'valid',
  ).length,
}));

function tabAlertCount(tab: DetailTab) {
  return alertCountForTab(tab, alertCounts.value);
}

async function jumpToSection(id: string) {
  const tab = SECTION_TABS[id];
  if (tab) activateTab(tab);
  await nextTick();
  const target = document.getElementById(id);
  if (!target) return;
  target.focus({ preventScroll: true });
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

function eventCategory(type: string): string {
  if (type.includes('checkpoint')) return 'Checkpoint';
  if (type.includes('checklist')) return 'Checklist';
  if (type.startsWith('face.')) return 'Verifikasi wajah';
  if (type.includes('finding')) return 'Temuan';
  if (type.includes('session') || type.startsWith('patrol.')) return 'Sesi';
  return 'Lainnya';
}

const eventQuery = ref('');
const eventStatusFilter = ref('all');
const filteredEvents = computed(() => {
  const q = eventQuery.value.trim().toLowerCase();
  const checkpoints = session.value?.checkpoints ?? [];
  return (session.value?.events ?? []).filter((event) => {
    const matchesStatus =
      eventStatusFilter.value === 'all' ||
      (eventStatusFilter.value === 'valid' && event.validation_status === 'valid') ||
      (eventStatusFilter.value === 'flagged' && event.validation_status !== 'valid');
    if (!matchesStatus) return false;
    if (!q) return true;
    const checkpoint = resolveEventCheckpoint(event, checkpoints);
    const haystack = [
      formatEventCheckpointTitle(
        eventTypeLabel(event.event_type, event.face_verification?.result),
        event,
        checkpoints,
      ),
      checkpoint?.name,
      checkpoint?.code,
      event.event_type,
      event.validation_status,
      event.validation_reason,
      event.face_verification?.result,
      event.face_verification?.review_status,
    ]
      .filter(Boolean)
      .join(' ')
      .toLowerCase();
    return haystack.includes(q);
  });
});

const validEventCount = computed(
  () => (session.value?.events ?? []).filter((event) => event.validation_status === 'valid').length,
);
const flaggedEventCount = computed(
  () => (session.value?.events.length ?? 0) - validEventCount.value,
);
const eventKindSummary = computed(() => {
  const kinds = new Set((session.value?.events ?? []).map((event) => eventCategory(event.event_type)));
  return kinds.size ? [...kinds].join(' · ') : '-';
});
const latestEvent = computed(() => {
  return (session.value?.events ?? []).reduce<PatrolEventDetail | null>((latest, event) => {
    if (!latest) return event;
    const current = new Date(event.received_at_server ?? event.occurred_at_device ?? 0).getTime();
    const previous = new Date(latest.received_at_server ?? latest.occurred_at_device ?? 0).getTime();
    return current > previous ? event : latest;
  }, null);
});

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

    <LoadingState v-if="loading && !session" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!session" title="Tidak ditemukan" message="Sesi patroli tidak ditemukan" />
    <template v-else>
      <section class="card session-head" aria-label="Identitas sesi patroli">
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
            <button type="button" class="secondary" @click="printSummary">
              <Printer class="icon-xs" aria-hidden="true" /> Cetak ringkasan
            </button>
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
        <dl class="session-facts">
          <div>
            <dt>Mulai</dt>
            <dd class="mono">{{ formatDateTime(session.started_at_device) }}</dd>
          </div>
          <div>
            <dt>Selesai</dt>
            <dd class="mono">{{ formatDateTime(session.completed_at_device) }}</dd>
          </div>
          <div>
            <dt>Durasi</dt>
            <dd>{{ durationLabel }}</dd>
          </div>
          <div>
            <dt>Urutan</dt>
            <dd>{{ formatStatusLabel(session.sequence_mode_snapshot) }}</dd>
          </div>
        </dl>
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

      <section v-if="suspiciouslyFastVisit || faceVerificationMismatch" class="patrol-warnings" aria-label="Peringatan patroli">
        <p v-if="suspiciouslyFastVisit" class="warning-banner">
          <strong>Putaran tidak wajar cepat.</strong>
          {{ suspiciouslyFastVisit.count }} checkpoint tercatat dalam {{ suspiciouslyFastVisit.spanMinutes }} menit (rata-rata {{ suspiciouslyFastVisit.avgSeconds }} detik/checkpoint). Perlu ditinjau.
        </p>
        <p v-if="faceVerificationMismatch" class="warning-banner">
          <strong>Verifikasi wajah tidak tercatat.</strong>
          Ada {{ selfieEvidenceCount }} selfie, tetapi tidak ada record verifikasi wajah. Cek apakah verifikasi berjalan atau sinkronisasi verifikasi gagal.
        </p>
      </section>

      <section class="kpi-grid detail-kpis" aria-label="Ringkasan hasil patroli">
        <article class="kpi detail-kpi">
          <span class="kpi-label">Checkpoint dikunjungi</span>
          <strong>{{ visitedCount }}<span class="kpi-total">/{{ totalCheckpoints }}</span></strong>
          <div class="kpi-foot">
            <span
              class="status-chip"
              :class="totalCheckpoints && visitedCount >= totalCheckpoints ? 'st-completed' : 'warn'"
            >{{ progressPercent }}%</span>
            <span>
              {{ checkpointStatusSummary || (totalCheckpoints ? 'Belum ada checkpoint dikunjungi' : 'Belum ada checkpoint') }}
            </span>
          </div>
        </article>
        <article class="kpi detail-kpi">
          <span class="kpi-label">Temuan</span>
          <strong>{{ findings.length }}</strong>
          <div class="kpi-foot">
            <span>{{ findings.length ? `${openFindings.length} belum ditangani` : 'Tidak ada temuan tercatat' }}</span>
            <button v-if="findings.length" type="button" class="kpi-link" @click="jumpToSection('findings-section')">
              Lihat temuan <ArrowRight class="icon-xs" aria-hidden="true" />
            </button>
          </div>
        </article>
        <article class="kpi detail-kpi" :class="{ 'is-attention': unlinkedCount > 0 }">
          <span class="kpi-label">Bukti belum tertaut</span>
          <strong>{{ unlinkedCount }}</strong>
          <div class="kpi-foot">
            <button v-if="unlinkedCount" type="button" class="kpi-link" @click="jumpToSection('unlinked-section')">
              Periksa bukti <ArrowRight class="icon-xs" aria-hidden="true" />
            </button>
            <span v-else>Semua bukti tertaut ke checkpoint</span>
          </div>
        </article>
        <article class="kpi detail-kpi">
          <span class="kpi-label">Verifikasi wajah</span>
          <strong>{{ session.face_verifications.length }}</strong>
          <div class="kpi-foot">
            <span v-if="pendingFaceReviews.length">{{ pendingFaceReviews.length }} perlu review</span>
            <span v-else-if="session.face_verifications.length">Tidak ada perlu review</span>
            <span v-else>Belum ada pemeriksaan</span>
          </div>
        </article>
      </section>

      <div class="detail-layout">
        <div ref="detailMainRef" class="detail-main">
          <nav class="detail-tabs" role="tablist" aria-label="Bagian detail patroli">
            <button
              v-for="(tab, index) in DETAIL_TABS"
              :id="`patrol-tab-${tab.id}`"
              :key="tab.id"
              type="button"
              role="tab"
              class="detail-tab"
              :class="{ active: activeTab === tab.id }"
              :aria-selected="activeTab === tab.id"
              :aria-controls="`patrol-panel-${tab.id}`"
              :tabindex="activeTab === tab.id ? 0 : -1"
              @click="selectTab(tab.id)"
              @keydown="onTabKeydown($event, index)"
            >
              {{ tab.label }}
              <span class="detail-tab-count" aria-hidden="true">{{ tabCount(tab.id) }}</span>
              <span
                v-if="tabAlertCount(tab.id)"
                class="detail-tab-alert"
                aria-hidden="true"
                :title="`${tabAlertCount(tab.id)} perlu perhatian`"
              >{{ tabAlertCount(tab.id) }}</span>
            </button>
          </nav>

          <div
            v-if="activeTab === 'checkpoint'"
            id="patrol-panel-checkpoint"
            class="detail-panel"
            role="tabpanel"
            aria-labelledby="patrol-tab-checkpoint"
          >
            <section id="checkpoints-section" class="card" tabindex="-1" aria-labelledby="checkpoints-title">
              <div class="section-head">
                <div>
                  <h2 id="checkpoints-title">Checkpoint</h2>
                  <p class="meta">Urutan kunjungan, waktu, dan pemenuhan syarat bukti</p>
                </div>
              </div>
              <div class="detail-toolbar">
                <label class="detail-field detail-field-search">
                  <span>Cari checkpoint</span>
                  <span class="search-input">
                    <Search class="icon-sm" aria-hidden="true" />
                    <input
                      v-model="checkpointQuery"
                      type="search"
                      placeholder="Nama, kode, zona, atau gedung…"
                    />
                  </span>
                </label>
                <label class="detail-field">
                  <span>Status</span>
                  <select v-model="checkpointStatusFilter">
                    <option v-for="option in CHECKPOINT_STATUS_FILTERS" :key="option.value" :value="option.value">
                      {{ option.label }}
                    </option>
                  </select>
                </label>
                <span class="meta detail-result-count" aria-live="polite">
                  Menampilkan {{ filteredCheckpoints.length }} dari {{ session.checkpoints.length }} checkpoint
                </span>
              </div>
              <EmptyState
                v-if="!session.checkpoints.length"
                title="Belum ada checkpoint"
                message="Sesi ini tidak memiliki checkpoint"
              />
              <EmptyState
                v-else-if="!filteredCheckpoints.length"
                title="Tidak ada checkpoint cocok"
                message="Ubah kata kunci atau filter status."
              />
              <div v-else class="table-wrap">
                <table class="checkpoint-table">
                  <thead>
                    <tr>
                      <th class="cell-order" scope="col">No.</th>
                      <th scope="col">Checkpoint</th>
                      <th scope="col">Zona / Gedung</th>
                      <th scope="col">Waktu</th>
                      <th scope="col">Status</th>
                      <th scope="col">Kebutuhan</th>
                      <th class="cell-action" scope="col">Aksi</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr v-for="c in filteredCheckpoints" :key="c.id">
                      <td><span class="order-badge mono">{{ c.planned_order ?? '-' }}</span></td>
                      <td>
                        <strong class="checkpoint-cell-name">{{ c.name }}</strong>
                        <span class="checkpoint-cell-code mono">{{ c.code }}</span>
                      </td>
                      <td class="checkpoint-cell-location">
                        {{ c.zone_name ?? '-' }} / {{ c.building_name ?? '-' }}
                      </td>
                      <td class="mono checkpoint-cell-time">
                        {{ c.visited_at_device ? formatDateTime(c.visited_at_device) : '-' }}
                      </td>
                      <td>
                        <span class="badge" :class="statusBadgeClass(c.status)">{{ formatStatusLabel(c.status) }}</span>
                      </td>
                      <td>
                        <div v-if="checkpointRequirements(c).length" class="chip-row">
                          <span
                            v-for="requirement in checkpointRequirements(c)"
                            :key="requirement"
                            class="status-chip"
                          >{{ requirement }}</span>
                        </div>
                        <span v-else class="meta">-</span>
                      </td>
                      <td class="cell-action">
                        <button
                          type="button"
                          class="secondary compact-btn"
                          @click="selectedCheckpoint = c"
                        >
                          Detail
                        </button>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </section>
          </div>

          <div
            v-else-if="activeTab === 'findings'"
            id="patrol-panel-findings"
            class="detail-panel"
            role="tabpanel"
            aria-labelledby="patrol-tab-findings"
          >
          <section id="findings-section" class="card" tabindex="-1" aria-labelledby="findings-title">
            <div class="section-head">
              <div>
                <h2 id="findings-title">Temuan</h2>
                <p class="meta">{{ findings.length }} temuan · {{ openFindings.length }} belum ditangani</p>
              </div>
            </div>
            <div class="detail-toolbar">
              <label class="detail-field detail-field-search">
                <span>Cari temuan</span>
                <span class="search-input">
                  <Search class="icon-sm" aria-hidden="true" />
                  <input
                    v-model="findingQuery"
                    type="search"
                    placeholder="Catatan, checkpoint, atau nomor laporan…"
                  />
                </span>
              </label>
              <label class="detail-field">
                <span>Penanganan</span>
                <select v-model="findingStatusFilter">
                  <option value="all">Semua status</option>
                  <option value="open">Belum ditangani</option>
                  <option value="resolved">Sudah ditangani</option>
                </select>
              </label>
              <span class="meta detail-result-count" aria-live="polite">
                Menampilkan {{ filteredFindings.length }} dari {{ findings.length }} temuan
              </span>
            </div>
            <p v-if="promoteError" class="field-error" role="alert">{{ promoteError }}</p>
            <EmptyState v-if="!findings.length" title="Tidak ada temuan" message="Tidak ada temuan patroli pada sesi ini" />
            <EmptyState
              v-else-if="!filteredFindings.length"
              title="Tidak ada temuan cocok"
              message="Ubah kata kunci atau filter penanganan."
            />
            <ul v-else class="findings-list">
              <li
                v-for="f in filteredFindings"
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
          </div>

          <div
            v-else-if="activeTab === 'evidence'"
            id="patrol-panel-evidence"
            class="detail-panel"
            role="tabpanel"
            aria-labelledby="patrol-tab-evidence"
          >
          <section id="gallery-section" class="card" tabindex="-1" aria-labelledby="gallery-title">
            <div class="section-head">
              <div>
                <h2 id="gallery-title">Galeri bukti</h2>
                <p class="meta">{{ evidence.length }} bukti media · pilih kartu untuk melihat detail, metadata, dan unduhan</p>
              </div>
            </div>
            <div class="detail-toolbar">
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
              <label class="detail-field detail-field-search">
                <span>Cari bukti</span>
                <span class="search-input">
                  <Search class="icon-sm" aria-hidden="true" />
                  <input
                    v-model="evidenceQuery"
                    type="search"
                    placeholder="Nama checkpoint, caption, peran, atau ID media…"
                  />
                </span>
              </label>
              <span class="meta detail-result-count" aria-live="polite">
                Menampilkan {{ filteredEvidence.length }} dari {{ evidence.length }} bukti
              </span>
            </div>
            <EmptyState v-if="!evidence.length" title="Belum ada bukti" message="Belum ada bukti media pada sesi ini" />
            <EmptyState
              v-else-if="!filteredEvidence.length"
              title="Tidak ada bukti cocok"
              message="Ubah filter atau kata kunci pencarian."
            />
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
                  :aria-label="`Lihat bukti ${evidenceTitle(item)}`"
                  @click="selectedEvidence = item"
                >
                  <AuthorizedImage
                    v-if="item.mime_type?.startsWith('image/') && item.download_path"
                    :path="item.download_path"
                    :alt="`Bukti ${evidenceTitle(item)}`"
                  />
                  <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
                </button>
                <div class="evidence-body">
                  <div class="evidence-top">
                    <span class="meta evidence-role">{{ evidenceSubtitle(item) }} · #{{ index + 1 }}</span>
                    <span v-if="needsReview(item)" class="status-chip warn">Perlu review</span>
                  </div>
                  <strong class="evidence-caption">{{ evidenceTitle(item) }}</strong>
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
            v-if="unlinkedCount"
            id="unlinked-section"
            class="card unlinked-card"
            tabindex="-1"
            aria-labelledby="unlinked-title"
          >
            <div class="section-head">
              <div>
                <h2 id="unlinked-title">Bukti belum tertaut</h2>
                <p class="meta">{{ unlinkedCount }} media belum terhubung ke checkpoint. Periksa keterkaitannya sebelum menutup audit sesi.</p>
              </div>
              <span class="status-chip warn">Perlu ditinjau</span>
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
                  @click="selectedEvidence = { ...item, checkpoint: null, faceResult: null, faceReviewStatus: null }"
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
                      @click="selectedEvidence = { ...item, checkpoint: null, faceResult: null, faceReviewStatus: null }"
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
          </div>

          <div
            v-else-if="activeTab === 'activity'"
            id="patrol-panel-activity"
            class="detail-panel"
            role="tabpanel"
            aria-labelledby="patrol-tab-activity"
          >
          <section id="timeline-section" class="card" tabindex="-1" aria-labelledby="timeline-title">
            <div class="section-head">
              <div>
                <h2 id="timeline-title">Aktivitas &amp; audit</h2>
                <p class="meta">{{ session.events.length }} event tercatat · waktu perangkat dan server</p>
              </div>
            </div>
            <dl class="audit-summary" aria-label="Ringkasan aktivitas">
              <div>
                <dt>Jenis aktivitas</dt>
                <dd>{{ eventKindSummary }}</dd>
              </div>
              <div>
                <dt>Validasi event</dt>
                <dd :class="{ 'audit-valid': session.events.length > 0 && flaggedEventCount === 0 }">
                  {{ validEventCount }} valid<template v-if="flaggedEventCount"> · {{ flaggedEventCount }} perlu dicek</template>
                </dd>
              </div>
              <div>
                <dt>Event terakhir</dt>
                <dd>
                  <template v-if="latestEvent">
                    <span class="mono">{{ formatDateTime(latestEvent.received_at_server ?? latestEvent.occurred_at_device) }}</span>
                    · {{ formatEventCheckpointTitle(eventTypeLabel(latestEvent.event_type, latestEvent.face_verification?.result), latestEvent, session.checkpoints) }}
                  </template>
                  <template v-else>-</template>
                </dd>
              </div>
            </dl>
            <h3 class="timeline-heading">Timeline event</h3>
            <div class="detail-toolbar">
              <label class="detail-field detail-field-search">
                <span>Cari aktivitas</span>
                <span class="search-input">
                  <Search class="icon-sm" aria-hidden="true" />
                  <input
                    v-model="eventQuery"
                    type="search"
                    placeholder="Jenis event, checkpoint, status validasi, atau alasan…"
                  />
                </span>
              </label>
              <label class="detail-field">
                <span>Validasi</span>
                <select v-model="eventStatusFilter">
                  <option value="all">Semua validasi</option>
                  <option value="valid">Valid</option>
                  <option value="flagged">Perlu dicek</option>
                </select>
              </label>
              <span class="meta detail-result-count" aria-live="polite">
                Menampilkan {{ filteredEvents.length }} dari {{ session.events.length }} event
              </span>
            </div>
            <EmptyState v-if="!session.events.length" title="Belum ada event" message="Belum ada event tercatat pada sesi ini" />
            <EmptyState
              v-else-if="!filteredEvents.length"
              title="Tidak ada event cocok"
              message="Ubah kata kunci atau filter validasi."
            />
            <ol v-else class="event-timeline">
              <li
                v-for="e in filteredEvents"
                :key="e.id"
                class="event-item"
                :class="`validation-${e.validation_status}`"
              >
                <span class="event-dot" aria-hidden="true" />
                <div class="event-body">
                  <div class="event-head">
                    <strong class="event-title">
                      {{ formatEventCheckpointTitle(eventTypeLabel(e.event_type, e.face_verification?.result), e, session.checkpoints) }}
                    </strong>
                    <span class="badge" :class="statusBadgeClass(e.validation_status)">
                      {{ formatStatusLabel(e.validation_status) }}
                    </span>
                    <span class="event-time">
                      <span class="meta-label">Perangkat</span>
                      <span class="mono">{{ formatDateTime(e.occurred_at_device) }}</span>
                    </span>
                  </div>
                  <p v-if="e.validation_reason" class="event-reason">{{ validationReasonLabel(e.validation_reason) }}</p>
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
                        Lihat {{ eventMediaLabel(m, e, session.checkpoints) }}
                      </button>
                      <button
                        v-if="m.download_path"
                        type="button"
                        class="media-action"
                        @click="downloadEvidence(m)"
                      >
                        <Download class="icon-xs" aria-hidden="true" />
                        Unduh {{ eventMediaLabel(m, e, session.checkpoints) }}
                      </button>
                      <span v-else class="meta">{{ eventMediaLabel(m, e, session.checkpoints) }} tidak tersedia</span>
                    </template>
                  </div>
                </div>
              </li>
            </ol>
          </section>
          </div>
        </div>

        <div class="detail-aside">
          <section id="face-section" class="card" tabindex="-1" aria-labelledby="face-title">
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
        <h3 class="modal-sub">Foto checkpoint</h3>
        <p v-if="!selectedCheckpointEvidence.length" class="meta">Belum ada foto untuk checkpoint ini</p>
        <div v-else class="checkpoint-evidence-grid">
          <figure
            v-for="item in selectedCheckpointEvidence"
            :key="item.id"
            class="checkpoint-evidence-item"
          >
            <div class="checkpoint-evidence-preview">
              <AuthorizedImage
                v-if="item.mime_type?.startsWith('image/') && item.download_path"
                :path="item.download_path"
                :alt="`Foto ${selectedCheckpoint.name}`"
              />
              <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
            </div>
            <figcaption class="checkpoint-evidence-meta">
              <span class="meta">
                {{ evidenceSubtitle(item) }}
                <span class="mono">· {{ formatDateTime(item.captured_at_device) }}</span>
              </span>
              <button
                v-if="item.download_path"
                type="button"
                class="secondary compact-btn"
                @click="downloadEvidence(item)"
              >
                <Download class="icon-xs" aria-hidden="true" /> Unduh
              </button>
            </figcaption>
          </figure>
        </div>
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
      :title="selectedEvidence ? evidenceTitle(selectedEvidence) : 'Detail bukti'"
      :subtitle="selectedEvidence ? evidenceSubtitle(selectedEvidence) : 'Pratinjau bukti patroli'"
      size="lg"
      @update:open="(open: boolean) => { if (!open) selectedEvidence = null; }"
    >
      <template v-if="selectedEvidence">
        <div class="evidence-modal-preview">
          <AuthorizedImage
            v-if="selectedEvidence.mime_type?.startsWith('image/') && selectedEvidence.download_path"
            :path="selectedEvidence.download_path"
            :alt="`Bukti ${evidenceTitle(selectedEvidence)}`"
          />
          <span v-else class="evidence-cover-empty">Media tidak tersedia</span>
        </div>
        <dl class="facts">
          <div><dt>Jenis</dt><dd>{{ roleLabel(selectedEvidence.media_role) }}</dd></div>
          <div v-if="selectedEvidence.checkpoint">
            <dt>Checkpoint</dt>
            <dd>{{ selectedEvidence.checkpoint.name }} · <span class="mono">{{ selectedEvidence.checkpoint.code }}</span></dd>
          </div>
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
.patrol-warnings { display: grid; gap: 8px; margin: 0 0 12px; }
.warning-banner {
  margin: 0;
  padding: 10px 12px;
  border-radius: var(--radius-sm);
  border: 1px solid var(--sem-amber-border, #f59e0b55);
  background: var(--sem-amber-bg, #f59e0b18);
  color: var(--text-primary);
  font-size: 13px;
}
.detail-tabs {
  position: sticky;
  top: 76px;
  z-index: 5;
  align-self: start;
  display: flex;
  gap: 4px;
  padding: 4px;
  overflow-x: auto;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-md);
  background: var(--glass-card);
  scrollbar-width: thin;
}
.detail-tab {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  flex: 0 0 auto;
  min-height: 36px;
  padding: 6px 12px;
  border: 0;
  border-radius: var(--radius-sm);
  background: transparent;
  color: var(--text-secondary);
  font-size: 13px;
  font-weight: 500;
  white-space: nowrap;
  cursor: pointer;
  transition: background-color var(--dur-fast) ease, color var(--dur-fast) ease;
}
.detail-tab:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
}
.detail-tab.active {
  background: var(--nav-active-bg);
  color: var(--text-primary);
  box-shadow: inset 0 0 0 1px var(--glass-border-color);
}
.detail-tab-count {
  min-width: 20px;
  padding: 1px 5px;
  border-radius: var(--radius-xs);
  background: var(--glass-input);
  color: var(--text-secondary);
  font-family: "JetBrains Mono", ui-monospace, monospace;
  font-size: 11px;
  line-height: 1.4;
  text-align: center;
  font-variant-numeric: tabular-nums;
}
.detail-tab.active .detail-tab-count {
  background: var(--glass-elevated);
  color: var(--text-primary);
}
.detail-tab-alert {
  display: inline-grid;
  place-items: center;
  min-width: 18px;
  height: 18px;
  padding: 0 5px;
  border: 1px solid var(--sem-amber-border);
  border-radius: 999px;
  background: var(--sem-amber-bg);
  color: var(--sem-amber);
  font-family: "JetBrains Mono", ui-monospace, monospace;
  font-size: 10.5px;
  font-weight: 600;
  line-height: 1;
  font-variant-numeric: tabular-nums;
}
.detail-panel {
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
  scroll-margin-top: 148px;
}
.detail-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  gap: 10px 12px;
  margin-bottom: 12px;
}
.detail-field {
  display: grid;
  gap: 5px;
  flex: 0 1 180px;
  min-width: 0;
  font-size: 12px;
  font-weight: 500;
  color: var(--text-secondary);
}
.detail-field-search {
  flex: 1 1 260px;
  max-width: 380px;
}
.detail-field .search-input {
  width: 100%;
}
.detail-field select {
  min-height: 38px;
  font-size: 12.5px;
}
.detail-result-count {
  margin-left: auto;
  align-self: center;
  color: var(--text-muted);
  font-size: 12px;
  white-space: nowrap;
  font-variant-numeric: tabular-nums;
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
.session-facts {
  display: flex;
  flex-wrap: wrap;
  gap: 6px 22px;
  margin: 14px 0 0;
  padding-top: 12px;
  border-top: 1px solid var(--divider-color);
}
.session-facts div {
  display: flex;
  align-items: baseline;
  gap: 6px;
  min-width: 0;
}
.session-facts dt {
  color: var(--text-muted);
  font-size: 11.5px;
}
.session-facts dd {
  margin: 0;
  color: var(--text-primary);
  font-size: 12px;
  font-variant-numeric: tabular-nums;
}
.session-facts dd.mono {
  font-size: 11.5px;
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

/* Summary metrics */
.detail-kpis {
  margin-bottom: 16px;
}
.detail-kpi {
  align-content: start;
  gap: 6px;
}
.kpi-total {
  margin-left: 2px;
  color: var(--text-muted);
  font-size: 16px;
  font-weight: 400;
}
.kpi-foot {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 8px;
  color: var(--text-muted);
  font-size: 12px;
  line-height: 1.4;
}
.detail-kpi.is-attention {
  border-color: var(--sem-amber-border);
}
.kpi-link {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  min-height: 24px;
  padding: 0;
  border: 0;
  background: transparent;
  color: var(--sem-blue);
  font: inherit;
  font-weight: 500;
  cursor: pointer;
}
.kpi-link:hover {
  text-decoration: underline;
}
.detail-kpi .status-chip {
  padding: 1px 6px;
  font-size: 11px;
}

/* Checkpoints */
.checkpoint-table {
  width: 100%;
  border-collapse: collapse;
  min-width: 820px;
  font-size: 12.5px;
  text-align: left;
}
.checkpoint-table th {
  padding: 10px 12px;
  background: var(--glass-input);
  color: var(--text-muted);
  font-size: 11.5px;
  font-weight: 500;
  border-bottom: 1px solid var(--divider-color);
  white-space: nowrap;
}
.checkpoint-table td {
  padding: 10px 12px;
  border-bottom: 1px solid var(--divider-color);
  vertical-align: middle;
  color: var(--text-primary);
}
.checkpoint-table tbody tr {
  transition: background-color var(--dur-fast) ease;
}
.checkpoint-table tbody tr:last-child td {
  border-bottom: 0;
}
.checkpoint-table tbody tr:hover {
  background: var(--glass-input);
}
.checkpoint-table .cell-order {
  width: 52px;
}
.checkpoint-table td.cell-action {
  text-align: right;
  white-space: nowrap;
}
.order-badge {
  display: inline-grid;
  place-items: center;
  min-width: 28px;
  height: 26px;
  padding: 0 5px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
  color: var(--text-secondary);
  font-size: 11px;
}
.checkpoint-cell-name {
  display: block;
  font-size: 13px;
  font-weight: 500;
  color: var(--text-primary);
  overflow-wrap: anywhere;
}
.checkpoint-cell-code {
  display: block;
  margin-top: 2px;
  color: var(--text-muted);
  font-size: 11px;
}
.checkpoint-table td.checkpoint-cell-location {
  max-width: 220px;
  color: var(--text-secondary);
}
.checkpoint-table td.checkpoint-cell-time {
  color: var(--text-secondary);
  white-space: nowrap;
  font-size: 11.5px;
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
.unlinked-card {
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
.audit-summary {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 12px;
  margin: 0 0 4px;
  padding: 12px 14px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
}
.audit-summary div {
  display: grid;
  gap: 2px;
  min-width: 0;
}
.audit-summary dt {
  color: var(--text-muted);
  font-size: 11.5px;
}
.audit-summary dd {
  margin: 0;
  color: var(--text-primary);
  font-size: 12.5px;
  font-weight: 500;
  overflow-wrap: anywhere;
  font-variant-numeric: tabular-nums;
}
.audit-summary dd.audit-valid {
  color: var(--sem-green);
}
.timeline-heading {
  margin: 14px 0 10px;
  font-size: 13.5px;
  font-weight: 500;
  color: var(--text-primary);
}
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
.checkpoint-evidence-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 12px;
}
.checkpoint-evidence-item {
  display: grid;
  gap: 8px;
  margin: 0;
  padding: 8px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-sm);
  background: var(--glass-input);
}
.checkpoint-evidence-preview {
  display: flex;
  align-items: center;
  justify-content: center;
  aspect-ratio: 4 / 3;
  border-radius: var(--radius-xs);
  overflow: hidden;
  background: var(--glass-card);
}
.checkpoint-evidence-preview img {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: contain;
}
.checkpoint-evidence-meta {
  display: flex;
  align-items: center;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 6px 8px;
}
.checkpoint-evidence-meta .meta {
  font-size: 11px;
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
  .audit-summary {
    grid-template-columns: 1fr;
  }
}
@media (max-width: 640px) {
  .detail-kpis {
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 8px;
  }
  .detail-kpi {
    padding: 12px;
  }
  .detail-kpi strong {
    font-size: 24px;
  }
  .detail-kpi .kpi-foot {
    font-size: 11.5px;
    gap: 4px 6px;
  }
  .detail-tab {
    min-height: 44px;
    padding: 8px 12px;
  }
  .detail-toolbar {
    align-items: stretch;
  }
  .detail-field,
  .detail-field-search {
    flex: 1 1 100%;
    max-width: none;
  }
  .detail-result-count {
    margin-left: 0;
    align-self: flex-start;
    white-space: normal;
  }
  .filter-tabs {
    width: 100%;
  }
  .checkpoint-evidence-grid {
    grid-template-columns: 1fr;
  }
  .session-facts {
    gap: 4px 14px;
  }
  .event-time {
    margin-left: 0;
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

@media print {
  :global(html),
  :global(body) {
    background: #ffffff !important;
    color: #111827 !important;
  }
  main {
    --glass-card: #ffffff;
    --glass-elevated: #ffffff;
    --glass-input: #f3f4f6;
    --glass-hover: #f3f4f6;
    --glass-border-color: #d1d5db;
    --glass-border-strong: #9ca3af;
    --text-primary: #111827;
    --text-secondary: #374151;
    --text-muted: #6b7280;
    --divider-color: #e5e7eb;
    --sem-green: #15803d;
    --sem-blue: #1d4ed8;
    --sem-amber: #92400e;
    --sem-red: #b91c1c;
    width: 100%;
    max-width: none;
    padding: 0;
  }
  :global(.sidebar),
  :global(.topbar),
  :global(.skip-link),
  .detail-tabs,
  .detail-toolbar,
  .head-actions,
  .kpi-link {
    display: none !important;
  }
  :global(.shell.desktop-shell) {
    display: block !important;
  }
  :global(#main-content.content) {
    display: block !important;
    width: 100%;
  }
  .detail-layout,
  .detail-main,
  .detail-aside {
    display: block;
  }
  .detail-aside {
    position: static;
    margin-top: 16px;
  }
  .detail-aside > * + * {
    margin-top: 16px;
  }
  .card,
  .kpi {
    border: 1px solid #d1d5db;
    background: #ffffff;
    break-inside: avoid;
  }
  .detail-kpis {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .checkpoint-table {
    min-width: 0;
  }
  .evidence-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
