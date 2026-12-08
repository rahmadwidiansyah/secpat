<script setup lang="ts">import AdminCrudPage from '../../components/admin/AdminCrudPage.vue';</script>
<template><AdminCrudPage endpoint="/admin/zones" title="Zona" :fields="[{key:'building_id',label:'Building ID',required:true},{key:'code',label:'Kode',required:true},{key:'name',label:'Nama',required:true}]" :columns="['code','name','building_id']" allow-delete /></template>
