<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { Plus } from '@lucide/vue';
import * as admin from '../../api/admin';
import { errorMessage } from '../../api/errors';
import { watchErrorsToast, watchMessageToast } from '../../composables/useToast';
import {
  buildFieldPayload,
  columnLabel,
  columnValue,
  createFormDefaults,
  editFormValues,
  validateRequiredFields,
} from '../../lib/admin-crud';
import type { AdminColumn, AdminField } from '../../types/admin';
import PageTopbar from '../layout/PageTopbar.vue';
import ModalDialog from '../ui/ModalDialog.vue';
import ConfirmDialog from '../state/ConfirmDialog.vue';
import EmptyState from '../state/EmptyState.vue';
import ErrorState from '../state/ErrorState.vue';
import LoadingState from '../state/LoadingState.vue';
import ValidationSummary from '../state/ValidationSummary.vue';

const props = withDefaults(defineProps<{
  endpoint: string;
  title: string;
  subtitle?: string;
  fields: AdminField[];
  columns: AdminColumn[];
  allowDelete?: boolean;
  allowCreate?: boolean;
  allowUpdate?: boolean;
}>(), {
  allowDelete: false,
  allowCreate: true,
  allowUpdate: true,
});

const rows = ref<any[]>([]);
const loading = ref(true);
const error = ref<string | null>(null);
const notice = ref<string | null>(null);
const noticeError = ref(false);
const editing = ref<any | null>(null);
const form = ref<Record<string, any>>({});
const confirmDelete = ref<any | null>(null);
const submitting = ref(false);
const validation = ref<string[]>([]);
watchMessageToast(notice, noticeError);
watchErrorsToast(validation);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    rows.value = await admin.list(props.endpoint);
  } catch {
    error.value = 'Tidak bisa memuat data.';
  } finally {
    loading.value = false;
  }
}
onMounted(load);

function startCreate() {
  editing.value = {};
  form.value = createFormDefaults(props.fields);
  validation.value = [];
  notice.value = null;
  noticeError.value = false;
}

function startEdit(row: any) {
  editing.value = row;
  form.value = editFormValues(props.fields, row);
  validation.value = [];
  notice.value = null;
  noticeError.value = false;
}

function cancel() {
  editing.value = null;
  form.value = {};
  validation.value = [];
}

function isMono(col: AdminColumn): boolean {
  return typeof col !== 'string' && Boolean(col.mono);
}

function badgeClass(col: AdminColumn, row: Record<string, any>): string | null {
  if (typeof col === 'string' || !col.badge) return null;
  return col.badge(row);
}

async function save() {
  validation.value = [];
  notice.value = null;
  noticeError.value = false;
  const missing = validateRequiredFields(props.fields, form.value);
  if (missing.length) {
    validation.value = missing;
    return;
  }
  submitting.value = true;
  try {
    const body = buildFieldPayload(props.fields, form.value);
    if (editing.value?.id) {
      await admin.update(props.endpoint, editing.value.id, body);
      notice.value = 'Data diperbarui.';
    } else {
      await admin.create(props.endpoint, body);
      notice.value = 'Data ditambahkan.';
    }
    cancel();
    await load();
  } catch (cause: any) {
    validation.value = [errorMessage(cause, 'Gagal menyimpan. Periksa isian dan izin.')];
  } finally {
    submitting.value = false;
  }
}

async function doDelete() {
  if (!confirmDelete.value) return;
  notice.value = null;
  noticeError.value = false;
  try {
    await admin.remove(props.endpoint, confirmDelete.value.id);
    notice.value = 'Data dihapus.';
    await load();
  } catch (cause: any) {
    notice.value = errorMessage(cause, 'Gagal menghapus data.');
    noticeError.value = true;
  } finally {
    confirmDelete.value = null;
  }
}
</script>

<template>
  <main>
    <PageTopbar :title="title" :subtitle="subtitle">
      <template v-if="allowCreate" #actions>
        <button type="button" class="primary" @click="startCreate">
          <Plus class="icon-xs" aria-hidden="true" /> Tambah
        </button>
      </template>
    </PageTopbar>

    <p v-if="notice" role="alert" :class="['notice', noticeError ? 'error' : 'success']">{{ notice }}</p>
    <LoadingState v-if="loading && !rows.length" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />
    <EmptyState v-else-if="!rows.length" title="Kosong" message="Belum ada data." />
    <div v-else class="table-wrap" :aria-busy="loading">
      <p v-if="loading" class="sr-only" role="status">Memuat pembaruan</p>
      <table>
        <caption class="sr-only">{{ title }}</caption>
        <thead>
          <tr>
            <th v-for="c in columns" :key="columnLabel(c)" scope="col">{{ columnLabel(c) }}</th>
            <th v-if="allowUpdate || allowDelete" scope="col">Aksi</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="row in rows" :key="row.id">
            <td v-for="c in columns" :key="typeof c === 'string' ? c : c.key" :class="{ mono: isMono(c) }">
              <span v-if="badgeClass(c, row)" class="badge" :class="badgeClass(c, row)">
                {{ columnValue(c, row) }}
              </span>
              <template v-else>{{ columnValue(c, row) }}</template>
            </td>
            <td v-if="allowUpdate || allowDelete">
              <div class="row-actions">
                <button v-if="allowUpdate" type="button" class="secondary" :aria-label="`Edit ${columnValue(columns[0], row)}`" @click="startEdit(row)">Edit</button>
                <button v-if="allowDelete" type="button" class="danger" :aria-label="`Hapus ${columnValue(columns[0], row)}`" @click="confirmDelete = row">Hapus</button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <ModalDialog
      :open="!!editing"
      :title="editing?.id ? `Edit ${title}` : `Tambah ${title}`"
      :subtitle="editing?.id ? 'Perbarui isian data lalu simpan.' : 'Lengkapi isian data baru.'"
      @update:open="(open: boolean) => !open && cancel()"
    >
      <ValidationSummary :errors="validation" />
      <form class="modal-form crud-modal-form" @submit.prevent="save">
        <template v-for="field in fields" :key="field.key">
          <label
            v-if="field.type === 'checkbox'"
            class="choice-card form-span"
            :class="{ checked: form[field.key] }"
          >
            <input v-model="form[field.key]" type="checkbox" />
            <span class="choice-card-copy">
              <span class="choice-card-title">{{ field.label }}</span>
              <span v-if="field.help" class="choice-card-help">{{ field.help }}</span>
            </span>
          </label>
          <label
            v-else
            class="form-field"
            :class="{ 'form-span': field.type === 'textarea' }"
          >
            {{ field.label }}
            <select v-if="field.type === 'select'" v-model="form[field.key]" :required="field.required">
              <option value="">Pilih {{ field.label.toLowerCase() }}</option>
              <option
                v-for="option in field.options ?? []"
                :key="String(option.value)"
                :value="option.value"
                :disabled="option.disabled"
              >
                {{ option.label }}
              </option>
            </select>
            <textarea
              v-else-if="field.type === 'textarea'"
              v-model="form[field.key]"
              :required="field.required"
              :placeholder="field.placeholder"
            />
            <input
              v-else-if="field.type === 'number'"
              v-model.number="form[field.key]"
              type="number"
              :required="field.required"
              :placeholder="field.placeholder"
              :min="field.min"
              :max="field.max"
              :step="field.step"
            />
            <input
              v-else
              v-model="form[field.key]"
              :type="field.type || 'text'"
              :required="field.required"
              :placeholder="field.placeholder"
            />
            <small v-if="field.help" class="field-help">{{ field.help }}</small>
          </label>
        </template>
        <div class="actions">
          <button type="button" class="secondary" @click="cancel">Batal</button>
          <button type="submit" class="primary" :disabled="submitting">
            {{ submitting ? 'Menyimpan...' : 'Simpan Perubahan' }}
          </button>
        </div>
      </form>
    </ModalDialog>

    <ConfirmDialog
      :open="!!confirmDelete"
      title="Hapus data"
      message="Tindakan ini tercatat di audit log. Konfirmasi eksplisit. Batalkan kalau ragu."
      danger
      confirm-label="Hapus"
      @update:open="(v: boolean) => !v && (confirmDelete = null)"
      @confirm="doDelete"
    />
  </main>
</template>

<style scoped>
.crud-modal-form {
  grid-template-columns: 1fr;
  gap: 16px;
}
.crud-modal-form input:not([type='checkbox']):not([type='radio']),
.crud-modal-form select,
.crud-modal-form textarea {
  width: 100%;
  min-width: 0;
  box-sizing: border-box;
}
</style>
