import { defineStore } from 'pinia';
import { ref, computed } from 'vue';
import { sessionLogin, logout as apiLogout, me } from '../api/auth';
import type { User } from '../types/api';

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null);
  const loading = ref(false);
  const error = ref<string | null>(null);

  const isAuthenticated = computed(() => user.value !== null);
  const isSupervisor = computed(() => user.value?.role === 'supervisor');

  async function fetchMe() {
    try {
      user.value = await me();
    } catch {
      user.value = null;
    }
  }

  async function login(username: string, password: string) {
    loading.value = true; error.value = null;
    try {
      user.value = await sessionLogin(username, password);
      // verify session + role
      await fetchMe();
    } catch (e) {
      user.value = null;
      error.value = (e as { response?: { data?: { message?: string } } })?.response?.data?.message ?? 'Login gagal';
      throw e;
    } finally { loading.value = false; }
  }

  async function logout() {
    try { await apiLogout(); } finally { user.value = null; }
  }

  return { user, loading, error, isAuthenticated, isSupervisor, fetchMe, login, logout };
});
