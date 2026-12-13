<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { RouterLink, useRoute } from 'vue-router';
import { ArrowLeft } from '@lucide/vue';
import { apiUrl } from '../../api/client';
import { getPatrolSession, type PatrolMedia, type PatrolSessionDetail } from '../../api/patrol';
import { formatDateTime } from '../../lib/datetime';
import { formatStatusLabel, statusBadgeClass } from '../../lib/status';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import EmptyState from '../../components/state/EmptyState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import LoadingState from '../../components/state/LoadingState.vue';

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

const selfieChallengeIds = computed(
  () => new Set(session.value?.route_snapshot?.selfie_challenges ?? []),
);
function checkpointRequirements(checkpoint: { photo_required: boolean; checkpoint_id: string }) {
  const requirements: string[] = [];
  if (checkpoint.photo_required) requirements.push('Foto wajib');
  if (selfieChallengeIds.value.has(checkpoint.checkpoint_id)) requirements.push('Selfie acak');
  return requirements;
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
      <section class="card">
        <div class="detail-heading">
          <div>
            <h2>{{ session.guard?.name ?? session.guard_user_id }}</h2>
            <p class="meta">
              <span class="mono">{{ session.route?.code }}</span> {{ session.route?.name }} · mode {{ session.sequence_mode_snapshot }}
            </p>
          </div>
          <span class="badge" :class="statusBadgeClass(session.status)">{{ formatStatusLabel(session.status) }}</span>
        </div>
        <dl class="facts">
          <div><dt>Mulai (device)</dt><dd class="mono">{{ formatDateTime(session.started_at_device) }}</dd></div>
          <div><dt>Mulai (server)</dt><dd class="mono">{{ formatDateTime(session.started_at_server) }}</dd></div>
          <div><dt>Selesai (device)</dt><dd class="mono">{{ formatDateTime(session.completed_at_device) }}</dd></div>
          <div><dt>Selesai (server)</dt><dd class="mono">{{ formatDateTime(session.completed_at_server) }}</dd></div>
          <div v-for="(value, key) in session.completion_summary ?? {}" :key="key">
            <dt>{{ key }}</dt>
            <dd>{{ value }}</dd>
          </div>
        </dl>
      </section>

      <section class="card" aria-labelledby="checkpoints-title">
        <h2 id="checkpoints-title">Checkpoint</h2>
        <EmptyState v-if="!session.checkpoints.length" title="Kosong" message="Sesi ini tidak punya checkpoint." />
        <div v-else class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Urutan</th>
                <th>Checkpoint</th>
                <th>Zona / Gedung</th>
                <th>Status</th>
                <th>Wajib</th>
                <th>Dikunjungi</th>
                <th>Checklist</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="c in session.checkpoints" :key="c.id">
                <td class="mono">{{ c.planned_order ?? '-' }}</td>
                <td>
                  <span class="mono">{{ c.code }}</span>
                  <div class="meta">{{ c.name }}</div>
                </td>
                <td>{{ c.zone_name ?? '-' }} / {{ c.building_name ?? '-' }}</td>
                <td>
                  <span class="badge" :class="statusBadgeClass(c.status)">{{ formatStatusLabel(c.status) }}</span>
                </td>
                <td>
                  <div v-if="checkpointRequirements(c).length" class="chip-row">
                    <span
                      v-for="requirement in checkpointRequirements(c)"
                      :key="requirement"
                      class="status-chip warn"
                    >{{ requirement }}</span>
                  </div>
                  <span v-else class="meta">-</span>
                </td>
                <td class="mono">{{ formatDateTime(c.visited_at_device) }}</td>
                <td>
                  <ul v-if="c.checklist_results.length" class="stack">
                    <li v-for="r in c.checklist_results" :key="r.item_key">
                      <span>{{ r.label }}: <strong>{{ r.result }}</strong><span v-if="r.note"> ({{ r.note }})</span></span>
                    </li>
                  </ul>
                  <span v-else class="meta">-</span>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="card" aria-labelledby="timeline-title">
        <h2 id="timeline-title">Timeline event</h2>
        <EmptyState v-if="!session.events.length" title="Kosong" message="Belum ada event pada sesi ini." />
        <div v-else class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Event</th>
                <th>Waktu device</th>
                <th>Waktu server</th>
                <th>Validasi</th>
                <th>GPS</th>
                <th>Bukti</th>
                <th>Wajah</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="e in session.events" :key="e.id">
                <td class="mono">{{ e.event_type }}</td>
                <td class="mono">{{ formatDateTime(e.occurred_at_device) }}</td>
                <td class="mono">{{ formatDateTime(e.received_at_server) }}</td>
                <td>
                  <span class="badge" :class="statusBadgeClass(e.validation_status)">{{ e.validation_status }}</span>
                  <span v-if="e.validation_reason" class="meta"> · {{ e.validation_reason }}</span>
                </td>
                <td class="mono">
                  {{ e.latitude ?? '-' }}, {{ e.longitude ?? '-' }}
                  <span v-if="e.gps_accuracy_m"> ±{{ e.gps_accuracy_m }}m</span>
                </td>
                <td>
                  <template v-if="e.media.length">
                    <div v-for="m in e.media" :key="m.id">
                      <img
                        v-if="m.mime_type?.startsWith('image/') && m.download_path"
                        :src="apiUrl(m.download_path)"
                        :alt="`Bukti ${m.media_role}`"
                        class="evidence-thumb"
                        loading="lazy"
                      />
                      <a v-if="m.download_path" :href="apiUrl(m.download_path)" target="_blank" rel="noopener">
                        {{ m.media_role }}
                      </a>
                      <span v-else class="meta">{{ m.media_role }} (media tidak tersedia)</span>
                    </div>
                  </template>
                  <span v-else class="meta">-</span>
                </td>
                <td>
                  <template v-if="e.face_verification">
                    <span>{{ e.face_verification.result }} · review {{ e.face_verification.review_status }}</span>
                    <span
                      v-if="e.face_verification.review_status === 'pending' || e.face_verification.result === 'failed' || e.face_verification.result === 'manual_review'"
                      class="status-chip warn"
                    >
                      Perlu review
                    </span>
                  </template>
                  <span v-else class="meta">-</span>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="card" aria-labelledby="gallery-title">
        <div class="detail-heading" style="margin-bottom: 14px;">
          <h2 id="gallery-title">Galeri bukti</h2>
          <label class="field" style="min-width: 200px;">
            Filter bukti
            <select v-model="evidenceFilter">
              <option value="all">Semua</option>
              <option value="checkpoint_photo">Foto checkpoint</option>
              <option value="random_selfie">Selfie acak</option>
            </select>
          </label>
        </div>
        <EmptyState v-if="!filteredEvidence.length" title="Kosong" message="Belum ada bukti foto pada sesi ini." />
        <div v-else class="evidence-grid">
          <article
            v-for="item in filteredEvidence"
            :key="item.id"
            class="card"
            :class="{ 'needs-review': needsReview(item) }"
            :data-testid="needsReview(item) ? 'evidence-needs-review' : 'evidence-item'"
          >
            <img
              v-if="item.mime_type?.startsWith('image/') && item.download_path"
              :src="apiUrl(item.download_path)"
              :alt="`Bukti ${item.media_role}`"
              class="evidence-thumb"
              loading="lazy"
            />
            <p style="margin-top: 8px;"><strong>{{ item.media_role }}</strong></p>
            <p class="meta mono">
              GPS {{ item.latitude ?? '-' }}, {{ item.longitude ?? '-' }}
              <span v-if="item.gps_accuracy_m">±{{ item.gps_accuracy_m }}m</span>
            </p>
            <p class="meta">Diambil {{ formatDateTime(item.captured_at_device) }}</p>
            <p v-if="item.sha256" class="meta mono"><small>SHA-256 {{ item.sha256 }}</small></p>
            <div style="display:flex; align-items:center; justify-content:space-between; gap:8px; margin-top:8px;">
              <span v-if="needsReview(item)" class="status-chip warn">Perlu review</span>
              <a v-if="item.download_path" :href="apiUrl(item.download_path)" target="_blank" rel="noopener" class="secondary">
                Unduh
              </a>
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
            class="card"
            data-testid="unlinked-evidence"
          >
            <img
              v-if="item.mime_type?.startsWith('image/') && item.download_path"
              :src="apiUrl(item.download_path)"
              alt="Bukti belum tertaut"
              class="evidence-thumb"
              loading="lazy"
            />
            <p class="meta mono">
              GPS {{ item.latitude ?? '-' }}, {{ item.longitude ?? '-' }}
              <span v-if="item.gps_accuracy_m">±{{ item.gps_accuracy_m }}m</span>
            </p>
            <p class="meta">Diambil {{ formatDateTime(item.captured_at_device) }}</p>
            <a v-if="item.download_path" :href="apiUrl(item.download_path)" target="_blank" rel="noopener" class="secondary">
              Unduh
            </a>
          </article>
        </div>
      </section>

      <section class="card" aria-labelledby="face-title">
        <h2 id="face-title">Verifikasi wajah</h2>
        <EmptyState v-if="!session.face_verifications.length" title="Kosong" message="Tidak ada verifikasi wajah pada sesi ini." />
        <ul v-else class="stack">
          <li v-for="f in session.face_verifications" :key="f.id">
            <span class="grow">
              {{ f.result }} · liveness {{ f.liveness_result ?? '-' }} · {{ f.model_version ?? '-' }} · review_status {{ f.review_status }}
              <span v-if="f.review_note"> — {{ f.review_note }}</span>
            </span>
            <span v-if="f.review_status === 'pending'" class="status-chip warn">Perlu review</span>
          </li>
        </ul>
      </section>
    </template>
  </main>
</template>
