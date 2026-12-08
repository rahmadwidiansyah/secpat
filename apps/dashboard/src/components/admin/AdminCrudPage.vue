<script setup lang="ts">
import { ref, onMounted } from 'vue';
import * as admin from '../../api/admin';
import LoadingState from '../state/LoadingState.vue'; import EmptyState from '../state/EmptyState.vue'; import ErrorState from '../state/ErrorState.vue'; import ConfirmDialog from '../state/ConfirmDialog.vue';
type Field = { key: string; label: string; type?: string; required?: boolean };
const props = defineProps<{ endpoint: string; title: string; fields: Field[]; columns: string[]; allowDelete?: boolean; allowCreate?: boolean; allowUpdate?: boolean }>();
const rows=ref<any[]>([]); const loading=ref(true); const error=ref<string|null>(null); const editing=ref<any|null>(null); const form=ref<Record<string,any>>({}); const confirmDelete=ref<any|null>(null); const submitting=ref(false); const validation=ref<string[]>([]);
async function load(){ loading.value=true; error.value=null; try { rows.value=await admin.list(props.endpoint); } catch { error.value='Tidak bisa memuat data.'; } finally { loading.value=false; } }
onMounted(load);
function startCreate(){ editing.value={}; form.value={}; validation.value=[]; }
function startEdit(row:any){ editing.value=row; form.value={...row}; validation.value=[]; }
function cancel(){ editing.value=null; form.value={}; }
async function save(){ validation.value=[]; const missing=props.fields.filter(f=>f.required&&(form.value[f.key]===undefined||form.value[f.key]===''||form.value[f.key]===null)).map(f=>f.label+' wajib diisi.'); if(missing.length){ validation.value=missing; return; } submitting.value=true; try { const body={...form.value}; if(editing.value?.id){ await admin.update(props.endpoint, editing.value.id, body); } else { await admin.create(props.endpoint, body); } cancel(); await load(); } catch { validation.value=['Gagal menyimpan. Periksa isian dan izin.']; } finally { submitting.value=false; } }
async function doDelete(){ if(!confirmDelete.value) return; try { await admin.remove(props.endpoint, confirmDelete.value.id); await load(); } finally { confirmDelete.value=null; } }
</script>
<template>
  <main><header class="topbar"><div><h1>{{ title }}</h1></div><button v-if="allowCreate !== false" type="button" class="primary" @click="startCreate">Tambah</button></header>
  <LoadingState v-if="loading" /><ErrorState v-else-if="error" :message="error" @retry="load" /><EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada data." />
  <div v-else class="table-wrap"><table><thead><tr><th v-for="c in columns" :key="c">{{ c }}</th><th>Aksi</th></tr></thead><tbody>
    <tr v-for="row in rows" :key="row.id"><td v-for="c in columns" :key="c">{{ row[c] ?? '-' }}</td><td><button v-if="allowUpdate !== false" type="button" class="secondary" @click="startEdit(row)">Edit</button><button v-if="allowDelete" type="button" class="danger" @click="confirmDelete=row">Hapus</button></td></tr>
  </tbody></table></div>
  <div v-if="editing" class="card"><h2>{{ editing.id ? 'Edit' : 'Tambah' }}</h2><p v-if="validation.length" role="alert" class="error">{{ validation.join(' ') }}</p><form @submit.prevent="save">
    <label v-for="f in fields" :key="f.key">{{ f.label }}<input :type="f.type||'text'" v-model="form[f.key]" :required="f.required" /></label>
    <div class="actions"><button type="button" class="secondary" @click="cancel">Batal</button><button type="submit" class="primary" :disabled="submitting">{{ submitting ? 'Menyimpan...' : 'Simpan' }}</button></div></form></div>
  <ConfirmDialog :open="!!confirmDelete" title="Hapus data" message="Tindakan ini tercatat di audit log. Konfirmasi eksplisit. Batalkan kalau ragu." danger confirm-label="Hapus" @update:open="(v:boolean)=>!v&&(confirmDelete=null)" @confirm="doDelete" />
  </main>
</template>
