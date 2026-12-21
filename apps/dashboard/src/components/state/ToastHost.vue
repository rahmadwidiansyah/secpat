<script setup lang="ts">
import { AlertTriangle, CheckCircle2, Info, X } from '@lucide/vue';
import { dismissToast, useToasts } from '../../composables/useToast';

const { toasts } = useToasts();
</script>

<template>
  <Teleport to="body">
    <div class="toast-stack" aria-live="polite">
      <div
        v-for="toast in toasts"
        :key="toast.id"
        :class="['toast', `toast-${toast.kind}`]"
        :role="toast.kind === 'error' ? 'alert' : 'status'"
      >
        <AlertTriangle v-if="toast.kind === 'error'" class="toast-icon" aria-hidden="true" />
        <CheckCircle2 v-else-if="toast.kind === 'success'" class="toast-icon" aria-hidden="true" />
        <Info v-else class="toast-icon" aria-hidden="true" />
        <span class="toast-message">{{ toast.message }}</span>
        <button type="button" class="toast-close" aria-label="Tutup notifikasi" @click="dismissToast(toast.id)">
          <X class="icon-xs" aria-hidden="true" />
        </button>
      </div>
    </div>
  </Teleport>
</template>

<style scoped>
.toast-stack {
  position: fixed;
  top: 16px;
  left: 50%;
  transform: translateX(-50%);
  z-index: 200;
  display: grid;
  gap: 8px;
  width: min(560px, calc(100vw - 32px));
  pointer-events: none;
}
.toast {
  display: flex;
  align-items: flex-start;
  gap: 10px;
  padding: 12px 14px;
  border-radius: var(--radius-sm);
  border: 1px solid var(--glass-border-strong);
  background: var(--glass-modal);
  backdrop-filter: blur(28px) saturate(180%);
  -webkit-backdrop-filter: blur(28px) saturate(180%);
  box-shadow: var(--glass-shadow-modal);
  color: var(--text-primary);
  font-size: 13px;
  pointer-events: auto;
  animation: toast-in 160ms ease-out;
}
.toast-error {
  background: var(--sem-red-bg);
  border-color: var(--sem-red-border);
  color: var(--sem-red);
}
.toast-success {
  background: var(--sem-green-bg);
  border-color: var(--sem-green-border);
  color: var(--sem-green);
}
.toast-info {
  background: var(--sem-amber-bg);
  border-color: var(--sem-amber-border);
  color: var(--sem-amber);
}
.toast-icon {
  flex: 0 0 auto;
  width: 16px;
  height: 16px;
  margin-top: 1px;
}
.toast-message {
  flex: 1;
  min-width: 0;
  overflow-wrap: anywhere;
  color: var(--text-primary);
}
.toast-close {
  flex: 0 0 auto;
  display: inline-grid;
  place-items: center;
  min-height: 24px;
  min-width: 24px;
  padding: 0;
  border: 0;
  border-radius: var(--radius-xs);
  background: transparent;
  color: inherit;
  opacity: 0.7;
}
.toast-close:hover {
  opacity: 1;
  background: var(--glass-hover);
}
@keyframes toast-in {
  from {
    opacity: 0;
    transform: translateY(-6px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}
@media (prefers-reduced-motion: reduce) {
  .toast {
    animation: none;
  }
}
</style>
