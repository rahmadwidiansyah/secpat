<script setup lang="ts">
import { ref, watch, onMounted, onBeforeUnmount, nextTick } from 'vue';
const props = defineProps<{ open: boolean; title: string; message: string; confirmLabel?: string; danger?: boolean }>();
const emit = defineEmits<{ 'update:open': [boolean]; confirm: [] }>();
const dialogRef = ref<HTMLElement|null>(null);
const confirmRef = ref<HTMLButtonElement|null>(null);
let previouslyFocused: HTMLElement|null = null;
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
  if(open){ previouslyFocused=(document.activeElement as HTMLElement) ?? null; await nextTick(); confirmRef.value?.focus(); }
  else { previouslyFocused?.focus?.(); previouslyFocused=null; }
}, { immediate: true });
onMounted(()=>{}); onBeforeUnmount(()=>{ previouslyFocused=null; });
</script>
<template>
  <div v-if="open" class="dialog-backdrop" @click.self="cancel" @keydown="onKeydown">
    <div ref="dialogRef" class="dialog" role="dialog" aria-modal="true" :aria-label="title">
      <h2>{{ title }}</h2><p>{{ message }}</p>
      <p class="notice"><strong>Tindakan ini tercatat di audit log.</strong><span>Konfirmasi eksplisit. Batalkan kalau ragu.</span></p>
      <div class="actions">
        <button type="button" class="secondary" @click="cancel">Batal</button>
        <button ref="confirmRef" type="button" :class="danger ? 'danger' : 'primary'" @click="confirm">{{ confirmLabel || 'Konfirmasi' }}</button>
      </div>
    </div>
  </div>
</template>
