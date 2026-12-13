<script setup lang="ts">
defineProps<{ title: string; message?: string }>();
</script>

<template>
  <div class="state empty-dashed-box">
    <strong>{{ title }}</strong>
    <p v-if="message">{{ message }}</p>
    <slot />
  </div>
</template>
