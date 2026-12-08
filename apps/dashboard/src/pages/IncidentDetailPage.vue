<script setup lang="ts">
import { ref, onMounted } from 'vue'; import { useRoute } from 'vue-router';
import { getIncident, changePriority, changeStatus, assign, addAction, listDocuments, generatePdf, documentDownloadUrl, listIncidentPriorities, type Incident, type IncidentDocument, type IncidentPriority, type IncidentPriorityCode, type IncidentStatus } from '../api/incidents';
import LoadingState from '../components/state/LoadingState.vue'; import ErrorState from '../components/state/ErrorState.vue'; import ValidationSummary from '../components/state/ValidationSummary.vue'; import ConfirmDialog from '../components/state/ConfirmDialog.vue';
const route=useRoute(); const inc=ref<Incident|null>(null); const docs=ref<IncidentDocument[]>([]); const loading=ref(true); const error=ref<string|null>(null);
const priority=ref<string>('medium'); const priorities=ref<IncidentPriority[]>([]); const status=ref<IncidentStatus>('submitted'); const reason=ref(''); const note=ref(''); const assigned=ref(''); const actionType=ref('note'); const submitting=ref(false); const validation=ref<string[]>([]); const confirmReject=ref(false); const confirmPdf=ref(false); const msg=ref<string|null>(null);
async function load(){ loading.value=true; error.value=null; try { const i=await getIncident(route.params.id as string); inc.value=i; priority.value=i.priority?.id ?? i.priority?.code ?? 'medium'; status.value=i.status; docs.value=await listDocuments(i.id).catch(()=>[]); } catch { error.value='Tidak bisa memuat insiden.'; } finally { loading.value=false; } }
onMounted(async()=>{ await load(); priorities.value=await listIncidentPriorities().catch(()=>[]); });
async function saveTriage(){ validation.value=[]; msg.value=null; if(!reason.value.trim()){ validation.value=['Alasan perubahan prioritas wajib diisi.']; return; } if(!inc.value) return; submitting.value=true; try { const sel=priorities.value.find(p=>p.id===priority.value);
      if (sel) { await changePriority(inc.value.id, sel.id, reason.value, sel.code); } else { await changePriority(inc.value.id, priority.value, reason.value, priority.value as IncidentPriorityCode); } await changeStatus(inc.value.id, status.value, note.value); msg.value='Triage disimpan.'; await load(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal menyimpan triage.'; } finally { submitting.value=false; } }
async function doReject(){ if(!inc.value) return; msg.value=null; submitting.value=true; try { await changeStatus(inc.value.id, 'rejected', note.value); msg.value='Insiden ditolak. Tercatat audit.'; await load(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal menolak insiden.'; } finally { submitting.value=false; } }
async function doAssign(){ if(!inc.value||!assigned.value.trim()) return; msg.value=null; submitting.value=true; try { await assign(inc.value.id, assigned.value.trim()); msg.value='Penugasan ditambah.'; assigned.value=''; await load(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal menambah penugasan.'; } finally { submitting.value=false; } }
async function doAddAction(){ if(!inc.value) return; msg.value=null; submitting.value=true; try { await addAction(inc.value.id, actionType.value, note.value); msg.value='Aksi ditambah.'; note.value=''; await load(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal menambah aksi.'; } finally { submitting.value=false; } }
async function doPdf(){ if(!inc.value) return; msg.value=null; submitting.value=true; try { await generatePdf(inc.value.id); docs.value=await listDocuments(inc.value.id); msg.value='Dokumen PDF dibuat.'; } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal membuat PDF.'; } finally { submitting.value=false; } }
</script>
<template>
  <main><LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" />
  <p v-if="msg" role="alert" :class="['notice', msg.startsWith('Gagal') ? 'error' : '']">{{ msg }}</p>
  <article v-else-if="inc">
    <div class="detail-heading"><div><small>{{ inc.report_number }}</small><h1>{{ inc.title }}</h1></div><span class="status-chip">{{ inc.status }}</span></div>
    <dl class="facts"><div><dt>Pelapor</dt><dd>{{ inc.reporter?.name || '-' }}</dd></div><div><dt>Diterima</dt><dd>{{ new Date(inc.received_at_server).toLocaleString('id-ID') }}</dd></div></dl>
    <p class="description">{{ inc.description }}</p>
    <ValidationSummary :errors="validation" />
    <div class="triage-grid"><label>Prioritas<select v-model="priority"><option v-for="p in priorities" :key="p.id" :value="p.id">{{ p.name }}</option><option v-if="!priorities.length" :value="priority">{{ priority }}</option></select></label><label>Status<select v-model="status"><option value="submitted">Submitted</option><option value="verified">Verified</option><option value="in_progress">In progress</option><option value="resolved">Resolved</option><option value="closed">Closed</option><option value="rejected">Rejected</option></select></label></div>
    <label class="field">Alasan perubahan prioritas<input v-model="reason" required /></label><label class="field">Catatan<textarea v-model="note" rows="3"></textarea></label>
    <div class="actions"><button type="button" class="secondary" :disabled="submitting" @click="confirmPdf=true">Buat dokumen PDF</button><button type="button" class="primary" :disabled="!reason.trim()||submitting" @click="saveTriage">{{ submitting ? 'Menyimpan...' : 'Simpan triage' }}</button></div>
    <section><h2>Penugasan</h2><label>User ID satpam<input v-model="assigned" /></label><button type="button" class="secondary" :disabled="submitting" @click="doAssign">Tambah penugasan</button></section>
    <section><h2>Tindak lanjut</h2><label>Jenis aksi<input v-model="actionType" /></label><button type="button" class="secondary" :disabled="submitting" @click="doAddAction">Tambah aksi</button></section>
    <section><h2>Reject insiden</h2><p>Konfirmasi eksplisit. Tercatat audit.</p><button type="button" class="danger" :disabled="submitting" @click="confirmReject=true">Reject insiden</button></section>
    <section v-if="docs.length" class="documents"><h3>Versi dokumen</h3><a v-for="d in docs" :key="d.id" :href="documentDownloadUrl(d.id)" target="_blank" rel="noopener">v{{ d.version }} . {{ d.document_number }}</a></section>
    <ConfirmDialog v-model:open="confirmPdf" title="Buat dokumen PDF" message="Membuat versi PDF baru. Versi lama tidak ditimpa." confirm-label="Buat PDF" @confirm="doPdf" />
    <ConfirmDialog v-model:open="confirmReject" title="Reject insiden" message="Insiden ditandai rejected. Tidak menuduh pelanggaran. Tercatat audit." danger confirm-label="Reject" @confirm="doReject" />
  </article></main>
</template>
