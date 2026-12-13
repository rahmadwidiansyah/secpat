<script setup lang="ts">
import { RouterLink } from 'vue-router';
import { ArrowLeft } from '@lucide/vue';
</script>

<template>
  <main class="auth">
    <div class="auth-container">
      <div class="auth-badge" aria-hidden="true">404</div>
      <h1>Halaman tidak ditemukan</h1>
      <p class="auth-subtitle">Rute yang Anda tuju tidak tersedia di dashboard supervisor.</p>
      <div style="margin-top: 20px;">
        <RouterLink to="/overview" class="primary">
          <ArrowLeft class="icon-xs" aria-hidden="true" /> Kembali ke overview
        </RouterLink>
      </div>
    </div>
  </main>
</template>
