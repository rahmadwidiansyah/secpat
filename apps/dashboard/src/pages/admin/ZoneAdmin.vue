<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import * as admin from '../../api/admin';
import AdminCrudPage from '../../components/admin/AdminCrudPage.vue';
import type { AdminColumn, AdminField } from '../../types/admin';

type Building = { id: string; code: string; name: string; is_active: boolean };
const buildings = ref<Building[]>([]);

onMounted(async () => {
  buildings.value = await admin.list('/admin/buildings', { per_page: 200 }).catch(() => []);
});

const fields = computed<AdminField[]>(() => [
  {
    key: 'building_id',
    label: 'Gedung',
    type: 'select',
    required: true,
    options: buildings.value.map(building => ({
      value: building.id,
      label: `${building.code} — ${building.name}${building.is_active ? '' : ' (nonaktif)'}`,
      disabled: !building.is_active,
    })),
  },
  { key: 'code', label: 'Kode', required: true, placeholder: 'UTAMA-L1' },
  { key: 'name', label: 'Nama', required: true, placeholder: 'Lantai 1' },
  { key: 'floor_label', label: 'Lantai', placeholder: 'Contoh: Lantai 2 / Basement' },
  { key: 'description', label: 'Deskripsi', type: 'textarea' },
  { key: 'is_active', label: 'Aktif', type: 'checkbox', defaultValue: true },
]);

const columns = computed<AdminColumn[]>(() => [
  {
    key: 'building_id',
    label: 'Gedung',
    format: row => row.building?.name
      ?? buildings.value.find(building => building.id === row.building_id)?.name
      ?? row.building_id,
  },
  { key: 'code', label: 'Kode', mono: true },
  { key: 'name', label: 'Nama' },
  { key: 'floor_label', label: 'Lantai' },
  {
    key: 'is_active',
    label: 'Status',
    badge: row => (row.is_active ? 'badge-green' : 'badge-neutral'),
    format: row => (row.is_active ? 'Aktif' : 'Nonaktif'),
  },
]);
</script>

<template>
  <AdminCrudPage
    endpoint="/admin/zones"
    title="Zona"
    subtitle="Pembagian lantai atau area di dalam gedung"
    :fields="fields"
    :columns="columns"
    allow-delete
  />
</template>
