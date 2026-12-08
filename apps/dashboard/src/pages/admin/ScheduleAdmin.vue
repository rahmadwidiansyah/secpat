<script setup lang="ts">
import { ref, onMounted } from 'vue';
import * as admin from '../../api/admin';
import ConfirmDialog from '../../components/state/ConfirmDialog.vue';
import LoadingState from '../../components/state/LoadingState.vue'; import EmptyState from '../../components/state/EmptyState.vue'; import ErrorState from '../../components/state/ErrorState.vue';
const rows=ref<any[]>([]); const loading=ref(true); const error=ref<string|null>(null); const msg=ref<string|null>(null); const confirm=ref<any|null>(null); const submitting=ref(false);
async function load(){ loading.value=true; error.value=null; try { rows.value=await admin.list('/admin/schedules'); } catch { error.value='Tidak bisa memuat jadwal.'; } finally { loading.value=false; } }
onMounted(load);
async function doPublish(){ if(!confirm.value) return; submitting.value=true; msg.value=null; try { await admin.publishSchedule(confirm.value.id); await load(); } catch(e:any){ msg.value=e?.response?.data?.message ?? 'Gagal publish jadwal.'; } finally { confirm.value=null; submitting.value=false; } }
</script>
<template><main><header class="topbar"><h1>Jadwal</h1></header>
<p v-if="msg" role="alert" class="error">{{ msg }}</p>
<LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" /><EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada jadwal." /><div v-else class="table-wrap"><table><thead><tr><th>Tanggal</th><th>Status</th><th>Mulai</th><th>Selesai</th><th>Aksi</th></tr></thead><tbody>
<tr v-for="s in rows" :key="s.id"><td>{{ s.duty_date }}</td><td>{{ s.status }}</td><td>{{ s.starts_at }}</td><td>{{ s.ends_at }}</td><td><button type="button" class="primary" :disabled="submitting || s.status==='cancelled'" @click="confirm=s">Publish</button></td></tr></tbody></table></div>
<ConfirmDialog :open="!!confirm" title="Publish jadwal" message="Publish memvalidasi assignment. Tercatat audit. Konfirmasi eksplisit." confirm-label="Publish" @update:open="(v:boolean)=>!v&&(confirm=null)" @confirm="doPublish" />
</main></template>
