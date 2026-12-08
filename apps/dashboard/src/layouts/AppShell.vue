<script setup lang="ts">
import { useAuthStore } from '../stores/auth';
import { useRouter } from 'vue-router';
const auth = useAuthStore();
const router = useRouter();
async function doLogout(){ await auth.logout(); await router.push('/login'); }
</script>
<template>
  <div class="shell">
    <aside class="sidebar" aria-label="Navigasi utama">
      <div class="brand"><span class="brand-mark">SP</span><div><strong>SecPat</strong><small>Supervisor</small></div></div>
      <nav>
        <RouterLink class="nav-item" to="/incidents">Insiden</RouterLink>
        <RouterLink class="nav-item" to="/admin/patrol">Patroli</RouterLink>
        <RouterLink class="nav-item" to="/admin/duty">Satpam duty</RouterLink>
        <RouterLink class="nav-item" to="/admin/guards">Satpam</RouterLink>
        <RouterLink class="nav-item" to="/admin/devices">Perangkat</RouterLink>
        <RouterLink class="nav-item" to="/admin/buildings">Gedung</RouterLink>
        <RouterLink class="nav-item" to="/admin/zones">Zona</RouterLink>
        <RouterLink class="nav-item" to="/admin/checkpoints">Checkpoint</RouterLink>
        <RouterLink class="nav-item" to="/admin/qr-codes">QR</RouterLink>
        <RouterLink class="nav-item" to="/admin/routes">Rute</RouterLink>
        <RouterLink class="nav-item" to="/admin/shifts">Shift</RouterLink>
        <RouterLink class="nav-item" to="/admin/schedules">Jadwal</RouterLink>
        <RouterLink class="nav-item" to="/admin/assignments">Penugasan</RouterLink>
        <RouterLink class="nav-item" to="/admin/face-verifications">Review wajah</RouterLink>
        <RouterLink class="nav-item" to="/admin/audit-logs">Audit</RouterLink>
      </nav>
      <button type="button" class="secondary logout" @click="doLogout">Keluar</button>
    </aside>
    <main><slot /></main>
  </div>
</template>
