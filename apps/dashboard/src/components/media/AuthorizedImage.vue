<script setup lang="ts">
import { onBeforeUnmount, ref, watch } from 'vue';
import { api, apiPathFromDownloadPath } from '../../api/client';

const props = defineProps<{ path?: string | null; alt?: string }>();

const url = ref<string | null>(null);
const failed = ref(false);
let current: string | null = null;
let objectUrl: string | null = null;

// Endpoint bukti butuh Bearer token, yang tidak dikirim tag <img>; karena itu
// berkas diambil lewat axios lalu ditampilkan sebagai blob URL.
watch(
  () => props.path,
  async (path) => {
    failed.value = false;
    current = path ?? null;
    if (objectUrl) {
      URL.revokeObjectURL(objectUrl);
      objectUrl = null;
    }
    url.value = null;
    if (!path) return;

    try {
      const { data } = await api.get(apiPathFromDownloadPath(path), { responseType: 'blob' });
      const next = URL.createObjectURL(data as Blob);
      if (current !== path) {
        URL.revokeObjectURL(next);
        return;
      }
      objectUrl = next;
      url.value = next;
    } catch {
      if (current === path) failed.value = true;
    }
  },
  { immediate: true },
);

onBeforeUnmount(() => {
  if (objectUrl) URL.revokeObjectURL(objectUrl);
});
</script>

<template>
  <img v-if="url" :src="url" :alt="alt" loading="lazy" />
  <span v-else class="media-fallback">
    {{ failed ? 'Gagal memuat media' : 'Memuat media…' }}
  </span>
</template>

<style scoped>
.media-fallback {
  display: flex;
  align-items: center;
  justify-content: center;
  min-height: 80px;
  height: 100%;
  color: var(--text-muted);
  font-size: 12px;
}
</style>
