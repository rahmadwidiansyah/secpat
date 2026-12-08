<script setup lang="ts">defineProps<{ errors: string[] }>();</script>
<template><div v-if="errors.length" class="state error" role="alert"><strong>Periksa isian</strong><ul><li v-for="e in errors" :key="e">{{ e }}</li></ul></div></template>
