<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { RefreshCw } from '@lucide/vue';
import { api, apiUrl } from '../../api/client';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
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

async function review(id: string) {
  if (!(note.value[id] || '').trim()) return;
  msg.value = null;
  msgError.value = false;
  reviewing.value[id] = true;
  try {
    await api.patch(`/admin/face-verifications/${id}/review`, { review_note: (note.value[id] || '').trim() });
    msg.value = 'Review tercatat. Tidak mengubah status patrol.';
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
      subtitle="Tidak menampilkan embedding, template, landmark, atau similarity_score mentah. Acknowledgement/review tidak mengubah status patrol."
    >
      <template #actions>
        <button type="button" class="secondary" :disabled="loading" @click="load">
          <RefreshCw class="icon-xs" :class="{ 'spin-anim': loading }" aria-hidden="true" /> Segarkan
        </button>
      </template>
    </PageTopbar>

    <p v-if="msg" role="alert" :class="['notice', msgError || msg.startsWith('Gagal') ? 'error' : 'success']">{{ msg }}</p>
    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Tidak ada yang pending." />

    <div v-else style="display:grid; gap:16px;">
      <article v-for="r in rows" :key="r.id" class="card">
        <div class="detail-heading">
          <div>
            <h2>{{ r.guard?.name ?? '-' }}</h2>
            <p class="meta">
              {{ r.result }} · {{ r.purpose }} · liveness {{ r.liveness_result ?? '-' }} · {{ r.model_version ?? '-' }}
            </p>
          </div>
          <span v-if="r.review_status === 'pending'" class="status-chip warn">Perlu review</span>
          <span v-else class="badge" :class="statusBadgeClass(r.review_status)">
            {{ formatStatusLabel(r.review_status) }}
          </span>
        </div>

        <dl class="facts">
          <div><dt>Perangkat</dt><dd>{{ r.device?.device_name ?? '-' }}</dd></div>
          <div><dt>Sesi patroli</dt><dd class="mono">{{ r.patrol_session ? `Run ${r.patrol_session.run_number}` : '-' }}</dd></div>
          <div>
            <dt>GPS</dt>
            <dd class="mono">
              <template v-if="r.gps">
                {{ r.gps.latitude ?? '-' }}, {{ r.gps.longitude ?? '-' }}
                <span v-if="r.gps.accuracy_m"> ±{{ r.gps.accuracy_m }}m</span>
              </template>
              <template v-else>Tidak ada GPS.</template>
            </dd>
          </div>
          <div><dt>Diambil</dt><dd class="mono">{{ formatDateTime(r.performed_at_device) }}</dd></div>
        </dl>

        <div v-if="r.media?.length" class="evidence-grid" style="margin-bottom: 14px;">
          <figure v-for="m in r.media" :key="m.id" class="card" style="margin:0;">
            <img
              v-if="m.mime_type?.startsWith('image/') && m.download_path"
              :src="apiUrl(m.download_path)"
              :alt="`Bukti ${m.media_role}`"
              class="evidence-thumb"
              loading="lazy"
            />
            <figcaption class="meta" style="margin-top: 8px;">
              <strong>{{ m.media_role }}</strong> · {{ formatDateTime(m.captured_at_device) }}
            </figcaption>
            <p v-if="m.latitude !== null && m.latitude !== undefined" class="meta mono">
              GPS media {{ m.latitude }}, {{ m.longitude }}<span v-if="m.gps_accuracy_m"> ±{{ m.gps_accuracy_m }}m</span>
            </p>
            <p v-if="m.sha256" class="meta mono"><small>SHA-256 {{ m.sha256 }}</small></p>
            <a v-if="m.download_path" :href="apiUrl(m.download_path)" target="_blank" rel="noopener" class="secondary" style="margin-top: 8px;">
              Unduh
            </a>
          </figure>
        </div>
        <p v-else class="meta" style="margin-bottom: 12px;">Tidak ada media.</p>

        <label class="field">
          Catatan review
          <textarea v-model="note[r.id]" rows="2" placeholder="Tambahkan catatan hasil verifikasi..." />
        </label>
        <div class="actions">
          <button
            class="primary"
            type="button"
            :disabled="!(note[r.id] || '').trim() || reviewing[r.id]"
            @click="review(r.id)"
          >
            {{ reviewing[r.id] ? 'Menyimpan...' : 'Tandai reviewed' }}
          </button>
        </div>
      </article>
    </div>
  </main>
</template>
