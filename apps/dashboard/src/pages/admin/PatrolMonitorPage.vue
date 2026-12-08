<script setup lang="ts">
import { ref, onMounted } from 'vue'; import { api } from '../../api/client'; import * as admin from '../../api/admin';
import LoadingState from '../../components/state/LoadingState.vue'; import EmptyState from '../../components/state/EmptyState.vue'; import ErrorState from '../../components/state/ErrorState.vue';
const rows=ref<any[]>([]); const loading=ref(true); const error=ref<string|null>(null);
async function load(){ loading.value=true; error.value=null; try { rows.value=await admin.list('/admin/patrol-sessions'); } catch { error.value='Tidak bisa memuat sesi patroli.'; } finally { loading.value=false; } }
onMounted(load);
</script>
<template><main><h1>Patrol monitor</h1><LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" /><EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada sesi patroli." /><div v-else class="table-wrap"><table><thead><tr><th>Guard</th><th>Route</th><th>Run</th><th>Status</th><th>Mulai</th><th>Selesai</th></tr></thead><tbody><tr v-for="p in rows" :key="p.id"><td>{{ p.guard_user_id }}</td><td>{{ p.route_id }}</td><td>{{ p.run_number }}</td><td>{{ p.status }}</td><td>{{ p.started_at_server || '-' }}</td><td>{{ p.completed_at_server || '-' }}</td></tr></tbody></table></div></main></template>
