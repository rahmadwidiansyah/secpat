<script setup lang="ts">
import { ref, onMounted } from 'vue'; import { api } from '../../api/client'; import LoadingState from '../../components/state/LoadingState.vue'; import EmptyState from '../../components/state/EmptyState.vue'; import ErrorState from '../../components/state/ErrorState.vue';
const rows=ref<any[]>([]); const loading=ref(true); const error=ref<string|null>(null); const note=ref<Record<string,string>>({}); const msg=ref<string|null>(null); const reviewing=ref<Record<string,boolean>>({});
async function load(){ loading.value=true; error.value=null; try { const r=await api.get('/admin/face-verifications/review-queue'); rows.value=r.data.data ?? []; } catch { error.value='Tidak bisa memuat antrean review.'; } finally { loading.value=false; } }
onMounted(load);
async function review(id:string){ if(!(note.value[id]||'').trim()) return; msg.value=null; reviewing.value[id]=true; try { await api.patch(`/admin/face-verifications/${id}/review`, { review_note: (note.value[id]||'').trim() }); msg.value='Review tercatat. Tidak mengubah status patrol.'; await load(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal review.'; } finally { reviewing.value[id]=false; } }
</script>
<template><main><h1>Review wajah</h1><p>Tidak menampilkan embedding, template, landmark, atau similarity_score mentah. Acknowledgement/review tidak mengubah status patrol.</p>
<LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" />
<p v-if="msg" role="alert" :class="['notice', msg.startsWith('Gagal') ? 'error' : '']">{{ msg }}</p>
<EmptyState v-else-if="!rows.length" title="Kosong" message="Tidak ada yang pending." /><div v-else v-for="r in rows" :key="r.id" class="card"><strong>{{ r.result }}</strong><span>{{ r.purpose }} {{ r.liveness_result }} {{ r.model_version }}</span><label>Catatan review<textarea v-model="note[r.id]" rows="2"></textarea></label><button class="primary" type="button" :disabled="!(note[r.id]||'').trim() || reviewing[r.id]" @click="review(r.id)">{{ reviewing[r.id] ? 'Menyimpan...' : 'Tandai reviewed' }}</button></div></main></template>
