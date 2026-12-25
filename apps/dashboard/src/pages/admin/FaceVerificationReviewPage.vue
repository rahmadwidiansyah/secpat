<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RefreshCw, Search } from '@lucide/vue';
import { api, apiUrl } from '../../api/client';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import AuthorizedImage from '../../components/media/AuthorizedImage.vue';
import ModalDialog from '../../components/ui/ModalDialog.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

type ReviewMedia = {
  id: string;
  media_role: string;
  mime_type?: string | null;
  sha256?: string | null;
  captured_at_device?: string | null;
  latitude?: number | null;
  longitude?: number | null;
  gps_accuracy_m?: number | null;
  download_path?: string | null;
};
type ReviewRow = {
  id: string;
  guard?: { id: string; name: string; username: string } | null;
  device?: { id: string; device_name: string } | null;
  patrol_session?: { id: string; run_number: number } | null;
  purpose: string;
  result: string;
  liveness_result?: string | null;
  model_version?: string | null;
  review_status: string;
  performed_at_device?: string | null;
  received_at_server?: string | null;
  gps?: { latitude: number | null; longitude: number | null; accuracy_m: number | null } | null;
  media?: ReviewMedia[];
};

const rows = ref<ReviewRow[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const note = ref<Record<string, string>>({});
const msg = ref<string | null>(null);
const msgError = ref(false);
const reviewing = ref<Record<string, boolean>>({});
const query = ref('');
const statusFilter = ref('');
const selectedRow = ref<ReviewRow | null>(null);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    const response = await api.get('/admin/face-verifications/review-queue');
    rows.value = response.data.data ?? [];
  } catch {
    error.value = 'Tidak bisa memuat antrean review.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

const pendingCount = computed(() => rows.value.filter((r) => r.review_status === 'pending').length);
const passedCount = computed(() =>
  rows.value.filter((r) => r.result === 'passed' || r.result === 'pass').length,
);
const failedCount = computed(() =>
  rows.value.filter((r) => r.result === 'failed' || r.result === 'manual_review').length,
);

const filteredRows = computed(() => {
  const q = query.value.trim().toLowerCase();
  return rows.value.filter((r) => {
    if (statusFilter.value === 'pending' && r.review_status !== 'pending') return false;
    if (statusFilter.value === 'reviewed' && r.review_status === 'pending') return false;
    if (!q) return true;
    return (
      (r.guard?.name ?? '').toLowerCase().includes(q) ||
      (r.device?.device_name ?? '').toLowerCase().includes(q) ||
      purposeLabel(r.purpose).toLowerCase().includes(q)
    );
  });
});

function clearFilters() {
  statusFilter.value = '';
  query.value = '';
}

const PURPOSE_LABELS: Record<string, string> = {
  random_selfie: 'Selfie acak',
  checkpoint_selfie: 'Selfie checkpoint',
  session_start: 'Mulai sesi',
  login: 'Login',
  manual: 'Manual',
  manual_check: 'Pemeriksaan manual',
  enrollment: 'Pendaftaran wajah',
};

function purposeLabel(purpose: string): string {
  return PURPOSE_LABELS[purpose] ?? purpose.replace(/_/g, ' ');
}

function firstImage(row: ReviewRow): ReviewMedia | null {
  return row.media?.find((m) => m.mime_type?.startsWith('image/') && m.download_path) ?? null;
}

async function review(id: string) {
  if (!(note.value[id] || '').trim()) return;
  msg.value = null;
  msgError.value = false;
  reviewing.value[id] = true;
  try {
    await api.patch(`/admin/face-verifications/${id}/review`, { review_note: (note.value[id] || '').trim() });
    msg.value = 'Review tercatat. Tidak mengubah status patrol.';
    selectedRow.value = null;
    await load();
  } catch (cause: any) {
    msg.value = cause?.response?.data?.message ?? 'Gagal review.';
    msgError.value = true;
  } finally {
    reviewing.value[id] = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar
      title="Review wajah"
      subtitle="Tinjau selfie satpam saat patroli. Catatan review tidak mengubah status patroli."
    >
      <template #actions>
        <button type="button" class="secondary" :disabled="loading" @click="load">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <p v-if="msg" role="alert" :class="['notice', msgError || msg.startsWith('Gagal') ? 'error' : 'success']">{{ msg }}</p>

    <section class="review-stats" aria-label="Ringkasan antrean review">
      <div class="stat-card card">
        <span class="stat-value">{{ pendingCount }}</span>
        <span class="stat-label">Perlu review</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ passedCount }}</span>
        <span class="stat-label">Hasil lulus</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ failedCount }}</span>
        <span class="stat-label">Gagal atau tinjau manual</span>
      </div>
      <div class="stat-card card">
        <span class="stat-value">{{ rows.length }}</span>
        <span class="stat-label">Total antrean</span>
      </div>
    </section>

    <div class="card filter-bar">
      <label class="filter-field">
        Status review
        <select v-model="statusFilter" class="status-select" aria-label="Filter status review">
          <option value="">Semua ({{ rows.length }})</option>
          <option value="pending">Perlu review ({{ pendingCount }})</option>
          <option value="reviewed">Sudah direview ({{ rows.length - pendingCount }})</option>
        </select>
      </label>
      <label class="filter-field search-field">
        Cari antrean
        <span class="search-input">
          <Search class="icon-sm" aria-hidden="true" />
          <input v-model="query" type="search" placeholder="Nama satpam, perangkat…" aria-label="Cari antrean review" />
        </span>
      </label>
      <button type="button" class="secondary" @click="clearFilters">Atur ulang</button>
    </div>

    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState
      v-else-if="!filteredRows.length"
      title="Kosong"
      :message="query || statusFilter ? 'Tidak ada antrean yang cocok dengan filter ini.' : 'Tidak ada yang pending.'"
    />

    <div v-else class="review-list card">
      <button
        v-for="r in filteredRows"
        :key="r.id"
        type="button"
        class="triage-item review-item"
        @click="selectedRow = r"
      >
        <div class="triage-left">
          <div class="triage-bar" :class="{ urgent: r.review_status === 'pending' }" />
          <span class="guard-avatar" aria-hidden="true">{{ (r.guard?.name ?? '?').slice(0, 1) }}</span>
          <div class="review-body">
            <strong class="triage-title">{{ r.guard?.name ?? '-' }}</strong>
            <span class="triage-guard">
              {{ purposeLabel(r.purpose) }} · Liveness {{ formatStatusLabel(r.liveness_result ?? '-') }}
              <template v-if="r.model_version"> · {{ r.model_version }}</template>
            </span>
            <span class="meta mono">
              {{ formatDateTime(r.performed_at_device) }}
              <template v-if="r.device"> · {{ r.device.device_name }}</template>
              <template v-if="r.patrol_session"> · Run {{ r.patrol_session.run_number }}</template>
            </span>
          </div>
        </div>
        <div class="review-side">
          <span v-if="r.review_status === 'pending'" class="status-chip warn">Perlu review</span>
          <span v-else class="badge" :class="statusBadgeClass(r.review_status)">
            {{ formatStatusLabel(r.review_status) }}
          </span>
          <span class="badge" :class="statusBadgeClass(r.result)">{{ formatStatusLabel(r.result) }}</span>
        </div>
      </button>
    </div>

    <ModalDialog
      :open="selectedRow !== null"
      :title="selectedRow ? `Review wajah · ${selectedRow.guard?.name ?? 'Satpam'}` : 'Review wajah'"
      subtitle="Periksa selfie, GPS, dan hasil verifikasi sebelum mencatat review."
      size="lg"
      @update:open="(open: boolean) => { if (!open) selectedRow = null; }"
    >
      <template v-if="selectedRow">
        <div class="review-modal-media">
          <figure v-for="m in selectedRow.media ?? []" :key="m.id" class="modal-media-cell">
            <AuthorizedImage
              v-if="m.mime_type?.startsWith('image/') && m.download_path"
              :path="m.download_path"
              :alt="`Bukti ${m.media_role}`"
              class="modal-media-img"
            />
            <figcaption class="meta modal-media-caption">
              <strong>{{ m.media_role }}</strong> · {{ formatDateTime(m.captured_at_device) }}
              <span v-if="m.latitude !== null && m.latitude !== undefined" class="mono">
                · GPS media {{ m.latitude }}, {{ m.longitude }}<template v-if="m.gps_accuracy_m"> ±{{ m.gps_accuracy_m }}m</template>
              </span>
              <span v-if="m.sha256" class="mono block">SHA-256 {{ m.sha256 }}</span>
              <a v-if="m.download_path" :href="apiUrl(m.download_path)" target="_blank" rel="noopener">Unduh bukti</a>
            </figcaption>
          </figure>
          <p v-if="!selectedRow.media?.length" class="meta">Tidak ada media.</p>
        </div>

        <dl class="facts">
          <div><dt>Perangkat</dt><dd>{{ selectedRow.device?.device_name ?? '-' }}</dd></div>
          <div><dt>Sesi patroli</dt><dd class="mono">{{ selectedRow.patrol_session ? `Run ${selectedRow.patrol_session.run_number}` : '-' }}</dd></div>
          <div>
            <dt>GPS</dt>
            <dd class="mono">
              <template v-if="selectedRow.gps">
                {{ selectedRow.gps.latitude ?? '-' }}, {{ selectedRow.gps.longitude ?? '-' }}
                <span v-if="selectedRow.gps.accuracy_m"> ±{{ selectedRow.gps.accuracy_m }}m</span>
              </template>
              <template v-else>Tidak ada GPS.</template>
            </dd>
          </div>
          <div><dt>Diambil</dt><dd class="mono">{{ formatDateTime(selectedRow.performed_at_device) }}</dd></div>
          <div><dt>Hasil</dt><dd>{{ formatStatusLabel(selectedRow.result) }} · Liveness {{ formatStatusLabel(selectedRow.liveness_result ?? '-') }} · {{ selectedRow.model_version ?? '-' }}</dd></div>
          <div><dt>Tujuan</dt><dd>{{ purposeLabel(selectedRow.purpose) }}</dd></div>
        </dl>

        <form class="review-form" @submit.prevent="review(selectedRow.id)">
          <label class="form-field">
            Catatan review
            <textarea v-model="note[selectedRow.id]" rows="3" placeholder="Tambahkan catatan hasil verifikasi..." />
          </label>
          <div class="actions">
            <button type="button" class="secondary" @click="selectedRow = null">Batal</button>
            <button
              type="submit"
              class="primary"
              :disabled="!(note[selectedRow.id] || '').trim() || reviewing[selectedRow.id]"
            >
              {{ reviewing[selectedRow.id] ? 'Menyimpan...' : 'Tandai reviewed' }}
            </button>
          </div>
        </form>
      </template>
    </ModalDialog>
  </main>
</template>

<style scoped>
.review-stats {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}
.review-list {
  padding: 4px 0;
}
.review-item {
  width: 100%;
  text-align: left;
  font: inherit;
  cursor: pointer;
  appearance: none;
  background: transparent;
  border-top: 0;
  border-right: 0;
  border-left: 0;
}
.guard-avatar {
  flex: 0 0 auto;
  width: 36px;
  height: 36px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--glass-elevated);
  border: 1px solid var(--glass-border-color);
  font-size: 13px;
  font-weight: 500;
  color: var(--text-primary);
}
.review-body {
  display: grid;
  min-width: 0;
  gap: 2px;
}
.review-side {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-shrink: 0;
  flex-wrap: wrap;
  justify-content: flex-end;
}
.review-modal-media {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(200px, 1fr));
  gap: 12px;
  margin-bottom: 14px;
}
.modal-media-cell {
  margin: 0;
  display: grid;
  gap: 6px;
  min-width: 0;
}
.modal-media-img {
  display: block;
  width: 100%;
  height: 220px;
  object-fit: cover;
  border-radius: 10px;
  border: 1px solid var(--glass-border-color);
  background: var(--glass-input);
}
.modal-media-caption {
  display: grid;
  gap: 2px;
  font-size: 11.5px;
}
.modal-media-caption .block {
  display: block;
  word-break: break-all;
}
.review-form {
  display: grid;
  gap: 12px;
  margin-top: 14px;
}
.form-field {
  display: grid;
  gap: 6px;
  font-size: 13px;
  font-weight: 600;
  color: var(--text-primary);
  min-width: 0;
}
.review-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
@media (max-width: 760px) {
  .review-stats {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
