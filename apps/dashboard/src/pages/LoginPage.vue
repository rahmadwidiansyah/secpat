<script setup lang="ts">
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import { LogIn } from '@lucide/vue';
import { useAuthStore } from '../stores/auth';

const auth = useAuthStore();
const router = useRouter();
const username = ref('');
const password = ref('');
const submitting = ref(false);
const err = ref<string | null>(null);

async function submit() {
  submitting.value = true;
  err.value = null;
  try {
    await auth.login(username.value, password.value);
    await router.push('/overview');
  } catch {
    err.value = auth.error ?? 'Login gagal. Periksa username dan password.';
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <main class="auth">
    <div class="auth-container">
      <div class="auth-badge" aria-hidden="true">SP</div>
      <h1>Masuk TVRI Security</h1>
      <p class="auth-subtitle">Hanya akun Admin yang dapat mengakses dashboard web. Akun Security menggunakan aplikasi Android. Sesi Sanctum tanpa token di localStorage.</p>
      <form class="login-card" @submit.prevent="submit">
        <label>
          Username atau email
          <input v-model="username" required autocomplete="username" placeholder="Masukkan username atau email" />
        </label>
        <label>
          Password
          <input v-model="password" type="password" required autocomplete="current-password" />
        </label>
        <p v-if="err" role="alert" class="error">{{ err }}</p>
        <button type="submit" class="primary" :disabled="submitting">
          <LogIn class="icon-sm" aria-hidden="true" />
          {{ submitting ? 'Memproses...' : 'Masuk' }}
        </button>
      </form>
    </div>
  </main>
</template>
