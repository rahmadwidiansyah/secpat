<script setup lang="ts">
import { Menu } from '@lucide/vue';
import { useSidebar } from '../../composables/useSidebar';

defineProps<{
  title: string;
  subtitle?: string;
}>();

const { toggleMobileSidebar } = useSidebar();
</script>

<template>
  <header class="topbar">
    <div class="topbar-leading">
      <button
        type="button"
        class="secondary mobile-menu-btn"
        aria-label="Buka menu navigasi"
        @click="toggleMobileSidebar"
      >
        <Menu class="icon-sm" aria-hidden="true" />
      </button>
      <div class="page-title-block">
        <h1>{{ title }}</h1>
        <p v-if="subtitle">{{ subtitle }}</p>
      </div>
    </div>
    <div v-if="$slots.actions" class="topbar-actions">
      <slot name="actions" />
    </div>
  </header>
</template>
