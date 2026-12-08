<script setup lang="ts">
import { ref } from 'vue'; import { useRouter } from 'vue-router'; import { useAuthStore } from '../stores/auth';
const auth=useAuthStore(); const router=useRouter(); const username=ref(''); const password=ref(''); const submitting=ref(false); const err=ref<string|null>(null);
async function submit(){ submitting.value=true; err.value=null; try { await auth.login(username.value,password.value); await router.push('/incidents'); } catch { err.value='Login gagal. Periksa username dan password.'; } finally { submitting.value=false; } }
</script>
<template><main class="auth"><h1>Masuk SecPat</h1><p>Supervisor menggunakan sesi Sanctum. Tidak ada token disimpan di localStorage.</p><form @submit.prevent="submit">
<label>Username<input v-model="username" required autocomplete="username" /></label>
<label>Password<input v-model="password" type="password" required autocomplete="current-password" /></label>
<p v-if="err" role="alert" class="error">{{ err }}</p>
<button type="submit" class="primary" :disabled="submitting">{{ submitting ? 'Memproses...' : 'Masuk' }}</button>
</form></main></template>
