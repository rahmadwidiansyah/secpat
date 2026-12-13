<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { useRouter } from 'vue-router';
import { ShieldCheck } from '@lucide/vue';
import { setupStatus, setupSupervisor } from '../api/auth';

const router = useRouter();
const name = ref('');
const username = ref('');
const email = ref('');
const phone = ref('');
const password = ref('');
const password_confirmation = ref('');
const submitting = ref(false);
const err = ref<string | null>(null);
const done = ref(false);

onMounted(async () => {
  try {
    const s = await setupStatus();
    if (!s.requires_setup) {
      await router.push('/login');
    }
  } catch {}
});

async function submit() {
  submitting.value = true;
  err.value = null;
  if (password.value !== password_confirmation.value) {
    err.value = 'Konfirmasi password tidak sama.';
    submitting.value = false;
    return;
  }
  try {
    await setupSupervisor({
      name: name.value,
      username: username.value,
      email: email.value || undefined,
      phone: phone.value || undefined,
      password: password.value,
      password_confirmation: password_confirmation.value,
    });
    done.value = true;
    await router.push('/login');
  } catch {
    err.value = 'Setup gagal. Periksa isian atau setup sudah selesai.';
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <main class="auth">
    <div class="auth-container">
      <div class="auth-badge" aria-hidden="true">SP</div>
      <h1>Setup supervisor pertama</h1>
      <p class="auth-subtitle">Sekali saja. Tidak ada token disimpan di localStorage.</p>
      <form class="login-card" @submit.prevent="submit">
        <label>Nama<input v-model="name" required maxlength="150" /></label>
        <label>Username<input v-model="username" required maxlength="80" /></label>
        <label>Email<input v-model="email" type="email" /></label>
        <label>Telepon<input v-model="phone" maxlength="30" /></label>
        <label>Password<input v-model="password" type="password" required minlength="8" autocomplete="new-password" /></label>
        <label>Konfirmasi password<input v-model="password_confirmation" type="password" required autocomplete="new-password" /></label>
        <p v-if="err" role="alert" class="error">{{ err }}</p>
        <p v-if="done" role="status" class="notice success">Setup selesai.</p>
        <button type="submit" class="primary" :disabled="submitting">
          <ShieldCheck class="icon-sm" aria-hidden="true" />
          {{ submitting ? 'Memproses...' : 'Buat supervisor' }}
        </button>
      </form>
    </div>
  </main>
</template>
