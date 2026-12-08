<script setup lang="ts">import AdminCrudPage from '../../components/admin/AdminCrudPage.vue';</script>
<template><AdminCrudPage endpoint="/admin/devices" title="Perangkat" :fields="[]" :columns="['id','user_id','device_name','platform','status','last_seen_at','revoked_at']" :allow-create="false" :allow-update="false" allow-delete /></template>
