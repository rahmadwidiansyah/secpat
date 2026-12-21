import { ref, watch, type Ref } from 'vue';

export type ToastKind = 'error' | 'success' | 'info';
export type Toast = { id: number; message: string; kind: ToastKind };

const toasts = ref<Toast[]>([]);
const timers = new Map<number, ReturnType<typeof setTimeout>>();
let nextId = 1;

export function pushToast(message: string | null | undefined, kind: ToastKind = 'info', timeoutMs?: number): void {
  const text = String(message ?? '').trim();
  if (!text) return;
  const id = nextId++;
  toasts.value = [...toasts.value, { id, message: text, kind }];
  const timeout = timeoutMs ?? (kind === 'error' ? 9000 : 5000);
  if (timeout > 0) {
    timers.set(id, setTimeout(() => dismissToast(id), timeout));
  }
}

export function dismissToast(id: number): void {
  const timer = timers.get(id);
  if (timer) {
    clearTimeout(timer);
    timers.delete(id);
  }
  toasts.value = toasts.value.filter((toast) => toast.id !== id);
}

export function useToasts() {
  return { toasts, pushToast, dismissToast };
}

/**
 * Mirrors a page's inline notice into the global toast stack, so save errors
 * stay visible above an open modal instead of hiding behind its overlay.
 */
export function watchMessageToast(
  message: Ref<string | null | undefined>,
  isError: Ref<boolean> | boolean,
): void {
  watch(message, (value) => {
    if (!value) return;
    const error = typeof isError === 'boolean' ? isError : isError.value;
    pushToast(value, error ? 'error' : 'success');
  });
}

/** Mirrors validation messages (string[]) into the toast stack as one error. */
export function watchErrorsToast(errors: Ref<string[]>): void {
  watch(
    errors,
    (list) => {
      if (list.length) pushToast(list.join(' '), 'error');
    },
    { deep: true },
  );
}
