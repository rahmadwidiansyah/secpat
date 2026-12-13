<script setup lang="ts">
import { computed, ref, watch } from 'vue';
import { RouterView, useRoute, useRouter } from 'vue-router';
import {
  AlertTriangle,
  Building,
  Calendar,
  ChevronDown,
  Compass,
  FileBarChart,
  Layers,
  LayoutDashboard,
  LogOut,
  Map,
  MapPin,
  Moon,
  QrCode,
  Route,
  ScanFace,
  Settings,
  ShieldAlert,
  Sun,
  UserCheck,
} from '@lucide/vue';
import { useAuthStore } from '../stores/auth';
import { useSidebar } from '../composables/useSidebar';

const auth = useAuthStore();
const router = useRouter();
const route = useRoute();
const { mobileOpen, closeMobileSidebar } = useSidebar();
const isDark = ref(document.documentElement.dataset.theme !== 'light');
const configOpen = ref(true);

function toggleTheme() {
  isDark.value = !isDark.value;
  document.documentElement.dataset.theme = isDark.value ? 'dark' : 'light';
  localStorage.setItem('secpat-theme', isDark.value ? 'dark' : 'light');
}

watch(
  () => route.fullPath,
  () => {
    closeMobileSidebar();
  },
);

const initials = computed(() => {
  const name = auth.user?.name?.trim();
  if (!name) return 'SP';
  return name
    .split(/\s+/)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? '')
    .join('');
});

// Config group is active when any config sub-route is active
const configRoutes = [
  '/admin/shifts',
  '/admin/schedules',
  '/admin/assignments',
  '/admin/routes',
  '/admin/checkpoints',
  '/admin/qr-codes',
  '/admin/buildings',
  '/admin/directory',
  '/admin/zones',
  '/admin/guards',
  '/admin/devices',
  '/admin/settings',
];
const isConfigActive = computed(() => configRoutes.some(r => route.path.startsWith(r)));

// Auto-open config group when a config route is active
watch(isConfigActive, (active) => {
  if (active) configOpen.value = true;
}, { immediate: true });

async function doLogout() {
  closeMobileSidebar();
  await auth.logout();
  await router.push('/login');
}
</script>

<template>
  <div class="shell desktop-shell">
    <a class="skip-link" href="#main-content">Lewati ke konten</a>

    <div
      v-if="mobileOpen"
      class="sidebar-backdrop"
      aria-hidden="true"
      @click="closeMobileSidebar"
    />

    <aside class="sidebar" :class="{ 'mobile-open': mobileOpen }" aria-label="Navigasi utama">
      <div class="brand">
        <span class="brand-mark brand-badge" aria-hidden="true">SP</span>
        <div>
          <strong>SecPat</strong>
          <small>Supervisor</small>
        </div>
      </div>

      <nav>
        <!-- Group 1: Operasional harian -->
        <div class="nav-group">
          <span class="nav-label">Operasional</span>
          <RouterLink class="nav-item" data-short="OVR" to="/overview">
            <LayoutDashboard class="icon-sm" aria-hidden="true" /> Overview
          </RouterLink>
          <RouterLink class="nav-item" data-short="MAP" to="/map">
            <Map class="icon-sm" aria-hidden="true" /> Peta
          </RouterLink>
          <RouterLink class="nav-item" data-short="INS" to="/incidents">
            <AlertTriangle class="icon-sm" aria-hidden="true" /> Insiden
          </RouterLink>
          <RouterLink class="nav-item" data-short="PTR" to="/admin/patrol">
            <Route class="icon-sm" aria-hidden="true" /> Patroli
          </RouterLink>
          <RouterLink class="nav-item" data-short="DTY" to="/admin/duty">
            <UserCheck class="icon-sm" aria-hidden="true" /> Satpam duty
          </RouterLink>
        </div>

        <!-- Group 2: Konfigurasi — collapsible -->
        <div class="nav-group">
          <button
            type="button"
            class="nav-label nav-label-toggle"
            :aria-expanded="configOpen"
            @click="configOpen = !configOpen"
          >
            Konfigurasi
            <ChevronDown
              class="icon-xs nav-chevron"
              :style="{ transform: configOpen ? 'rotate(180deg)' : 'rotate(0deg)', transition: 'transform 0.2s' }"
              aria-hidden="true"
            />
          </button>

          <template v-if="configOpen">
            <!-- Jadwal & penugasan -->
            <RouterLink class="nav-item" data-short="SHF" to="/admin/shifts">
              <Compass class="icon-sm" aria-hidden="true" /> Shift
            </RouterLink>
            <RouterLink class="nav-item nav-item-sub" data-short="JAD" to="/admin/schedules">
              <Calendar class="icon-sm" aria-hidden="true" /> Jadwal
            </RouterLink>
            <RouterLink class="nav-item nav-item-sub" data-short="PNF" to="/admin/assignments">
              <UserCheck class="icon-sm" aria-hidden="true" /> Penugasan
            </RouterLink>

            <!-- Rute & titik -->
            <RouterLink class="nav-item" data-short="RUT" to="/admin/routes">
              <Route class="icon-sm" aria-hidden="true" /> Rute &amp; checkpoint
            </RouterLink>
            <RouterLink class="nav-item nav-item-sub" data-short="CHK" to="/admin/checkpoints">
              <MapPin class="icon-sm" aria-hidden="true" /> Checkpoint
            </RouterLink>
            <RouterLink class="nav-item nav-item-sub" data-short="QR" to="/admin/qr-codes">
              <QrCode class="icon-sm" aria-hidden="true" /> QR code
            </RouterLink>

            <!-- Lokasi -->
            <RouterLink class="nav-item" data-short="GED" to="/admin/buildings">
              <Map class="icon-sm" aria-hidden="true" /> Lokasi &amp; gedung
            </RouterLink>
            <RouterLink class="nav-item nav-item-sub" data-short="DIR" to="/admin/directory">
              <Building class="icon-sm" aria-hidden="true" /> Direktori
            </RouterLink>
            <RouterLink class="nav-item nav-item-sub" data-short="ZON" to="/admin/zones">
              <Layers class="icon-sm" aria-hidden="true" /> Zona
            </RouterLink>

            <!-- SDM & perangkat -->
            <RouterLink class="nav-item" data-short="SPD" to="/admin/guards">
              <UserCheck class="icon-sm" aria-hidden="true" /> Satpam &amp; perangkat
            </RouterLink>

            <RouterLink class="nav-item nav-item-sub" data-short="SET" to="/admin/settings">
              <Settings class="icon-sm" aria-hidden="true" /> Pengaturan
            </RouterLink>
          </template>
        </div>

        <!-- Group 3: Laporan & audit -->
        <div class="nav-group">
          <span class="nav-label">Laporan &amp; audit</span>
          <RouterLink class="nav-item" data-short="WJK" to="/admin/face-verifications">
            <ScanFace class="icon-sm" aria-hidden="true" /> Review wajah
          </RouterLink>
          <RouterLink class="nav-item" data-short="LAP" to="/admin/reports">
            <FileBarChart class="icon-sm" aria-hidden="true" /> Laporan
          </RouterLink>
          <RouterLink class="nav-item" data-short="AUD" to="/admin/audit-logs">
            <ShieldAlert class="icon-sm" aria-hidden="true" /> Audit log
          </RouterLink>
        </div>
      </nav>

      <div class="sidebar-footer">
        <button
          type="button"
          class="theme-mini-row"
          role="switch"
          :aria-checked="isDark"
          @click="toggleTheme"
        >
          <span class="theme-label">
            <Moon v-if="isDark" class="icon-xs" aria-hidden="true" />
            <Sun v-else class="icon-xs" aria-hidden="true" />
            {{ isDark ? 'Mode Gelap' : 'Mode Terang' }}
          </span>
          <span class="switch-pill"><span class="switch-dot" /></span>
        </button>

        <div class="user-chip">
          <span class="avatar" aria-hidden="true">{{ initials }}</span>
          <div>
            <strong>{{ auth.user?.name ?? 'Supervisor' }}</strong>
            <small>{{ auth.user?.username ?? 'Sesi aktif' }}</small>
          </div>
        </div>

        <button type="button" class="logout" @click="doLogout">
          <LogOut class="icon-xs" aria-hidden="true" /> Keluar
        </button>
      </div>
    </aside>

    <div id="main-content" class="content main-area">
      <RouterView />
    </div>
  </div>
</template>

<style scoped>
.nav-label-toggle {
  display: flex;
  align-items: center;
  justify-content: space-between;
  width: 100%;
  background: none;
  border: none;
  padding: 0;
  cursor: pointer;
  font: inherit;
  color: inherit;
}

.nav-item-sub {
  padding-left: 2rem;
}
</style>
