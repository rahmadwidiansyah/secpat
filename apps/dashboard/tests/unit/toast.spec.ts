import { beforeEach, describe, expect, it, vi } from 'vitest';
import { nextTick, ref } from 'vue';
import {
  dismissToast,
  pushToast,
  useToasts,
  watchErrorsToast,
  watchMessageToast,
} from '../../src/composables/useToast';

const { toasts } = useToasts();

describe('toast queue', () => {
  beforeEach(() => {
    for (const toast of [...toasts.value]) dismissToast(toast.id);
    vi.useRealTimers();
  });

  it('pushes unique toasts and ignores empty messages', () => {
    pushToast('Gagal menyimpan.', 'error', 0);
    pushToast('   ', 'error', 0);
    pushToast('Jadwal dibuat.', 'success', 0);

    expect(toasts.value.map((toast) => [toast.message, toast.kind])).toEqual([
      ['Gagal menyimpan.', 'error'],
      ['Jadwal dibuat.', 'success'],
    ]);
  });

  it('auto dismisses after the timeout', () => {
    vi.useFakeTimers();
    pushToast('Sementara', 'info', 1000);
    expect(toasts.value).toHaveLength(1);

    vi.advanceTimersByTime(1000);
    expect(toasts.value).toHaveLength(0);
  });

  it('mirrors page notices and validation errors', async () => {
    const message = ref<string | null>(null);
    const isError = ref(false);
    const validation = ref<string[]>([]);
    watchMessageToast(message, isError);
    watchErrorsToast(validation);

    message.value = 'Akun ditambahkan.';
    await nextTick();
    isError.value = true;
    message.value = null;
    await nextTick();
    message.value = 'Gagal menyimpan akun.';
    await nextTick();
    validation.value = ['Nama wajib diisi.'];
    await nextTick();

    expect(toasts.value.map((toast) => [toast.message, toast.kind])).toEqual([
      ['Akun ditambahkan.', 'success'],
      ['Gagal menyimpan akun.', 'error'],
      ['Nama wajib diisi.', 'error'],
    ]);
  });
});
