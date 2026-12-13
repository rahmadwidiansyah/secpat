<script setup lang="ts">
import { Loader2 } from '@lucide/vue';
</script>

<template>
  <div class="state loading-state" role="status">
    <Loader2 class="icon-md spin-anim" aria-hidden="true" />
    <p>Memuat...</p>
  </div>
</template>
