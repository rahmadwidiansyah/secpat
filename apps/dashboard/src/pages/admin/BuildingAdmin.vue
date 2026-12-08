<script setup lang="ts">import AdminCrudPage from '../../components/admin/AdminCrudPage.vue';</script>
<template><AdminCrudPage endpoint="/admin/buildings" title="Gedung" :fields="[{key:'code',label:'Kode',required:true},{key:'name',label:'Nama',required:true}]" :columns="['code','name']" allow-delete /></template>
