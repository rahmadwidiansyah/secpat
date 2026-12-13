<script setup lang="ts">
import { computed, ref } from 'vue';
import {
  Layers,
  Map as MapIcon,
  RotateCcw,
  RotateCw,
  Tag,
  ZoomIn,
  ZoomOut,
} from '@lucide/vue';
import PageTopbar from '../components/layout/PageTopbar.vue';
import { TVRI_BUILDINGS, buildingName } from '../features/map/siteLayout';
import { useSiteMapCanvas } from '../features/map/useSiteMapCanvas';

const showLegend = ref(true);

const {
  wrap,
  canvas,
  camera,
  overrides,
  selectedId,
  showLabels,
  showCheckpoints,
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
} = useSiteMapCanvas();

const selected = computed(
  () => TVRI_BUILDINGS.find((b) => b.id === selectedId.value) ?? null,
);
</script>

<template>
  <main class="map-page">
    <PageTopbar
      title="Peta Kompleks"
      subtitle="TVRI Stasiun Jawa Tengah · semua bangunan dengan nama"
    >
      <template #actions>
        <button type="button" class="secondary" @click="toggleProjection">
          <MapIcon class="icon-xs" aria-hidden="true" />
          {{ camera.is3D ? 'Tampilan 2D' : 'Tampilan 3D' }}
        </button>
        <button type="button" class="secondary" @click="reset">
          <RotateCcw class="icon-xs" aria-hidden="true" /> Atur ulang
        </button>
      </template>
    </PageTopbar>

    <div class="map-layout">
      <section class="map-canvas-wrap" ref="wrap">
        <canvas
          ref="canvas"
          class="map-canvas"
          :class="{ dragging }"
          @pointerdown="onPointerDown"
          @pointermove="onPointerMove"
          @pointerup="onPointerUp"
          @pointerleave="onPointerUp"
          @pointercancel="onPointerUp"
          @contextmenu.prevent
          @wheel.prevent="onWheel"
        />

        <div class="map-controls card">
          <button type="button" class="icon-button" title="Perbesar" @click="zoom(1.2)">
            <ZoomIn class="icon-sm" aria-hidden="true" />
          </button>
          <button type="button" class="icon-button" title="Perkecil" @click="zoom(1 / 1.2)">
            <ZoomOut class="icon-sm" aria-hidden="true" />
          </button>
          <button type="button" class="icon-button" title="Putar kiri" @click="rotate(-0.25)">
            <RotateCcw class="icon-sm" aria-hidden="true" />
          </button>
          <button type="button" class="icon-button" title="Putar kanan" @click="rotate(0.25)">
            <RotateCw class="icon-sm" aria-hidden="true" />
          </button>
          <button
            type="button"
            class="icon-button"
            :class="{ active: showLabels }"
            title="Tampilkan nama bangunan"
            @click="showLabels = !showLabels"
          >
            <Tag class="icon-sm" aria-hidden="true" />
          </button>
          <button
            type="button"
            class="icon-button"
            :class="{ active: showCheckpoints }"
            title="Tampilkan checkpoint"
            @click="showCheckpoints = !showCheckpoints"
          >
            <Layers class="icon-sm" aria-hidden="true" />
          </button>
        </div>

        <p class="map-hint-bar">
          Seret untuk memutar · Shift+seret untuk menggeser · Scroll untuk zoom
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

      <aside class="map-side card">
        <div class="map-side-head">
          <h2>Daftar bangunan</h2>
          <span class="badge">{{ TVRI_BUILDINGS.length }}</span>
        </div>
        <ul class="building-list">
          <li v-for="building in TVRI_BUILDINGS" :key="building.id">
            <button
              type="button"
              :class="{ selected: selectedId === building.id }"
              @click="select(building.id)"
            >
              <span class="building-name">{{ buildingName(building, overrides) }}</span>
              <span class="building-sub">{{ building.sub }}</span>
            </button>
          </li>
        </ul>

        <div v-if="selected" class="map-detail">
          <h3>{{ buildingName(selected, overrides) }}</h3>
          <p>{{ selected.sub }}</p>
          <dl>
            <div><dt>Luas tapak</dt><dd>{{ selected.w }} × {{ selected.d }} unit</dd></div>
            <div><dt>Ketinggian</dt><dd>{{ selected.h }} unit</dd></div>
            <div><dt>Koordinat rencana</dt><dd>{{ selected.x }}, {{ selected.y }}</dd></div>
          </dl>
        </div>
        <p v-else class="map-hint">
          Ketuk pin atau label bangunan di peta untuk melihat detailnya.
        </p>
      </aside>
    </div>
  </main>
</template>

<style scoped>
.map-page {
  display: grid;
  gap: 12px;
  min-height: 0;
}
.map-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 300px;
  gap: 12px;
  min-height: 0;
}
.map-canvas-wrap {
  position: relative;
  min-height: 520px;
  border: 1px solid var(--glass-border-color);
  border-radius: var(--radius-lg, 16px);
  overflow: hidden;
  background: var(--bg-canvas);
}
.map-canvas {
  display: block;
  width: 100%;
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
  pointer-events: none;
}
.map-controls {
  position: absolute;
  top: 10px;
  right: 10px;
  display: grid;
  gap: 4px;
  padding: 5px;
}
.icon-button {
  display: grid;
  place-items: center;
  width: 30px;
  height: 30px;
  border-radius: 8px;
  border: 1px solid transparent;
  background: transparent;
  color: var(--text-secondary);
  cursor: pointer;
}
.icon-button:hover,
.icon-button.active {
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
  display: flex;
  flex-direction: column;
  min-height: 0;
  max-height: 100%;
  padding: 12px;
  overflow: auto;
}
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
  margin: 10px 0;
  padding: 0;
  display: grid;
  gap: 4px;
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
.map-detail {
  border-top: 1px solid var(--divider-color);
  padding-top: 10px;
}
.map-detail h3 {
  margin: 0 0 4px;
  font-size: 14px;
}
.map-detail p {
  margin: 0 0 8px;
  color: var(--text-secondary);
  font-size: 12px;
}
.map-detail dl {
  margin: 0;
  display: grid;
  gap: 5px;
}
.map-detail dl div {
  display: flex;
  justify-content: space-between;
  gap: 8px;
  font-size: 11.5px;
}
.map-detail dt { color: var(--text-muted); }
.map-detail dd { margin: 0; color: var(--text-primary); }
.map-hint {
  color: var(--text-muted);
  font-size: 11.5px;
}
@media (max-width: 960px) {
  .map-layout { grid-template-columns: 1fr; }
  .map-canvas-wrap { min-height: 420px; }
}
</style>
