<script setup lang="ts">
import { ref, onMounted } from 'vue'; import { RouterLink } from 'vue-router';
import { listIncidents, type Incident } from '../api/incidents';
import LoadingState from '../components/state/LoadingState.vue'; import EmptyState from '../components/state/EmptyState.vue'; import ErrorState from '../components/state/ErrorState.vue';
const incidents=ref<Incident[]>([]); const loading=ref(true); const error=ref<string|null>(null); const listStatus=ref(''); // separate from triage status
async function load(){ loading.value=true; error.value=null; try { incidents.value=await listIncidents(listStatus.value||undefined); } catch { error.value='Tidak bisa memuat insiden.'; } finally { loading.value=false; } }
onMounted(load);
const urgentCount=()=>incidents.value.filter(i=>i.priority?.code==='urgent').length; // real loaded data only
</script>
<template>
  <main>
    <header class="topbar"><div><h1>Incident operations</h1><p>Ringkasan triage dan tindak lanjut</p></div><div class="urgent-count"><strong>{{ urgentCount() }}</strong><span>Urgent aktif</span></div></header>
    <section class="workspace">
      <div class="incident-list" aria-label="Daftar insiden">
        <div class="list-toolbar"><label>Status<select v-model="listStatus" @change="load"><option value="">Semua</option><option value="submitted">Submitted</option><option value="verified">Verified</option><option value="in_progress">In progress</option><option value="resolved">Resolved</option><option value="closed">Closed</option><option value="rejected">Rejected</option></select></label><button type="button" class="icon-button" :disabled="loading" @click="load" aria-label="Segarkan">Segarkan</button></div>
        <LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" /><EmptyState v-else-if="!incidents.length" title="Tidak ada insiden" message="Belum ada insiden yang cocok." /><div v-else>
          <RouterLink v-for="i in incidents" :key="i.id" class="incident-row" :to="`/incidents/${i.id}`"><span class="priority-dot" :class="i.priority?.code"></span><span><strong>{{ i.report_number || 'Belum bernomor' }}</strong><b>{{ i.title }}</b><small>{{ i.reporter?.name || 'Pelapor tidak diketahui' }}</small></span><em>{{ i.status }}</em></RouterLink>
        </div>
      </div>
    </section>
  </main>
</template>
