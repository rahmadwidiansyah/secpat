<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { Download } from '@lucide/vue';
import {
  FALLBACK_APK_RELEASE,
  fetchLatestApkReleaseCached,
  type ApkRelease,
} from '../../lib/apkRelease';

withDefaults(defineProps<{ compact?: boolean }>(), { compact: false });

const release = ref<ApkRelease>(FALLBACK_APK_RELEASE);

onMounted(async () => {
  release.value = await fetchLatestApkReleaseCached();
});
</script>

<template>
  <a
    class="apk-download"
    :class="{ compact }"
    :href="release.url"
    target="_blank"
    rel="noopener noreferrer"
    :title="`Unduh APK Android terbaru ${release.tag}`"
  >
    <Download class="icon-xs" aria-hidden="true" />
    <span class="apk-label">Unduh APK<span v-if="!compact"> Android terbaru</span></span>
    <span class="apk-tag mono">{{ release.tag }}</span>
  </a>
</template>

<style scoped>
.apk-download {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 9px 12px;
  min-height: 44px;
  max-width: 100%;
  border-radius: var(--radius-sm);
  border: 1px solid var(--glass-border-color);
  background: var(--glass-input);
  color: var(--text-primary);
  font-size: 12.5px;
  font-weight: 600;
  text-decoration: none;
  transition: background-color var(--dur-fast) ease;
}
.apk-download:hover {
  background: var(--glass-hover);
  text-decoration: none;
}
.apk-download.compact {
  width: 100%;
  justify-content: center;
  min-height: 38px;
  padding: 7px 8px;
  gap: 6px;
  font-size: 12px;
}
.apk-label {
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.apk-tag {
  flex-shrink: 0;
  font-size: 10.5px;
  color: var(--text-muted);
}
</style>
