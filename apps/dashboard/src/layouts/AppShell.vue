<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue';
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
  Smartphone,
  UserCheck,
} from '@lucide/vue';
import { useAuthStore } from '../stores/auth';
import { useSidebar } from '../composables/useSidebar';
import { NAV_SECTIONS } from '../lib/navigation';
import ApkDownloadLink from '../components/layout/ApkDownloadLink.vue';

const auth = useAuthStore();
const router = useRouter();
const route = useRoute();
const { mobileOpen, closeMobileSidebar } = useSidebar();
const sidebarRef = ref<HTMLElement | null>(null);
const isDark = ref(document.documentElement.dataset.theme !== 'light');
const configOpen = ref(false);
let previousBodyOverflow = '';
let bodyScrollLocked = false;

function toggleTheme() {
  isDark.value = !isDark.value;
  document.documentElement.dataset.theme = isDark.value ? 'dark' : 'light';
  localStorage.setItem('secpat-theme', isDark.value ? 'dark' : 'light');
}

function focusMenuTrigger() {
  document.querySelector<HTMLButtonElement>('[aria-controls="primary-sidebar"]')?.focus();
}

function handleDocumentKeydown(event: KeyboardEvent) {
  if (!mobileOpen.value || !window.matchMedia('(max-width: 960px)').matches) return;

  if (event.key === 'Escape') {
    event.preventDefault();
    closeMobileSidebar();
    return;
  }

  if (event.key !== 'Tab') return;

  const focusable = sidebarRef.value?.querySelectorAll<HTMLElement>('a[href], button:not([disabled])');
  if (!focusable?.length) return;

  const first = focusable[0];
  const last = focusable[focusable.length - 1];
  if (event.shiftKey && document.activeElement === first) {
    event.preventDefault();
    last.focus();
  } else if (!event.shiftKey && document.activeElement === last) {
    event.preventDefault();
    first.focus();
  }
}

function handleDesktopViewportChange(event: MediaQueryListEvent) {
  if (event.matches) closeMobileSidebar();
}

const desktopViewport = window.matchMedia('(min-width: 961px)');

onMounted(() => {
  document.addEventListener('keydown', handleDocumentKeydown);
  desktopViewport.addEventListener('change', handleDesktopViewportChange);
});
onBeforeUnmount(() => {
  document.removeEventListener('keydown', handleDocumentKeydown);
  desktopViewport.removeEventListener('change', handleDesktopViewportChange);
  if (bodyScrollLocked) {
    document.body.style.overflow = previousBodyOverflow;
  }
});

watch(mobileOpen, (isOpen) => {
  const isMobile = window.matchMedia('(max-width: 960px)').matches;
  if (isOpen && isMobile) {
    previousBodyOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    bodyScrollLocked = true;
    nextTick(() => sidebarRef.value?.querySelector<HTMLElement>('a[href], button:not([disabled])')?.focus());
  } else {
    if (bodyScrollLocked) {
      document.body.style.overflow = previousBodyOverflow;
      bodyScrollLocked = false;
    }
    if (isMobile && sidebarRef.value?.contains(document.activeElement)) nextTick(focusMenuTrigger);
  }
});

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
const configRoutes = NAV_SECTIONS.find((section) => section.label === 'Konfigurasi')?.paths ?? [];
const isConfigActive = computed(() => configRoutes.some(r => route.path.startsWith(r)));

// Auto-open config group when a config route is active
watch(isConfigActive, (active) => {
  if (active) configOpen.value = true;
}, { immediate: true });

// Keep the active item visible while the long configuration list is open.
watch(
  [() => route.fullPath, configOpen],
  async () => {
    await nextTick();
    sidebarRef.value
      ?.querySelector<HTMLElement>('.nav-item.router-link-active')
      ?.scrollIntoView({ block: 'nearest' });
  },
  { immediate: true },
);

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

    <aside
      id="primary-sidebar"
      ref="sidebarRef"
      class="sidebar"
      :class="{ 'mobile-open': mobileOpen }"
      tabindex="-1"
      aria-label="Navigasi utama"
    >
      <div class="brand">
        <span class="brand-mark brand-badge" aria-hidden="true">SP</span>
        <div>
          <strong>TVRI Security</strong>
          <small>Admin</small>
        </div>
      </div>

      <nav aria-label="Navigasi dashboard">
        <!-- Group 1: Operasional harian -->
        <div class="nav-group">
          <span class="nav-label">Operasional</span>
          <RouterLink class="nav-item" data-short="OVR" to="/overview">
            <LayoutDashboard class="icon-sm" aria-hidden="true" /> Beranda
          </RouterLink>
          <RouterLink class="nav-item" data-short="MAP" to="/map">
            <Map class="icon-sm" aria-hidden="true" /> Peta lokasi & gedung
          </RouterLink>
          <RouterLink class="nav-item" data-short="INS" to="/incidents">
            <AlertTriangle class="icon-sm" aria-hidden="true" /> Insiden
          </RouterLink>
          <RouterLink class="nav-item" data-short="PTR" to="/admin/patrol">
            <Route class="icon-sm" aria-hidden="true" /> Patroli
          </RouterLink>
          <RouterLink class="nav-item" data-short="DTY" to="/admin/duty">
            <UserCheck class="icon-sm" aria-hidden="true" /> Personel & Tugas
          </RouterLink>
        </div>

        <!-- Group 2: Konfigurasi — collapsible -->
        <div class="nav-group">
          <button
            type="button"
            class="nav-label nav-label-toggle"
            :class="{ 'is-active': isConfigActive }"
            :aria-expanded="configOpen"
            aria-controls="config-nav"
            @click="configOpen = !configOpen"
          >
            <span>Konfigurasi</span>
            <ChevronDown
              class="icon-xs nav-chevron"
              :class="{ 'is-open': configOpen }"
              aria-hidden="true"
            />
          </button>

          <div v-show="configOpen" id="config-nav" class="nav-config">
            <div class="nav-subgroup">
              <span class="nav-sublabel">Jadwal &amp; penugasan</span>
              <div class="nav-sublist">
                <RouterLink class="nav-item" data-short="SHF" to="/admin/shifts">
                  <Compass class="icon-sm" aria-hidden="true" /> Shift
                </RouterLink>
                <RouterLink class="nav-item" data-short="JAD" to="/admin/schedules">
                  <Calendar class="icon-sm" aria-hidden="true" /> Jadwal
                </RouterLink>
              </div>
            </div>

            <div class="nav-subgroup">
              <span class="nav-sublabel">Rute &amp; titik</span>
              <div class="nav-sublist">
                <RouterLink class="nav-item" data-short="RUT" to="/admin/routes">
                  <Route class="icon-sm" aria-hidden="true" /> Rute
                </RouterLink>
                <RouterLink class="nav-item" data-short="CHK" to="/admin/checkpoints">
                  <MapPin class="icon-sm" aria-hidden="true" /> Checkpoint
                </RouterLink>
                <RouterLink class="nav-item" data-short="QR" to="/admin/qr-codes">
                  <QrCode class="icon-sm" aria-hidden="true" /> QR Code
                </RouterLink>
              </div>
            </div>

            <div class="nav-subgroup">
              <span class="nav-sublabel">Lokasi</span>
              <div class="nav-sublist">
                <RouterLink class="nav-item" data-short="GED" to="/admin/buildings">
                  <Map class="icon-sm" aria-hidden="true" /> Gedung
                </RouterLink>
                <RouterLink class="nav-item" data-short="DIR" to="/admin/directory">
                  <Building class="icon-sm" aria-hidden="true" /> Direktori
                </RouterLink>
                <RouterLink class="nav-item" data-short="ZON" to="/admin/zones">
                  <Layers class="icon-sm" aria-hidden="true" /> Zona
                </RouterLink>
              </div>
            </div>

            <div class="nav-subgroup">
              <span class="nav-sublabel">SDM &amp; perangkat</span>
              <div class="nav-sublist">
                <RouterLink class="nav-item" data-short="SPD" to="/admin/guards">
                  <UserCheck class="icon-sm" aria-hidden="true" /> Akun
                </RouterLink>
                <RouterLink class="nav-item" data-short="DEV" to="/admin/devices">
                  <Smartphone class="icon-sm" aria-hidden="true" /> Perangkat
                </RouterLink>
              </div>
            </div>

            <div class="nav-subgroup">
              <span class="nav-sublabel">Sistem</span>
              <div class="nav-sublist">
                <RouterLink class="nav-item" data-short="SET" to="/admin/settings">
                  <Settings class="icon-sm" aria-hidden="true" /> Pengaturan
                </RouterLink>
              </div>
            </div>
          </div>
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
        <div class="user-chip">
          <span class="avatar" aria-hidden="true">{{ initials }}</span>
          <div>
            <strong>{{ auth.user?.name ?? 'Admin' }}</strong>
            <small>{{ auth.user?.username ?? 'Sesi aktif' }}</small>
          </div>
        </div>

        <div class="footer-row">
          <button
            type="button"
            class="theme-mini-row"
            role="switch"
            :aria-checked="isDark"
            :aria-label="isDark ? 'Aktifkan mode terang' : 'Aktifkan mode gelap'"
            @click="toggleTheme"
          >
            <span class="theme-label">
              <Moon class="icon-xs" aria-hidden="true" />
              <span class="theme-label-text">{{ isDark ? 'Mode gelap' : 'Mode terang' }}</span>
            </span>
            <span class="switch-pill" aria-hidden="true"><span class="switch-dot" /></span>
          </button>

          <button type="button" class="logout" @click="doLogout">
            <LogOut class="icon-xs" aria-hidden="true" /> Keluar
          </button>
        </div>

        <ApkDownloadLink compact />
      </div>
    </aside>

    <main id="main-content" class="content main-area" tabindex="-1">
      <RouterView />
    </main>
  </div>
</template>