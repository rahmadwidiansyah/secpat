<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue';

const props = withDefaults(defineProps<{
  label?: string;
  delay?: number;
  rows?: number;
}>(), {
  label: 'Memuat...',
  delay: 180,
  rows: 3,
});

const visible = ref(props.delay <= 0);
let timer: ReturnType<typeof setTimeout> | undefined;

onMounted(() => {
  if (visible.value) return;
  timer = setTimeout(() => {
    visible.value = true;
  }, props.delay);
});

onBeforeUnmount(() => {
  if (timer) clearTimeout(timer);
});
</script>

<template>
  <div
    v-if="visible"
    class="state loading-state"
    role="status"
    aria-busy="true"
    aria-live="polite"
  >
    <span class="sr-only">{{ label }}</span>
    <div class="loading-skeleton" aria-hidden="true">
      <div v-for="row in rows" :key="row" class="loading-row">
        <span class="loading-bar title" />
        <span class="loading-bar meta" />
      </div>
    </div>
  </div>
</template>
