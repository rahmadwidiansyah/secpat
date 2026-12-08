<script setup lang="ts">import AdminCrudPage from '../../components/admin/AdminCrudPage.vue';</script>
<template><AdminCrudPage endpoint="/incidents" title="Dokumen" :fields="[]" :columns="['id','report_number','title','status']" :allow-create="false" :allow-update="false" :allow-delete="false" /></template>
