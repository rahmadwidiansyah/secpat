<script setup lang="ts">
import { ref, onMounted } from 'vue'; import * as admin from '../../api/admin'; import { api } from '../../api/client';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue'; import LoadingState from '../../components/state/LoadingState.vue'; import ErrorState from '../../components/state/ErrorState.vue';
const checkpoints=ref<any[]>([]); const keys=ref<any[]>([]); const rows=ref<any[]>([]); const loading=ref(true); const error=ref<string|null>(null); const confirm=ref<any|null>(null);
const checkpoint_id=ref(''); const validity_days=ref(90); const grace_days=ref(7); const msg=ref<string|null>(null); const submitting=ref(false);
async function load(){ loading.value=true; error.value=null; try { checkpoints.value=await admin.list('/admin/checkpoints'); } catch {} try { const r=await api.get('/checkpoints/qr-keys'); keys.value=r.data.data ?? []; } catch {} finally { loading.value=false; } }
onMounted(load);
async function loadForCheckpoint(){ if(!checkpoint_id.value) return; try { const r=await api.get(`/admin/checkpoints/${checkpoint_id.value}/qr-codes`); rows.value=r.data.data ?? []; } catch { rows.value=[]; } }
async function issue(){ if(!checkpoint_id.value) return; msg.value=null; submitting.value=true; try { await admin.post(`/admin/checkpoints/${checkpoint_id.value}/qr-codes`, { validity_days: validity_days.value, grace_days: grace_days.value }); msg.value='QR berhasil diterbitkan. Public key tersedia di bawah.'; await loadForCheckpoint(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal menerbitkan QR.'; } finally { submitting.value=false; } }
async function revoke(){ if(!confirm.value) return; submitting.value=true; msg.value=null; try { await admin.post(`/admin/qr-codes/${confirm.value.id}/revoke`, {}); msg.value='QR dicabut. Tercatat audit.'; confirm.value=null; await loadForCheckpoint(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal mencabut QR.'; } finally { submitting.value=false; } }
</script>
<template><main><h1>QR code</h1><LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" />
<p v-if="msg" role="alert" :class="['notice', msg.startsWith('Gagal') ? 'error' : '']">{{ msg }}</p>
<p>Tidak ada private key di UI. Public keys dari `/checkpoints/qr-keys`. **Tidak ada global `GET /admin/qr-codes`.** Rotate/revoke tercatat audit.</p>
<form @submit.prevent="issue" class="card"><label>Checkpoint<select v-model="checkpoint_id" @change="loadForCheckpoint"><option value="">Pilih</option><option v-for="c in checkpoints" :key="c.id" :value="c.id">{{ c.code }} {{ c.name }}</option></select></label><label>Validity days<input type="number" v-model.number="validity_days" min="1" /></label><label>Grace days<input type="number" v-model.number="grace_days" min="0" /></label><button class="primary" type="submit" :disabled="!checkpoint_id || submitting">{{ submitting ? 'Menerbitkan...' : 'Issue QR' }}</button></form>
<section><h2>Public keys</h2><ul><li v-for="k in keys" :key="k.key_id">{{ k.key_id }} {{ k.algorithm }}</li></ul></section>
<section v-if="rows.length"><h2>QR issued untuk checkpoint</h2><ul><li v-for="q in rows" :key="q.id">v{{ q.version }} {{ q.status }}<button class="danger" type="button" :disabled="submitting" @click="confirm=q">Revoke</button></li></ul></section>
<ConfirmDialog :open="!!confirm" title="Revoke QR" message="QR tidak valid lagi. Tercatat audit. Konfirmasi." danger confirm-label="Revoke" @update:open="(v:boolean)=>!v&&(confirm=null)" @confirm="revoke" />
</main></template>
