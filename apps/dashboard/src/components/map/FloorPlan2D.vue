<script setup lang="ts">
import { computed, ref } from 'vue';
import {
  boundaryBounds,
  niceGridStep,
  padBounds,
  polygonCentroid,
  rectangleBoundary,
  type PlanPoint,
} from '../../features/map/floorPlanGeometry';

export type PlanRoom = {
  id: string;
  room_code: string;
  name: string;
  boundary: PlanPoint[] | null;
};

const props = defineProps<{
  rooms: PlanRoom[];
  selectedRoomId: string | null;
  building?: { name: string; width: number; depth: number } | null;
}>();

const emit = defineEmits<{
  select: [id: string];
  draw: [payload: { roomId: string; boundary: PlanPoint[]; center: PlanPoint }];
}>();

const WIDTH = 900;
const HEIGHT = 520;

const svg = ref<SVGSVGElement | null>(null);
const draft = ref<PlanPoint[] | null>(null);
let start: PlanPoint | null = null;

const view = computed(() => {
  const parts = props.rooms.map((r) => r.boundary);
  if (props.building) {
    parts.push([
      { x: 0, y: 0 },
      { x: props.building.width, y: 0 },
      { x: props.building.width, y: props.building.depth },
      { x: 0, y: props.building.depth },
    ]);
  }
  const raw = boundaryBounds(parts);
  const b = padBounds(raw ?? { minX: 0, minY: 0, maxX: 100, maxY: 60 });
  const spanX = Math.max(1, b.maxX - b.minX);
  const spanY = Math.max(1, b.maxY - b.minY);
  const scale = Math.min(WIDTH / spanX, HEIGHT / spanY);
  return {
    bounds: b,
    scale,
    offsetX: (WIDTH - spanX * scale) / 2 - b.minX * scale,
    offsetY: (HEIGHT - spanY * scale) / 2 + b.maxY * scale,
  };
});

function toScreen(point: PlanPoint) {
  const v = view.value;
  return { x: point.x * v.scale + v.offsetX, y: v.offsetY - point.y * v.scale };
}

function toPlan(screenX: number, screenY: number): PlanPoint {
  const v = view.value;
  return { x: (screenX - v.offsetX) / v.scale, y: (v.offsetY - screenY) / v.scale };
}

function pointsOf(boundary: PlanPoint[]): string {
  return boundary.map((p) => {
    const s = toScreen(p);
    return `${s.x},${s.y}`;
  }).join(' ');
}

const grid = computed(() => {
  const b = view.value.bounds;
  const step = niceGridStep(Math.max(b.maxX - b.minX, b.maxY - b.minY));
  const vertical: { x: number; value: number }[] = [];
  const horizontal: { y: number; value: number }[] = [];
  for (let x = Math.ceil(b.minX / step) * step; x <= b.maxX; x += step) {
    vertical.push({ x: toScreen({ x, y: 0 }).x, value: x });
  }
  for (let y = Math.ceil(b.minY / step) * step; y <= b.maxY; y += step) {
    horizontal.push({ y: toScreen({ x: 0, y }).y, value: y });
  }
  return { step, vertical, horizontal };
});

function labelAt(boundary: PlanPoint[]) {
  return toScreen(polygonCentroid(boundary));
}

function onPointerDown(event: PointerEvent) {
  if (!props.selectedRoomId) return;
  const rect = svg.value?.getBoundingClientRect();
  if (!rect) return;
  const x = ((event.clientX - rect.left) / rect.width) * WIDTH;
  const y = ((event.clientY - rect.top) / rect.height) * HEIGHT;
  start = toPlan(x, y);
  draft.value = [start];
  svg.value?.setPointerCapture?.(event.pointerId);
}

function onPointerMove(event: PointerEvent) {
  if (!start) return;
  const rect = svg.value?.getBoundingClientRect();
  if (!rect) return;
  const x = ((event.clientX - rect.left) / rect.width) * WIDTH;
  const y = ((event.clientY - rect.top) / rect.height) * HEIGHT;
  draft.value = rectangleBoundary(start, toPlan(x, y));
}

function onPointerUp(event: PointerEvent) {
  const boundary = draft.value;
  const selected = props.selectedRoomId;
  draft.value = null;
  start = null;
  svg.value?.releasePointerCapture?.(event.pointerId);
  if (!boundary || !selected || boundary.length < 4) return;
  const width = Math.abs(boundary[2].x - boundary[0].x);
  const height = Math.abs(boundary[2].y - boundary[0].y);
  if (width < 0.5 || height < 0.5) return;
  emit('draw', { roomId: selected, boundary, center: polygonCentroid(boundary) });
}
</script>

<template>
  <div class="floor-plan">
    <svg
      ref="svg"
      :viewBox="`0 0 ${WIDTH} ${HEIGHT}`"
      role="img"
      aria-label="Denah 2D lantai"
      @pointerdown="onPointerDown"
      @pointermove="onPointerMove"
      @pointerup="onPointerUp"
      @pointercancel="onPointerUp"
    >
      <rect :width="WIDTH" :height="HEIGHT" class="plan-bg" />

      <g class="plan-grid">
        <line
          v-for="line in grid.vertical"
          :key="`v${line.value}`"
          :x1="line.x"
          :x2="line.x"
          y1="0"
          :y2="HEIGHT"
        />
        <line
          v-for="line in grid.horizontal"
          :key="`h${line.value}`"
          :y1="line.y"
          :y2="line.y"
          x1="0"
          :x2="WIDTH"
        />
      </g>

      <g v-if="building" class="building-shell">
        <rect
          :x="toScreen({ x: 0, y: building.depth }).x"
          :y="toScreen({ x: 0, y: building.depth }).y"
          :width="building.width * view.scale"
          :height="building.depth * view.scale"
          class="building-outline"
        />
        <text
          :x="toScreen({ x: 0, y: building.depth }).x + 8"
          :y="toScreen({ x: 0, y: building.depth }).y + 18"
          class="building-caption"
        >
          Tapak {{ building.name }}
        </text>
      </g>

      <g class="plan-rooms">
        <g v-for="room in rooms" :key="room.id">
          <template v-if="room.boundary && room.boundary.length >= 3">
            <polygon
              :points="pointsOf(room.boundary)"
              :class="['room-shape', { selected: room.id === selectedRoomId }]"
              @click.stop="emit('select', room.id)"
            />
            <text
              :x="labelAt(room.boundary).x"
              :y="labelAt(room.boundary).y"
              class="room-label"
            >
              {{ room.room_code }}
            </text>
          </template>
        </g>
      </g>

      <polygon
        v-if="draft && draft.length >= 3"
        :points="pointsOf(draft)"
        class="plan-draft"
      />

      <text x="14" y="24" class="plan-scale">
        Grid {{ grid.step }} m · semua satuan meter
      </text>
    </svg>

    <p class="plan-hint">
      Pilih ruangan di daftar, lalu seret persegi di denah untuk menggambar batasnya.
      Klik ruangan yang sudah ada untuk memilihnya.
    </p>
  </div>
</template>

<style scoped>
.floor-plan {
  display: grid;
  gap: 6px;
}
svg {
  width: 100%;
  height: auto;
  border-radius: var(--radius-md, 12px);
  border: 1px solid var(--glass-border-color);
  touch-action: none;
  cursor: crosshair;
}
.plan-bg { fill: var(--bg-canvas); }
.building-outline {
  fill: var(--glass-input);
  stroke: var(--glass-border-strong);
  stroke-width: 2;
  stroke-dasharray: 8 5;
}
.building-caption {
  fill: var(--text-muted);
  font-size: 11px;
  font-weight: 600;
}
.plan-grid line {
  stroke: var(--divider-color);
  stroke-width: 1;
}
.room-shape {
  fill: rgba(56, 189, 248, 0.16);
  stroke: var(--sem-blue);
  stroke-width: 2;
  cursor: pointer;
  transition: fill 120ms ease;
}
.room-shape:hover { fill: rgba(56, 189, 248, 0.28); }
.room-shape.selected {
  fill: rgba(56, 189, 248, 0.34);
  stroke-width: 3;
}
.room-label {
  fill: var(--text-primary);
  font-size: 12px;
  font-weight: 600;
  text-anchor: middle;
  dominant-baseline: middle;
  pointer-events: none;
}
.plan-draft {
  fill: rgba(34, 197, 94, 0.18);
  stroke: var(--sem-green);
  stroke-width: 2;
  stroke-dasharray: 6 4;
  pointer-events: none;
}
.plan-scale {
  fill: var(--text-muted);
  font-size: 11px;
}
.plan-hint {
  margin: 0;
  color: var(--text-muted);
  font-size: 11.5px;
}
</style>
