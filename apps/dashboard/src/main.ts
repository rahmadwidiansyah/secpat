import { createApp } from 'vue';
import { createPinia } from 'pinia';
import { VueQueryPlugin } from '@tanstack/vue-query';
import App from './App.vue';
import { router } from './router';
import './styles.css';

const savedTheme = localStorage.getItem('secpat-theme');
document.documentElement.dataset.theme = savedTheme === 'light' ? 'light' : 'dark';

createApp(App).use(createPinia()).use(VueQueryPlugin).use(router).mount('#app');
