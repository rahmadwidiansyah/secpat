<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue';
import {
  Box,
  Building2,
  Eye,
  EyeOff,
  List,
  LocateFixed,
  Maximize,
  Minimize,
  Map as MapIcon,
  MapPin,
  Mountain,
  RotateCcw,
  RotateCw,
  Satellite,
  Search,
  SlidersHorizontal,
  Tag,
  X,
  ZoomIn,
  ZoomOut,
} from '@lucide/vue';
import PageTopbar from '../components/layout/PageTopbar.vue';
import { SATELLITE_ATTRIBUTION } from '../features/map/satelliteTiles';
import { TVRI_BUILDINGS, buildingName } from '../features/map/siteLayout';
import { useSiteMapThree } from '../features/map/useSiteMapThree';

const showLegend = ref(true);
const controlsOpen = ref(typeof window === 'undefined' || window.innerWidth >= 900);
const hintVisible = ref(true);

const {
  wrap,
  canvas,
  camera,
  overrides,
  selectedId,
  showLabels,
  showCheckpoints,
  layer,
  showDesign,
  satelliteLoading,
  satelliteUnavailable,
  toggleLayer,
  toggleDesign,
  panBy,
  focusBuilding,
  dragging,
  onPointerDown,
  onPointerMove,
  onPointerUp,
  onWheel,
  rotate,
  zoom,
  toggleProjection,
  reset,
  select,
} = useSiteMapThree();

const selected = computed(
  () => TVRI_BUILDINGS.find((b) => b.id === selectedId.value) ?? null,
);

const layerLabel = computed(() =>
  layer.value === 'satellite' ? 'Satelit' : layer.value === 'terrain' ? 'Medan' : 'Skema',
);
const layerIcon = computed(() =>
  layer.value === 'satellite' ? Satellite : layer.value === 'terrain' ? Mountain : MapIcon,
);

const panelOpen = ref(typeof window !== 'undefined' && window.innerWidth >= 1200);
const query = ref('');
const isFullscreen = ref(false);

const filteredBuildings = computed(() => {
  const q = query.value.trim().toLowerCase();
  if (!q) return TVRI_BUILDINGS;
  return TVRI_BUILDINGS.filter(
    (b) =>
      buildingName(b, overrides.value).toLowerCase().includes(q) ||
      b.name.toLowerCase().includes(q) ||
      b.sub.toLowerCase().includes(q) ||
      b.id.toLowerCase().includes(q),
  );
});

function toggleFullscreen() {
  if (document.fullscreenElement) {
    void document.exitFullscreen().catch(() => undefined);
  } else {
    void wrap.value?.requestFullscreen().catch(() => undefined);
  }
}

function onFullscreenChange() {
  isFullscreen.value = Boolean(document.fullscreenElement);
}

function onMapKey(event: KeyboardEvent) {
  const target = event.target as HTMLElement | null;
  if (target && ['INPUT', 'SELECT', 'TEXTAREA'].includes(target.tagName)) return;
  switch (event.key) {
    case 'ArrowLeft':
      panBy(48, 0);
      event.preventDefault();
      break;
    case 'ArrowRight':
      panBy(-48, 0);
      event.preventDefault();
      break;
    case 'ArrowUp':
      panBy(0, 48);
      event.preventDefault();
      break;
    case 'ArrowDown':
      panBy(0, -48);
      event.preventDefault();
      break;
    case '+':
    case '=':
      zoom(1.2);
      break;
    case '-':
    case '_':
      zoom(1 / 1.2);
      break;
    case '0':
      reset();
      break;
    default:
      break;
  }
}

onMounted(() => document.addEventListener('fullscreenchange', onFullscreenChange));
onUnmounted(() => document.removeEventListener('fullscreenchange', onFullscreenChange));
</script>

<template>
  <main class="map-page">
    <PageTopbar
      title="Peta lokasi & gedung"
      subtitle="TVRI Stasiun Jawa Tengah · referensi lokasi dan denah bangunan. Bukan pelacakan petugas langsung."
    />

    <section class="map-canvas-wrap" ref="wrap">
      <canvas
        ref="canvas"
        class="map-canvas"
        :class="{ dragging }"
        tabindex="0"
        aria-label="Peta kompleks TVRI. Gunakan tombol panah untuk menggeser dan plus minus untuk zoom."
        @pointerdown="onPointerDown"
        @pointermove="onPointerMove"
        @pointerup="onPointerUp"
        @pointerleave="onPointerUp"
        @pointercancel="onPointerUp"
        @contextmenu.prevent
        @wheel.prevent="onWheel"
        @keydown="onMapKey"
      />

      <div class="map-overlay-right">
        <div class="map-controls card">
          <div class="control-row controls-head">
            <button
              type="button"
              class="icon-button"
              :class="{ active: controlsOpen }"
              :title="controlsOpen ? 'Sembunyikan kontrol' : 'Kontrol peta'"
               :aria-label="controlsOpen ? 'Sembunyikan kontrol' : 'Kontrol peta'"
              :aria-pressed="controlsOpen"
              @click="controlsOpen = !controlsOpen"
            >
              <SlidersHorizontal class="icon-sm" aria-hidden="true" />
            </button>
          </div>
          <div v-if="controlsOpen" class="control-row group-nav">
            <span class="control-group-label">Aksi peta</span>
            <template v-if="controlsOpen">
            <button type="button" class="icon-button" title="Perbesar" aria-label="Perbesar" @click="zoom(1.2)">
              <ZoomIn class="icon-sm" aria-hidden="true" />
            </button>
            <button type="button" class="icon-button" title="Perkecil" aria-label="Perkecil" @click="zoom(1 / 1.2)">
              <ZoomOut class="icon-sm" aria-hidden="true" />
            </button>
            <button type="button" class="icon-button" title="Putar kiri" aria-label="Putar kiri" @click="rotate(-0.25)">
              <RotateCcw class="icon-sm" aria-hidden="true" />
            </button>
            <button type="button" class="icon-button" title="Putar kanan" aria-label="Putar kanan" @click="rotate(0.25)">
              <RotateCw class="icon-sm" aria-hidden="true" />
            </button>
            <button
              type="button"
              class="icon-button"
              :title="isFullscreen ? 'Keluar layar penuh' : 'Layar penuh'"
               :aria-label="isFullscreen ? 'Keluar layar penuh' : 'Layar penuh'"
              @click="toggleFullscreen"
            >
              <Minimize v-if="isFullscreen" class="icon-sm" aria-hidden="true" />
              <Maximize v-else class="icon-sm" aria-hidden="true" />
            </button>
            <button type="button" class="icon-button" title="Atur ulang tampilan" aria-label="Atur ulang tampilan" @click="reset">
              <LocateFixed class="icon-sm" aria-hidden="true" />
            </button>
            </template>
          </div>
          <template v-if="controlsOpen">
            <div class="control-row group-info">
              <span class="control-group-label">Informasi</span>
            <button
              type="button"
              class="icon-button"
              :title="camera.is3D ? 'Tampilan 2D' : 'Tampilan 3D'"
               :aria-label="camera.is3D ? 'Tampilan 2D' : 'Tampilan 3D'"
              @click="toggleProjection"
            >
              <Box v-if="camera.is3D" class="icon-sm" aria-hidden="true" />
              <MapIcon v-else class="icon-sm" aria-hidden="true" />
            </button>
            <button
              type="button"
              class="icon-button"
              :class="{ active: panelOpen }"
              title="Daftar bangunan" aria-label="Daftar bangunan"
              :aria-pressed="panelOpen"
              @click="panelOpen = !panelOpen"
            >
              <Building2 class="icon-sm" aria-hidden="true" />
            </button>
            <button
              type="button"
              class="icon-button"
              :class="{ active: showLabels }"
              title="Tampilkan nama bangunan" aria-label="Tampilkan nama bangunan"
               :aria-pressed="showLabels"
              @click="showLabels = !showLabels"
            >
              <Tag class="icon-sm" aria-hidden="true" />
            </button>
            <button
              type="button"
              class="icon-button"
              :class="{ active: showCheckpoints }"
              title="Tampilkan checkpoint" aria-label="Tampilkan checkpoint"
               :aria-pressed="showCheckpoints"
              @click="showCheckpoints = !showCheckpoints"
            >
              <MapPin class="icon-sm" aria-hidden="true" />
            </button>
            <button
              type="button"
              class="icon-button"
              :class="{ active: layer !== 'schematic' }"
              :title="`Lapisan: ${layerLabel}`"
               :aria-label="`Lapisan: ${layerLabel}`"
               :aria-pressed="layer !== 'schematic'"
              @click="toggleLayer"
            >
              <component :is="layerIcon" class="icon-sm" aria-hidden="true" />
            </button>
            <button
              v-if="layer !== 'schematic'"
              type="button"
              class="icon-button"
              :class="{ active: showDesign }"
              :title="showDesign ? 'Sembunyikan skema' : 'Tampilkan skema'"
               :aria-label="showDesign ? 'Sembunyikan skema' : 'Tampilkan skema'"
               :aria-pressed="showDesign"
              @click="toggleDesign"
            >
              <Eye v-if="showDesign" class="icon-sm" aria-hidden="true" />
              <EyeOff v-else class="icon-sm" aria-hidden="true" />
            </button>
            <button
              type="button"
              class="icon-button"
              :class="{ active: showLegend }"
              :title="showLegend ? 'Sembunyikan legenda' : 'Tampilkan legenda'"
              :aria-label="showLegend ? 'Sembunyikan legenda' : 'Tampilkan legenda'"
              :aria-pressed="showLegend"
              @click="showLegend = !showLegend"
            >
              <List class="icon-sm" aria-hidden="true" />
            </button>
            </div>
          </template>
        </div>

        <aside v-if="panelOpen" class="map-side card" aria-label="Daftar bangunan">
          <div class="map-side-head">
            <h2>Daftar bangunan</h2>
            <span class="badge">{{ filteredBuildings.length }}</span>
            <button type="button" class="icon-button" title="Tutup daftar" aria-label="Tutup daftar" @click="panelOpen = false">
              <X class="icon-sm" aria-hidden="true" />
            </button>
          </div>
          <label class="building-search search-input">
            <Search class="icon-sm" aria-hidden="true" />
            <input v-model="query" type="search" placeholder="Cari bangunan…" aria-label="Cari bangunan" />
          </label>
          <ul class="building-list">
            <li v-for="building in filteredBuildings" :key="building.id">
              <button
                type="button"
                :class="{ selected: selectedId === building.id }"
                @click="select(building.id)"
              >
                <span class="building-name">{{ buildingName(building, overrides) }}</span>
                <span class="building-sub">{{ building.sub }}</span>
              </button>
            </li>
            <li v-if="!filteredBuildings.length" class="map-hint">Tidak ada bangunan yang cocok.</li>
          </ul>
          <p class="map-hint">Ketuk bangunan di peta atau daftar untuk melihat detailnya.</p>
        </aside>
      </div>

      <div v-if="satelliteLoading" class="map-chip">Memuat citra…</div>
      <div
        v-else-if="layer !== 'schematic' && satelliteUnavailable"
        class="map-chip"
      >
        Citra tidak tersedia · memakai skema
      </div>
      <div
        v-if="layer !== 'schematic' && !satelliteUnavailable"
        class="map-attribution"
      >
        {{ SATELLITE_ATTRIBUTION }}
      </div>

      <div v-if="selected" class="map-detail-card card">
        <div class="map-detail-head">
          <div>
            <h3>{{ buildingName(selected, overrides) }}</h3>
            <p>{{ selected.sub }}</p>
          </div>
          <button type="button" class="icon-button" title="Tutup detail" aria-label="Tutup detail" @click="select(selected.id)">
            <X class="icon-sm" aria-hidden="true" />
          </button>
        </div>
        <dl>
          <div><dt>Luas tapak</dt><dd>{{ selected.w }} × {{ selected.d }} unit</dd></div>
          <div><dt>Ketinggian</dt><dd>{{ selected.h }} unit</dd></div>
          <div><dt>Koordinat rencana</dt><dd>{{ selected.x }}, {{ selected.y }}</dd></div>
        </dl>
        <button type="button" class="primary focus-btn" @click="focusBuilding(selected.id)">
          <LocateFixed class="icon-xs" aria-hidden="true" /> Fokuskan di peta
        </button>
      </div>

      <p v-if="hintVisible && !panelOpen" class="map-hint-bar">
        Seret untuk memutar · Shift+seret menggeser · Scroll zoom · Panah &amp; +/− keyboard
        <button
          type="button"
          class="hint-close"
          title="Tutup panduan" aria-label="Tutup panduan"
          @click="hintVisible = false"
        >
          <X class="icon-xs" aria-hidden="true" />
        </button>
      </p>

      <div v-if="showLegend" class="map-legend card" aria-label="Legenda peta">
        <strong>Legenda</strong>
        <span><i class="dot studio" /> Studio utama</span>
        <span><i class="dot building" /> Bangunan</span>
        <span><i class="dot green" /> Parkir / lapangan</span>
        <span><i class="dot amber" /> Checkpoint</span>
        <span><i class="dot red" /> Tower / bendera</span>
      </div>
    </section>
  </main>
</template>

<style scoped>
.map-page {
  display: grid;
  grid-template-columns: minmax(0, 1fr);
  gap: 12px;
  min-height: 0;
}
.controls-head {
  grid-column: 1 / -1;
  display: flex;
  justify-content: flex-end;
}
.map-overlay-right {
  position: absolute;
  top: 10px;
  right: 10px;
  bottom: 10px;
  width: 302px;
  max-width: calc(100% - 20px);
  display: flex;
  flex-direction: column;
  gap: 8px;
  pointer-events: none;
  z-index: 6;
}
.map-overlay-right > * {
  pointer-events: auto;
}
.map-canvas-wrap:fullscreen {
  border-radius: 0;
}
.map-canvas-wrap {
  position: relative;
  min-width: 0;
  min-height: 520px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-lg, 16px);
  overflow: hidden;
  background: var(--bg-canvas);
}
.map-canvas {
  display: block;
  width: 100%;
  max-width: 100%;
  height: 100%;
  touch-action: none;
  cursor: grab;
}
.map-canvas.dragging {
  cursor: grabbing;
}
.map-hint-bar {
  position: absolute;
  right: 10px;
  bottom: 10px;
  margin: 0;
  padding: 5px 8px;
  border-radius: 8px;
  background: var(--glass-card);
  border: 1px solid var(--glass-border-color);
  color: var(--text-muted);
  font-size: 10.5px;
  display: flex;
  align-items: center;
  gap: 6px;
}
.hint-close {
  display: grid;
  place-items: center;
  width: 18px;
  height: 18px;
  padding: 0;
  border: none;
  border-radius: 6px;
  background: transparent;
  color: var(--text-muted);
  cursor: pointer;
}
.hint-close:hover {
  background: var(--glass-hover);
  color: var(--text-primary);
}
.map-chip {
  position: absolute;
  top: 10px;
  left: 10px;
  padding: 5px 9px;
  border-radius: 8px;
  background: var(--glass-card);
  border: 1px solid var(--glass-border-color);
  color: var(--text-muted);
  font-size: 10.5px;
}
.map-attribution {
  position: absolute;
  top: 42px;
  left: 10px;
  color: var(--text-muted);
  font-size: 9.5px;
  opacity: 0.85;
}
.map-controls {
  align-self: flex-end;
  display: grid;
  grid-template-columns: auto auto;
  column-gap: 12px;
  row-gap: 8px;
  padding: 8px;
}
.group-info {
  border-left: 1px solid var(--glass-border-color);
  padding-left: 14px;
}
.control-group-label {
  grid-column: 1 / -1;
  font-size: 9px;
  font-weight: 500;
  letter-spacing: 0;
  color: var(--text-muted);
  text-align: center;
}
.control-row {
  display: grid;
  grid-template-columns: repeat(3, 32px);
  gap: 4px;
  align-content: start;
}
/* The global .icon-button is 44px; map controls are compact, so reset the min box. */
.map-controls .icon-button {
  display: grid;
  place-items: center;
  width: 32px;
  height: 32px;
  min-width: 32px;
  min-height: 32px;
  padding: 0;
  border-radius: 8px;
  border: 1px solid transparent;
  background: transparent;
  color: var(--text-secondary);
  cursor: pointer;
}
.map-controls .icon-button:hover,
.map-controls .icon-button.active {
  background: var(--glass-hover);
  color: var(--text-primary);
  border-color: var(--glass-border-color);
}
.map-legend {
  position: absolute;
  left: 10px;
  bottom: 10px;
  display: grid;
  gap: 3px;
  padding: 10px;
  font-size: 11px;
  color: var(--text-secondary);
}
.map-legend strong {
  color: var(--text-primary);
  font-size: 11.5px;
}
.map-legend span {
  display: flex;
  align-items: center;
  gap: 6px;
}
.dot {
  width: 9px;
  height: 9px;
  border-radius: 50%;
  background: var(--text-muted);
}
.dot.studio { background: var(--sem-blue); }
.dot.green { background: var(--sem-green); }
.dot.amber { background: var(--sem-amber); }
.dot.red { background: var(--sem-red); }
.map-side {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  padding: 12px;
  overflow: hidden;
}
.building-search { margin-bottom: 10px; }
.map-side-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
}
.map-side-head h2 {
  margin: 0;
  font-size: 14px;
}
.building-list {
  list-style: none;
  margin: 0 0 8px;
  padding: 0;
  display: grid;
  gap: 4px;
  flex: 1;
  min-height: 0;
  overflow-y: auto;
}
.building-list button {
  width: 100%;
  text-align: left;
  display: grid;
  gap: 1px;
  padding: 7px 8px;
  border-radius: 8px;
  border: 1px solid transparent;
  background: transparent;
  color: var(--text-primary);
  cursor: pointer;
}
.building-list button:hover {
  background: var(--glass-hover);
}
.building-list button.selected {
  background: var(--sem-blue-bg);
  border-color: var(--sem-blue-border);
}
.building-name {
  font-size: 12.5px;
  font-weight: 600;
}
.building-sub {
  font-size: 10.5px;
  color: var(--text-muted);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.map-detail-card {
  position: absolute;
  top: 56px;
  left: 10px;
  width: 300px;
  max-width: calc(100% - 20px);
  max-height: calc(100% - 76px);
  overflow: auto;
  padding: 12px;
  display: grid;
  gap: 10px;
  z-index: 7;
}
.map-detail-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8px;
}
.map-detail-head h3 {
  margin: 0;
  font-size: 14px;
}
.map-detail-head p {
  margin: 4px 0 0;
  color: var(--text-secondary);
  font-size: 11.5px;
}
.map-detail-card dl {
  margin: 0;
  display: grid;
  gap: 5px;
}
.map-detail-card dl div {
  display: flex;
  justify-content: space-between;
  gap: 8px;
  font-size: 11.5px;
}
.map-detail-card dt { color: var(--text-muted); }
.map-detail-card dd { margin: 0; color: var(--text-primary); }
.focus-btn {
  justify-self: start;
  display: inline-flex;
  align-items: center;
  gap: 6px;
}
.map-hint {
  color: var(--text-muted);
  font-size: 11.5px;
}
@media (max-width: 960px) {
  .map-canvas-wrap { min-height: 420px; }
}
@media (max-width: 640px) {
  /* Touch targets stay comfortable even though the desktop panel is compact. */
  .map-controls .icon-button { width: 40px; height: 40px; min-width: 40px; min-height: 40px; }
  .control-row { grid-template-columns: repeat(3, 40px); }
  /* Touch has no scroll-wheel or Shift-drag, so the keyboard hint only adds clutter. */
  .map-hint-bar { display: none; }
  .map-legend { max-width: 168px; padding: 8px; font-size: 10.5px; }
  .map-overlay-right { width: auto; }
}
</style>
