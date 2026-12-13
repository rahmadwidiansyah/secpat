<script setup lang="ts">
import AdminCrudPage from '../../components/admin/AdminCrudPage.vue';
import type { AdminColumn, AdminField } from '../../types/admin';

const fields: AdminField[] = [
  { key: 'code', label: 'Kode', required: true, placeholder: 'BLD-UTAMA' },
  { key: 'name', label: 'Nama', required: true, placeholder: 'Gedung Utama' },
  { key: 'description', label: 'Deskripsi', type: 'textarea' },
  { key: 'is_active', label: 'Aktif', type: 'checkbox', defaultValue: true },
];

const columns: AdminColumn[] = [
  { key: 'code', label: 'Kode', mono: true },
  { key: 'name', label: 'Nama' },
  { key: 'zones_count', label: 'Zona' },
  {
    key: 'is_active',
    label: 'Status',
    badge: (row) => (row.is_active ? 'badge-green' : 'badge-neutral'),
    format: (row) => (row.is_active ? 'Aktif' : 'Nonaktif'),
  },
];
</script>

<template>
  <AdminCrudPage
    endpoint="/admin/buildings"
    title="Gedung"
    subtitle="Master data gedung dan jumlah zona"
    :fields="fields"
    :columns="columns"
    allow-delete
  />
</template>
