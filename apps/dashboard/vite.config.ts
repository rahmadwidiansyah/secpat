import { defineConfig } from 'vite';
import vue from '@vitejs/plugin-vue';

export default defineConfig({
  plugins: [vue()],
  server: {
    port: 5173,
    // Same-origin API during local development so Sanctum session cookies work.
    proxy: {
      '/api': { target: 'https://secpat.widify.cyou', changeOrigin: true, secure: true },
      '/sanctum': { target: 'https://secpat.widify.cyou', changeOrigin: true, secure: true },
      '/storage': { target: 'https://secpat.widify.cyou', changeOrigin: true, secure: true },
    },
  },
});
