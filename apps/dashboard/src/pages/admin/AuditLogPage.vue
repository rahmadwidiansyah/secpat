<script setup lang="ts">
import { ref, onMounted } from 'vue'; import { listAuditLogs } from '../../api/incidents'; import LoadingState from '../../components/state/LoadingState.vue'; import EmptyState from '../../components/state/EmptyState.vue'; import ErrorState from '../../components/state/ErrorState.vue';
const rows=ref<any[]>([]); const loading=ref(true); const error=ref<string|null>(null); const action=ref('');
async function load(){ loading.value=true; error.value=null; try { rows.value=await listAuditLogs(action.value?{action:action.value}:undefined); } catch { error.value='Tidak bisa memuat audit log.'; } finally { loading.value=false; } }
onMounted(load);
</script>
<template><main><h1>Audit log</h1><label>Action<input v-model="action" @keyup.enter="load" /></label><button type="button" class="secondary" @click="load">Filter</button><LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" /><EmptyState v-else-if="!rows.length" title="Kosong" message="Tidak ada audit." /><div v-else class="table-wrap"><table><thead><tr><th>Waktu</th><th>Aksi</th><th>Actor</th><th>Subject</th></tr></thead><tbody><tr v-for="r in rows" :key="r.id"><td>{{ r.created_at }}</td><td>{{ r.action }}</td><td>{{ r.actor_user_id }}</td><td>{{ r.subject_type }} {{ r.subject_id }}</td></tr></tbody></table></div></main></template>
