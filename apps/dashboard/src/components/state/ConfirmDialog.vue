<script setup lang="ts">
import { ref, watch, onMounted, onBeforeUnmount, nextTick } from 'vue';
import { AlertTriangle, X } from '@lucide/vue';

const props = defineProps<{ open: boolean; title: string; message: string; confirmLabel?: string; danger?: boolean; confirmDisabled?: boolean }>();
const emit = defineEmits<{ 'update:open': [boolean]; confirm: [] }>();
const dialogRef = ref<HTMLElement|null>(null);
const confirmRef = ref<HTMLButtonElement|null>(null);
let previouslyFocused: HTMLElement|null = null;
let previousBodyOverflow = '';
function cancel(){ emit('update:open', false); }
function confirm(){ emit('confirm'); emit('update:open', false); }
function focusables(): HTMLElement[] { return dialogRef.value ? Array.from(dialogRef.value.querySelectorAll<HTMLElement>('button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])')).filter(el => !el.hasAttribute('disabled')) : []; }
function onKeydown(e: KeyboardEvent){
  if(e.key==='Escape'){ e.preventDefault(); cancel(); return; }
  if(e.key!=='Tab') return;
  const items = focusables(); if(!items.length) return;
  const first=items[0]; const last=items[items.length-1]; const active=document.activeElement as HTMLElement;
  if(e.shiftKey && active===first){ e.preventDefault(); last.focus(); }
  else if(!e.shiftKey && active===last){ e.preventDefault(); first.focus(); }
}
watch(()=>props.open, async (open)=>{
  if(typeof document==='undefined') return;
  if(open){ previouslyFocused=(document.activeElement as HTMLElement) ?? null; previousBodyOverflow=document.body.style.overflow; document.body.style.overflow='hidden'; await nextTick(); confirmRef.value?.focus(); }
  else { document.body.style.overflow=previousBodyOverflow; previouslyFocused?.focus?.(); previouslyFocused=null; }
}, { immediate: true });
onMounted(()=>{}); onBeforeUnmount(()=>{ document.body.style.overflow=previousBodyOverflow; previouslyFocused=null; });
</script>
<template>
  <div v-if="open" class="dialog-backdrop modal-overlay open" @click.self="cancel" @keydown="onKeydown">
    <div ref="dialogRef" class="dialog modal-box modal-box-sm" role="dialog" aria-modal="true" aria-labelledby="confirm-dialog-title" aria-describedby="confirm-dialog-message">
      <div class="modal-header">
        <div class="dialog-title-row">
          <span class="dialog-icon" :class="{ danger }" aria-hidden="true">
            <AlertTriangle class="icon-sm" />
          </span>
          <h2 id="confirm-dialog-title">{{ title }}</h2>
        </div>
        <button type="button" class="secondary modal-close-btn" aria-label="Tutup" @click="cancel">
          <X class="icon-sm" aria-hidden="true" />
        </button>
      </div>
      <p id="confirm-dialog-message" class="dialog-message">{{ message }}</p>
      <div class="dialog-slot"><slot /></div>
      <p class="notice" :class="{ error: danger }">
        <strong>Tindakan ini tercatat di audit log.</strong>
        <span>Konfirmasi eksplisit. Batalkan kalau ragu.</span>
      </p>
      <div class="actions">
        <button type="button" class="secondary" @click="cancel">Batal</button>
        <button ref="confirmRef" type="button" :class="danger ? 'danger' : 'primary'" :disabled="confirmDisabled" @click="confirm">{{ confirmLabel || 'Konfirmasi' }}</button>
      </div>
    </div>
  </div>
</template>
