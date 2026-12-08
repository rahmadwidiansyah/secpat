<script setup lang="ts">defineProps<{ title?: string; message: string }>(); defineEmits<{ retry: [] }>();</script>
<template><div class="state error" role="alert"><strong>{{ title || 'Terjadi kesalahan' }}</strong><p>{{ message }}</p><button type="button" @click="$emit('retry')">Coba lagi</button></div></template>
