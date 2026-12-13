<script setup lang="ts">
import { RefreshCw } from '@lucide/vue';

defineProps<{ title?: string; message: string }>();
defineEmits<{ retry: [] }>();
</script>

<template>
  <div class="state error" role="alert">
    <strong>{{ title || 'Terjadi kesalahan' }}</strong>
    <p>{{ message }}</p>
    <button type="button" class="secondary" @click="$emit('retry')">
      <RefreshCw class="icon-xs" aria-hidden="true" /> Coba lagi
    </button>
  </div>
</template>
