<script setup lang="ts">
import { ref, onMounted } from 'vue'; import { api } from '../../api/client'; import * as admin from '../../api/admin';
import LoadingState from '../../components/state/LoadingState.vue'; import EmptyState from '../../components/state/EmptyState.vue'; import ErrorState from '../../components/state/ErrorState.vue';
const rows=ref<any[]>([]); const loading=ref(true); const error=ref<string|null>(null);
async function load(){ loading.value=true; error.value=null; try { rows.value=await admin.list('/admin/duty-sessions'); } catch { error.value='Tidak bisa memuat sesi tugas.'; } finally { loading.value=false; } }
onMounted(load);
</script>
<template><main><h1>Duty monitor</h1><LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" /><EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada sesi tugas." /><div v-else class="table-wrap"><table><thead><tr><th>Guard</th><th>Status</th><th>Check-in</th><th>Check-out</th></tr></thead><tbody><tr v-for="d in rows" :key="d.id"><td>{{ d.guard_user_id }}</td><td>{{ d.status }}</td><td>{{ d.check_in_server_at || '-' }}</td><td>{{ d.check_out_server_at || '-' }}</td></tr></tbody></table></div></main></template>
