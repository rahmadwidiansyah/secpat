<script setup lang="ts">
import AdminCrudPage from '../../components/admin/AdminCrudPage.vue';
import type { AdminColumn, AdminField } from '../../types/admin';

const fields: AdminField[] = [
  { key: 'code', label: 'Kode', required: true, placeholder: 'SH-PAGI' },
  { key: 'name', label: 'Nama', required: true, placeholder: 'Shift Pagi' },
  { key: 'starts_at', label: 'Jam mulai', type: 'time', required: true },
  { key: 'ends_at', label: 'Jam selesai', type: 'time', required: true },
  { key: 'crosses_midnight', label: 'Melewati tengah malam', type: 'checkbox', help: 'Centang bila shift berakhir pada hari berikutnya.' },
  { key: 'is_active', label: 'Aktif', type: 'checkbox', defaultValue: true },
];

const shortTime = (value: unknown) => String(value ?? '').slice(0, 5) || '-';
const columns: AdminColumn[] = [
  { key: 'code', label: 'Kode', mono: true },
  { key: 'name', label: 'Nama' },
  { key: 'starts_at', label: 'Mulai', mono: true, format: row => shortTime(row.starts_at) },
  { key: 'ends_at', label: 'Selesai', mono: true, format: row => shortTime(row.ends_at) },
  {
    key: 'is_active',
    label: 'Status',
    badge: row => (row.is_active ? 'badge-green' : 'badge-neutral'),
    format: row => (row.is_active ? 'Aktif' : 'Nonaktif'),
  },
];
</script>

<template>
  <AdminCrudPage
    endpoint="/admin/shifts"
    title="Shift"
    subtitle="Jam kerja dan template waktu jaga"
    :fields="fields"
    :columns="columns"
    allow-delete
  />
</template>
