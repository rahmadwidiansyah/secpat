<script setup lang="ts">
import { computed } from 'vue';
import { Menu } from '@lucide/vue';
import { useRoute } from 'vue-router';
import { useSidebar } from '../../composables/useSidebar';
import { sectionForPath } from '../../lib/navigation';

defineProps<{
  title: string;
  subtitle?: string;
}>();

const { mobileOpen, toggleMobileSidebar } = useSidebar();
const route = useRoute();
const section = computed(() => sectionForPath(route?.path ?? ''));
</script>

<template>
  <header class="topbar">
    <div class="topbar-leading">
      <button
        type="button"
        class="secondary mobile-menu-btn"
        :aria-label="mobileOpen ? 'Tutup menu navigasi' : 'Buka menu navigasi'"
        aria-controls="primary-sidebar"
        :aria-expanded="mobileOpen"
        @click="toggleMobileSidebar"
      >
        <Menu class="icon-sm" aria-hidden="true" />
      </button>
      <div class="page-title-block">
        <span class="topbar-eyebrow">{{ section }}</span>
        <h1>{{ title }}</h1>
        <p v-if="subtitle">{{ subtitle }}</p>
      </div>
    </div>
    <div v-if="$slots.actions" class="topbar-actions">
      <slot name="actions" />
    </div>
  </header>
</template>
