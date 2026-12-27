<script setup lang="ts">
import { nextTick, onBeforeUnmount, ref, watch } from 'vue';
import { X } from '@lucide/vue';

const props = withDefaults(defineProps<{
  open: boolean;
  title: string;
  subtitle?: string;
  size?: 'sm' | 'md' | 'lg';
}>(), {
  size: 'md',
});

const emit = defineEmits<{
  'update:open': [boolean];
  close: [];
}>();

const dialogRef = ref<HTMLElement | null>(null);
const closeBtnRef = ref<HTMLButtonElement | null>(null);
let previouslyFocused: HTMLElement | null = null;
let previousBodyOverflow = '';

function requestClose() {
  emit('update:open', false);
  emit('close');
}

function focusables(): HTMLElement[] {
  if (!dialogRef.value) return [];
  return Array.from(
    dialogRef.value.querySelectorAll<HTMLElement>(
      'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])',
    ),
  ).filter((el) => !el.hasAttribute('disabled'));
}

function onKeydown(e: KeyboardEvent) {
  if (e.key === 'Escape') {
    e.preventDefault();
    requestClose();
    return;
  }
  if (e.key !== 'Tab') return;
  const items = focusables();
  if (!items.length) return;
  const first = items[0];
  const last = items[items.length - 1];
  const active = document.activeElement as HTMLElement;
  if (e.shiftKey && active === first) {
    e.preventDefault();
    last.focus();
  } else if (!e.shiftKey && active === last) {
    e.preventDefault();
    first.focus();
  }
}

watch(
  () => props.open,
  async (isOpen) => {
    if (typeof document === 'undefined') return;
    if (isOpen) {
      previouslyFocused = (document.activeElement as HTMLElement) ?? null;
      previousBodyOverflow = document.body.style.overflow;
      document.body.style.overflow = 'hidden';
      await nextTick();
      const firstInput = dialogRef.value?.querySelector<HTMLElement>(
        'input:not([disabled]), select:not([disabled]), textarea:not([disabled])',
      );
      (firstInput ?? closeBtnRef.value)?.focus();
    } else {
      document.body.style.overflow = previousBodyOverflow;
      previouslyFocused?.focus?.();
      previouslyFocused = null;
    }
  },
  { immediate: true },
);

onBeforeUnmount(() => {
  document.body.style.overflow = previousBodyOverflow;
  previouslyFocused = null;
});
</script>

<template>
  <Teleport to="body">
    <div v-if="open" class="modal-overlay open" @click.self="requestClose" @keydown="onKeydown">
      <div
        ref="dialogRef"
        class="modal-box"
        :class="{ 'modal-box-sm': size === 'sm', 'modal-box-lg': size === 'lg' }"
        role="dialog"
        aria-modal="true"
        aria-labelledby="modal-dialog-title"
        aria-describedby="modal-dialog-subtitle"
      >
        <div class="modal-header">
          <div>
            <h2 id="modal-dialog-title">{{ title }}</h2>
            <p v-if="subtitle" id="modal-dialog-subtitle" class="modal-subtitle">{{ subtitle }}</p>
          </div>
          <button
            ref="closeBtnRef"
            type="button"
            class="secondary modal-close-btn"
            aria-label="Tutup"
            @click="requestClose"
          >
            <X class="icon-sm" aria-hidden="true" />
          </button>
        </div>
        <div class="modal-body">
          <slot />
        </div>
      </div>
    </div>
  </Teleport>
</template>
