import { onBeforeUnmount, onMounted, ref, watch } from 'vue';

import { getSettings } from '../../api/settings';
import {
  CAMERA_2D,
  CAMERA_3D,
  MIN_ZOOM,
  clampCamera,
  focusCamera,
  panCamera,
  projectPoint,
  rotateCamera,
  type MapCamera,
} from './mapProjection';
import {
  TVRI_BUILDINGS,
  TVRI_CHECKPOINTS,
  TVRI_FLAG,
  TVRI_PLAZAS,
  TVRI_ROADS,
  TVRI_TOWER,
  buildingName,
  type SiteBuilding,
} from './siteLayout';
import {
  CONTEXT_LOAD_ZOOM,
  CONTEXT_MIN_ZOOM,
  TERRAIN_FILTER,
  TVRI_PLAN_BOUNDS,
  loadContextSatelliteTiles as fetchContextTiles,
  loadSatelliteTiles as fetchSatelliteTiles,
  nextLayer,
  type MapLayer,
  type SatelliteTile,
} from './satelliteTiles';

export type BuildingRenderItem =
  | { kind: 'building'; depth: number; building: SiteBuilding }
  | { kind: 'tower'; depth: number }
  | { kind: 'flag'; depth: number };

/**
 * Urutan gambar: permukaan datar (parkir/lapangan) lebih dulu agar bangunan
 * bertingkat selalu menutupinya, lalu sisanya dari jauh ke dekat.
 */
export function compareBuildingRenderItems(a: BuildingRenderItem, b: BuildingRenderItem): number {
  const flat = (item: BuildingRenderItem) =>
    item.kind === 'building' &&
    (item.building.style === 'parking' || item.building.style === 'court');
  const flatDiff = Number(flat(a)) - Number(flat(b));
  return flatDiff !== 0 ? -flatDiff : a.depth - b.depth;
}

/**
 * All canvas, camera, gesture, and drawing logic for the compound map. Kept in
 * one dedicated file so map changes never touch page layout or vice versa.
 */
export type SceneVec3 = { x: number; y: number; z: number };

export type SceneOverlay =
  | {
      kind: 'poly';
      pts: SceneVec3[];
      fill?: string;
      stroke?: string;
      width?: number;
    }
  | { kind: 'line'; pts: SceneVec3[]; stroke: string; width?: number }
  | {
      kind: 'text';
      text: string;
      x: number;
      y: number;
      z: number;
      color: string;
      size: number;
    };

export type SceneFace = {
  pts: SceneVec3[];
  fill: string;
  stroke?: string;
  lineWidth?: number;
  depthBias?: number;
};

export type SceneBuilding = {
  id: string;
  rotation: { x: number; y: number; rad: number } | null;
  faces: SceneFace[];
  overlays: SceneOverlay[];
};

/**
 * Scene state + geometry for the compound map. Shared by the canvas painter
 * (`useSiteMapCanvas`) and the WebGL renderer (`useSiteMapThree`) so both draw
 * exactly the same building footprints, masses, and facade details.
 */
export function createMapScene() {
  const camera = ref<MapCamera>({ ...CAMERA_3D });
  const overrides = ref<Record<string, string>>({});
  const selectedId = ref<string | null>(null);
  const showLabels = ref(true);
  const showCheckpoints = ref(true);
  const layer = ref<MapLayer>('schematic');
  const showDesign = ref(true);
  const satelliteLoading = ref(false);
  const satelliteUnavailable = ref(false);
  let satelliteTiles: SatelliteTile[] = [];
  let contextTiles: SatelliteTile[] = [];
  let contextLoading = false;
  let contextAttemptAt = 0;
  let ctx: CanvasRenderingContext2D | null = null;
  let observer: ResizeObserver | null = null;
  let themeObserver: MutationObserver | null = null;
  let frame = 0;
  let width = 0;
  let height = 0;
  let dpr = 1;
  let palette: Palette = readPalette();
  let hits: HitArea[] = [];
  let activeCapture: CapturedBuilding | null = null;
  let drawHook: (() => void) | null = null;

  type Palette = {
    bg: string;
    grid: string;
    road: string;
    roadLine: string;
    plaza: string;
    wall: string;
    roof: string;
    accent: string;
    text: string;
    muted: string;
    green: string;
    red: string;
    amber: string;
  };

  type HitArea = { id: string; x: number; y: number; w: number; h: number };

  type CapturedBuilding = SceneBuilding;


  type Vec3 = { x: number; y: number; z: number };

  type Face3D = {
    pts: Vec3[];
    fill: string;
    stroke?: string;
    lineWidth?: number;
    depthBias?: number;
  };

  function cssVar(name: string, fallback: string): string {
    const value = getComputedStyle(document.documentElement)
    .getPropertyValue(name)
    .trim();
    return value || fallback;
  }

  function readPalette(): Palette {
    return {
      bg: cssVar('--bg-canvas', '#09090b'),
      grid: cssVar('--glass-border-color', 'rgba(255,255,255,0.08)'),
      road: cssVar('--glass-input', 'rgba(30,30,37,0.68)'),
      roadLine: cssVar('--divider-color', 'rgba(255,255,255,0.08)'),
      plaza: cssVar('--glass-hover', 'rgba(42,42,52,0.78)'),
      wall: cssVar('--glass-elevated', 'rgba(28,28,35,0.78)'),
      roof: cssVar('--glass-card', 'rgba(20,20,25,0.68)'),
      accent: cssVar('--sem-blue', '#38bdf8'),
      text: cssVar('--text-primary', '#fafafa'),
      muted: cssVar('--text-muted', '#71717a'),
      green: cssVar('--sem-green', '#22c55e'),
      red: cssVar('--sem-red', '#ef4444'),
      amber: cssVar('--sem-amber', '#f59e0b'),
    };
  }

  function setDrawHook(hook: (() => void) | null) {
    drawHook = hook;
  }

  function requestDraw() {
    if (drawHook) {
      drawHook();
      return;
    }
    if (frame) return;
    frame = requestAnimationFrame(() => {
      frame = 0;
      draw();
    });
  }

  /** Viewport for the painters/gestures when another renderer owns the canvas. */
  function setViewport(nextWidth: number, nextHeight: number) {
    width = nextWidth;
    height = nextHeight;
    requestDraw();
  }

  function resize(element: HTMLElement, c: HTMLCanvasElement) {
    dpr = window.devicePixelRatio || 1;
    width = element.clientWidth;
    height = Math.max(420, element.clientHeight);
    c.width = Math.round(width * dpr);
    c.height = Math.round(height * dpr);
    c.style.width = `${width}px`;
    c.style.height = `${height}px`;
    ctx = c.getContext('2d');
    ctx?.setTransform(dpr, 0, 0, dpr, 0, 0);
    requestDraw();
  }

  let activeRotation: { x: number; y: number; rad: number } | null = null;

  function project(x: number, y: number, z = 0) {
    if (activeRotation) {
      const { x: cx, y: cy, rad } = activeRotation;
      const dx = x - cx, dy = y - cy;
      const cos = Math.cos(rad), sin = Math.sin(rad);
      x = cx + dx * cos - dy * sin;
      y = cy + dx * sin + dy * cos;
    }
    return projectPoint(x, y, z, camera.value, width, height);
  }

  function viewDepth(x: number, y: number, z = 0): number {
    const cos = Math.cos(camera.value.yaw);
    const sin = Math.sin(camera.value.yaw);
    const ry = x * sin + y * cos;
    return ry * Math.cos(camera.value.pitch) + z * Math.sin(camera.value.pitch);
  }

  function polygon(points: { x: number; y: number }[], z = 0) {
    return points.map((p) => project(p.x, p.y, z));
  }

  function pathOf(points: { x: number; y: number }[]): Path2D {
    const path = new Path2D();
    points.forEach((p, i) => (i === 0 ? path.moveTo(p.x, p.y) : path.lineTo(p.x, p.y)));
    path.closePath();
    return path;
  }

  function pushBox(
    faces: Face3D[],
    cx: number,
    cy: number,
    hw: number,
    hd: number,
    z0: number,
    z1: number,
    colors: {
      front: string;
      back: string;
      left: string;
      right: string;
      top?: string;
      stroke?: string;
      lineWidth?: number;
      depthBias?: number;
    },
  ) {
    const x0 = cx - hw;
    const x1 = cx + hw;
    const y0 = cy - hd;
    const y1 = cy + hd;
    const { stroke, lineWidth, depthBias } = colors;

    // Front (+y, South)
    faces.push({
      pts: [
        { x: x0, y: y1, z: z0 },
        { x: x1, y: y1, z: z0 },
        { x: x1, y: y1, z: z1 },
        { x: x0, y: y1, z: z1 },
      ],
      fill: colors.front,
      stroke,
      lineWidth,
      depthBias,
    });
    // Back (-y, North)
    faces.push({
      pts: [
        { x: x1, y: y0, z: z0 },
        { x: x0, y: y0, z: z0 },
        { x: x0, y: y0, z: z1 },
        { x: x1, y: y0, z: z1 },
      ],
      fill: colors.back,
      stroke,
      lineWidth,
      depthBias,
    });
    // Left (-x, West)
    faces.push({
      pts: [
        { x: x0, y: y0, z: z0 },
        { x: x0, y: y1, z: z0 },
        { x: x0, y: y1, z: z1 },
        { x: x0, y: y0, z: z1 },
      ],
      fill: colors.left,
      stroke,
      lineWidth,
      depthBias,
    });
    // Right (+x, East)
    faces.push({
      pts: [
        { x: x1, y: y1, z: z0 },
        { x: x1, y: y0, z: z0 },
        { x: x1, y: y0, z: z1 },
        { x: x1, y: y1, z: z1 },
      ],
      fill: colors.right,
      stroke,
      lineWidth,
      depthBias,
    });
    if (colors.top) {
      faces.push({
        pts: [
          { x: x0, y: y0, z: z1 },
          { x: x1, y: y0, z: z1 },
          { x: x1, y: y1, z: z1 },
          { x: x0, y: y1, z: z1 },
        ],
        fill: colors.top,
        stroke,
        lineWidth,
        depthBias,
      });
    }
  }

  function pushFrustum(
    faces: Face3D[],
    cx: number,
    cy: number,
    hw0: number,
    hd0: number,
    z0: number,
    hw1: number,
    hd1: number,
    z1: number,
    colors: {
      front: string;
      back: string;
      left: string;
      right: string;
      top?: string;
      stroke?: string;
      lineWidth?: number;
      depthBias?: number;
    },
  ) {
    const { stroke, lineWidth, depthBias } = colors;
    // Front (+y)
    faces.push({
      pts: [
        { x: cx - hw0, y: cy + hd0, z: z0 },
        { x: cx + hw0, y: cy + hd0, z: z0 },
        { x: cx + hw1, y: cy + hd1, z: z1 },
        { x: cx - hw1, y: cy + hd1, z: z1 },
      ],
      fill: colors.front,
      stroke,
      lineWidth,
      depthBias,
    });
    // Back (-y)
    faces.push({
      pts: [
        { x: cx + hw0, y: cy - hd0, z: z0 },
        { x: cx - hw0, y: cy - hd0, z: z0 },
        { x: cx - hw1, y: cy - hd1, z: z1 },
        { x: cx + hw1, y: cy - hd1, z: z1 },
      ],
      fill: colors.back,
      stroke,
      lineWidth,
      depthBias,
    });
    // Left (-x)
    faces.push({
      pts: [
        { x: cx - hw0, y: cy - hd0, z: z0 },
        { x: cx - hw0, y: cy + hd0, z: z0 },
        { x: cx - hw1, y: cy + hd1, z: z1 },
        { x: cx - hw1, y: cy - hd1, z: z1 },
      ],
      fill: colors.left,
      stroke,
      lineWidth,
      depthBias,
    });
    // Right (+x)
    faces.push({
      pts: [
        { x: cx + hw0, y: cy + hd0, z: z0 },
        { x: cx + hw0, y: cy - hd0, z: z0 },
        { x: cx + hw1, y: cy - hd1, z: z1 },
        { x: cx + hw1, y: cy + hd1, z: z1 },
      ],
      fill: colors.right,
      stroke,
      lineWidth,
      depthBias,
    });
    if (colors.top) {
      faces.push({
        pts: [
          { x: cx - hw1, y: cy - hd1, z: z1 },
          { x: cx + hw1, y: cy - hd1, z: z1 },
          { x: cx + hw1, y: cy + hd1, z: z1 },
          { x: cx - hw1, y: cy + hd1, z: z1 },
        ],
        fill: colors.top,
        stroke,
        lineWidth,
        depthBias,
      });
    }
  }

  /**
   * Renders Gedung Studio Utama TVRI with its signature 2-tier charcoal hipped
   * roof, white clerestory neck, royal blue structural ribs & crown, and the
   * central upper balcony below the large TVRI gable (see reference photos).
   */
  function drawStudioIconic(b: SiteBuilding) {
    if (!ctx) return;
    const cx = b.x;
    const cy = b.y;
    const hw = b.w / 2; // 62
    const hd = b.d / 2; // 52
    const s = b.h / 48; // height scale factor (1.0 at h=48)
    const selected = selectedId.value === b.id;

    // Authentic TVRI Studio palette
    const C = {
      whiteLit: '#f8fafc',
      whiteSide: '#e2e8f0',
      whiteShade: '#cbd5e1',
      whiteUnder: '#94a3b8',
      blueMain: '#1d4ed8',
      blueDeep: '#1e3a8a',
      blueBright: '#2563eb',
      roofFront: '#57534e',
      roofSide: '#44403c',
      roofBack: '#292524',
      roofLine: 'rgba(28, 25, 23, 0.45)',
      glass: '#1e293b',
      glassLit: '#334155',
      outline: selected ? palette.accent : 'rgba(15, 23, 42, 0.45)',
    };

    const faces: Face3D[] = [];

    // 1. Ground floor recessed base (z = 0..15)
    const w1 = hw * 0.9;
    const d1 = hd * 0.86;
    const z1 = 15 * s;
    pushBox(faces, cx, cy, w1, d1, 0, z1, {
      front: C.whiteSide,
      back: C.whiteShade,
      left: C.whiteShade,
      right: C.whiteSide,
      stroke: C.outline,
      lineWidth: 0.7,
    });

    // Ground floor dark windows & blue pilasters
    const winW = hw * 0.76;
    const winD = hd * 0.72;
    pushBox(faces, cx, cy, winW, d1 + 0.25, 3 * s, 11.5 * s, {
      front: C.glass,
      back: C.glass,
      left: C.glass,
      right: C.glass,
      depthBias: 0.15,
    });
    pushBox(faces, cx, cy, w1 + 0.25, winD, 3 * s, 11.5 * s, {
      front: C.glass,
      back: C.glass,
      left: C.glass,
      right: C.glass,
      depthBias: 0.15,
    });

    // 2. Cantilevered 2nd-floor angled balcony skirt (z = 15..20)
    const w2 = hw * 1.01;
    const d2 = hd * 1.01;
    const z2 = 20 * s;
    pushFrustum(faces, cx, cy, w1, d1, z1, w2, d2, z2, {
      front: C.whiteLit,
      back: C.whiteShade,
      left: C.whiteSide,
      right: C.whiteSide,
      top: C.whiteSide,
      stroke: C.outline,
      lineWidth: 0.7,
    });

    // 3. 2nd-floor perimeter walls & horizontal window bands (z = 20..29)
    const w2Wall = hw * 0.96;
    const d2Wall = hd * 0.96;
    const z3 = 29 * s;
    pushBox(faces, cx, cy, w2Wall, d2Wall, z2, z3, {
      front: C.whiteLit,
      back: C.whiteShade,
      left: C.whiteSide,
      right: C.whiteSide,
      stroke: C.outline,
      lineWidth: 0.7,
    });
    // 2nd-floor continuous glass window band
    pushBox(faces, cx, cy, hw * 0.9, d2Wall + 0.3, 22 * s, 27.2 * s, {
      front: C.glassLit,
      back: C.glass,
      left: C.glass,
      right: C.glassLit,
      stroke: C.whiteLit,
      lineWidth: 0.5,
      depthBias: 0.2,
    });
    pushBox(faces, cx, cy, w2Wall + 0.3, hd * 0.88, 22 * s, 27.2 * s, {
      front: C.glassLit,
      back: C.glass,
      left: C.glass,
      right: C.glassLit,
      stroke: C.whiteLit,
      lineWidth: 0.5,
      depthBias: 0.2,
    });

    // 4. Iconic royal blue angled exoskeleton ribs along front, back, left, right
    const ribHalfT = 1.25;
    const ribXPositions = [-52, -37, -23, 23, 37, 52].map((rx) => (rx / 62) * hw);
    for (const rx of ribXPositions) {
      for (const dir of [1, -1] as const) {
        const yBase = cy + dir * (d1 + 0.6);
        const yKnuckle = cy + dir * (hd * 1.055);
        const yEave = cy + dir * (hd * 1.015);
        const mainCol = dir === 1 ? C.blueMain : C.blueDeep;
        // Lower outward-angled strut (z = 0..20)
        faces.push({
          pts: [
            { x: cx + rx - ribHalfT, y: yBase, z: 0 },
            { x: cx + rx + ribHalfT, y: yBase, z: 0 },
            { x: cx + rx + ribHalfT, y: yKnuckle, z: z2 },
            { x: cx + rx - ribHalfT, y: yKnuckle, z: z2 },
          ],
          fill: mainCol,
          stroke: C.blueDeep,
          lineWidth: 0.5,
          depthBias: 0.45,
        });
        // Upper inward-angled strut (z = 20..29)
        faces.push({
          pts: [
            { x: cx + rx - ribHalfT, y: yKnuckle, z: z2 },
            { x: cx + rx + ribHalfT, y: yKnuckle, z: z2 },
            { x: cx + rx + ribHalfT, y: yEave, z: z3 },
            { x: cx + rx - ribHalfT, y: yEave, z: z3 },
          ],
          fill: C.blueBright,
          stroke: C.blueDeep,
          lineWidth: 0.5,
          depthBias: 0.45,
        });
      }
    }

    const ribYPositions = [-38, -20, 0, 20, 38].map((ry) => (ry / 52) * hd);
    for (const ry of ribYPositions) {
      for (const dir of [1, -1] as const) {
        const xBase = cx + dir * (w1 + 0.6);
        const xKnuckle = cx + dir * (hw * 1.05);
        const xEave = cx + dir * (hw * 1.01);
        faces.push({
          pts: [
            { x: xBase, y: cy + ry - ribHalfT, z: 0 },
            { x: xBase, y: cy + ry + ribHalfT, z: 0 },
            { x: xKnuckle, y: cy + ry + ribHalfT, z: z2 },
            { x: xKnuckle, y: cy + ry - ribHalfT, z: z2 },
          ],
          fill: C.blueDeep,
          stroke: C.blueDeep,
          lineWidth: 0.5,
          depthBias: 0.45,
        });
        faces.push({
          pts: [
            { x: xKnuckle, y: cy + ry - ribHalfT, z: z2 },
            { x: xKnuckle, y: cy + ry + ribHalfT, z: z2 },
            { x: xEave, y: cy + ry + ribHalfT, z: z3 },
            { x: xEave, y: cy + ry - ribHalfT, z: z3 },
          ],
          fill: C.blueMain,
          stroke: C.blueDeep,
          lineWidth: 0.5,
          depthBias: 0.45,
        });
      }
    }

    // 5. Lower main hipped/limasan roof (z = 29..47)
    const wRoof1Bot = hw * 1.05;
    const dRoof1Bot = hd * 1.05;
    const wRoof1Top = hw * 0.6;
    const dRoof1Top = hd * 0.56;
    const z4 = 47 * s;
    pushFrustum(
      faces,
      cx,
      cy,
      wRoof1Bot,
      dRoof1Bot,
      z3,
      wRoof1Top,
      dRoof1Top,
      z4,
      {
        front: C.roofFront,
        back: C.roofBack,
        left: C.roofSide,
        right: C.roofSide,
        top: C.whiteLit,
        stroke: selected ? palette.accent : '#292524',
        lineWidth: selected ? 1.5 : 0.9,
      },
    );

    // 6. Upper clerestory white neck & blue vertical ribs (z = 47..55)
    const wNeck = hw * 0.56;
    const dNeck = hd * 0.52;
    const z5 = 55 * s;
    pushBox(faces, cx, cy, wNeck, dNeck, z4, z5, {
      front: C.whiteLit,
      back: C.whiteShade,
      left: C.whiteSide,
      right: C.whiteSide,
      stroke: C.outline,
      lineWidth: 0.7,
    });

    // Royal blue vertical ribs on upper clerestory + angled corner fins
    const upperRibX = [-24, -12, 0, 12, 24].map((rx) => (rx / 62) * hw);
    for (const rx of upperRibX) {
      for (const dir of [1, -1] as const) {
        const yWall = cy + dir * (dNeck + 0.45);
        faces.push({
          pts: [
            { x: cx + rx - 1.0, y: yWall, z: z4 },
            { x: cx + rx + 1.0, y: yWall, z: z4 },
            { x: cx + rx + 1.0, y: yWall, z: z5 },
            { x: cx + rx - 1.0, y: yWall, z: z5 },
          ],
          fill: dir === 1 ? C.blueMain : C.blueDeep,
          depthBias: 0.3,
        });
      }
    }
    // Corner diagonal blue fins on upper tier
    for (const sx of [-1, 1] as const) {
      for (const sy of [-1, 1] as const) {
        faces.push({
          pts: [
            { x: cx + sx * (wNeck + 4.5), y: cy + sy * (dNeck + 0.5), z: z4 },
                   { x: cx + sx * wNeck, y: cy + sy * (dNeck + 0.5), z: z4 },
                   { x: cx + sx * wNeck, y: cy + sy * (dNeck + 0.5), z: z5 },
          ],
          fill: sy === 1 ? C.blueMain : C.blueDeep,
          depthBias: 0.35,
        });
      }
    }

    // 7. Upper pyramid roof & white cornice (z = 55..71)
    const wRoof2Bot = hw * 0.61;
    const dRoof2Bot = hd * 0.57;
    const wRoof2Top = hw * 0.14;
    const dRoof2Top = hd * 0.13;
    const z6 = 71 * s;
    pushFrustum(
      faces,
      cx,
      cy,
      wRoof2Bot,
      dRoof2Bot,
      z5,
      wRoof2Top,
      dRoof2Top,
      z6,
      {
        front: C.roofFront,
        back: C.roofBack,
        left: C.roofSide,
        right: C.roofSide,
        top: C.whiteLit,
        stroke: selected ? palette.accent : '#292524',
        lineWidth: selected ? 1.5 : 0.9,
      },
    );

    // 8. Central balcony and TVRI gable from the reference photo.
    const studioSign = drawStudioWing(faces, b);

    // Sort all faces back-to-front by exact orthographic view depth
    const sortedFaces = faces
    .map((face) => {
      let sum = 0;
      for (const p of face.pts) sum += viewDepth(p.x, p.y, p.z);
      return {
        face,
        depth: sum / face.pts.length + (face.depthBias ?? 0),
      };
    })
    .sort((a, b) => a.depth - b.depth);

    for (const { face } of sortedFaces) {
      activeCapture?.faces.push(face);
      const projected = face.pts.map((p) => project(p.x, p.y, p.z));
      const path = pathOf(projected);
      ctx.fillStyle = face.fill;
      ctx.fill(path);
      if (face.stroke) {
        ctx.strokeStyle = face.stroke;
        ctx.lineWidth = face.lineWidth ?? 0.75;
        ctx.stroke(path);
      }
    }

    // 10. Royal blue skeletal pinnacle crown & lightning spire at roof apex (z = 71..84)
    const zApex = 77 * s;
    const zSpire = 84 * s;
    const apexPt = project(cx, cy, zApex);
    const spirePt = project(cx, cy, zSpire);
    const crownWorld = [
      { x: cx - wRoof2Top * 0.85, y: cy - dRoof2Top * 0.85, z: z6 },
      { x: cx + wRoof2Top * 0.85, y: cy - dRoof2Top * 0.85, z: z6 },
      { x: cx + wRoof2Top * 0.85, y: cy + dRoof2Top * 0.85, z: z6 },
      { x: cx - wRoof2Top * 0.85, y: cy + dRoof2Top * 0.85, z: z6 },
    ];
    const crownCorners = crownWorld.map((p) => project(p.x, p.y, p.z));

    // Translucent royal blue pyramid panels + crisp blue frame struts
    for (let i = 0; i < 4; i++) {
      const next = (i + 1) % 4;
      const tri = pathOf([crownCorners[i], crownCorners[next], apexPt]);
      ctx.fillStyle = 'rgba(29, 78, 216, 0.35)';
      ctx.fill(tri);
      ctx.strokeStyle = C.blueBright;
      ctx.lineWidth = Math.max(1.1, 1.4 * camera.value.zoom);
      ctx.stroke(tri);
      activeCapture?.overlays.push({
        kind: 'poly',
        pts: [crownWorld[i], crownWorld[next], { x: cx, y: cy, z: zApex }],
        fill: 'rgba(29, 78, 216, 0.35)',
        stroke: C.blueBright,
        width: 1.4,
      });
    }
    // Lightning rod spire
    ctx.strokeStyle = C.whiteLit;
    ctx.lineWidth = Math.max(1, 1.2 * camera.value.zoom);
    ctx.beginPath();
    ctx.moveTo(apexPt.x, apexPt.y);
    ctx.lineTo(spirePt.x, spirePt.y);
    ctx.stroke();
    activeCapture?.overlays.push({
      kind: 'line',
      pts: [
        { x: cx, y: cy, z: zApex },
        { x: cx, y: cy, z: zSpire },
      ],
      stroke: C.whiteLit,
      width: 1.2,
    });

    // TVRI board text on the central gable (drawn flat so it stays readable).
    signText('TVRI', studioSign.x, studioSign.y, studioSign.z, C.blueDeep, 5.4);
    activeCapture?.overlays.push({
      kind: 'text',
      text: 'TVRI',
      x: studioSign.x,
      y: studioSign.y,
      z: studioSign.z,
      color: C.blueDeep,
      size: 5.4,
    });

    // Selection highlight ring around roof eave when selected
    if (selected) {
      const selCorners = [
        project(cx - wRoof1Bot, cy - dRoof1Bot, z3),
        project(cx + wRoof1Bot, cy - dRoof1Bot, z3),
        project(cx + wRoof1Bot, cy + dRoof1Bot, z3),
        project(cx - wRoof1Bot, cy + dRoof1Bot, z3),
      ];
      ctx.strokeStyle = palette.accent;
      ctx.lineWidth = 2;
      ctx.stroke(pathOf(selCorners));
    }
  }

  const F = {
    wallLit: '#f8fafc',
    wall: '#e2e8f0',
    wallShade: '#cbd5e1',
    wallUnder: '#94a3b8',
    roofTop: '#57534e',
    roofSide: '#44403c',
    accent: '#1d4ed8',
    accentDeep: '#1e3a8a',
    glass: '#1e293b',
    glassLit: '#334155',
    outline: 'rgba(15, 23, 42, 0.45)',
  };

  type FacadeMass = { x: number; y: number; w: number; d: number; h: number };

  function facadeMasses(b: SiteBuilding): FacadeMass[] {
    return [
      { x: b.x, y: b.y, w: b.w, d: b.d, h: b.h },
      ...(b.parts ?? []).map((p) => ({ x: p.x, y: p.y, w: p.w, d: p.d, h: p.h })),
    ].sort((a, c) => viewDepth(a.x, a.y) - viewDepth(c.x, c.y));
  }

  function quad(
    faces: Face3D[],
    pts: Vec3[],
    fill: string,
    stroke?: string,
    lineWidth = 0.5,
    depthBias = 0.25,
  ) {
    faces.push({ pts, fill, stroke, lineWidth, depthBias });
  }

  /** Horizontal ribbon on the south face, slightly proud of the wall. */
  function southBand(
    faces: Face3D[], m: FacadeMass, x0: number, x1: number, z0: number, z1: number, fill: string,
  ) {
    const y = m.y + m.d / 2 + 0.12;
    quad(faces, [
      { x: x0, y, z: z0 },
      { x: x1, y, z: z0 },
      { x: x1, y, z: z1 },
      { x: x0, y, z: z1 },
    ], fill);
  }

  function sideBand(
    faces: Face3D[], m: FacadeMass, side: -1 | 1, y0: number, y1: number, z0: number, z1: number,
  ) {
    const x = m.x + side * (m.w / 2 + 0.12);
    quad(faces, [
      { x, y: y0, z: z0 },
      { x, y: y1, z: z0 },
      { x, y: y1, z: z1 },
      { x, y: y0, z: z1 },
    ], F.glass);
  }

  /** Open pavilion: four corner posts carrying a roof, without walls. */
  function drawPavilion(faces: Face3D[], m: FacadeMass) {
    const post = Math.min(2.4, Math.min(m.w, m.d) * 0.16);
    const corners: [number, number][] = [
      [m.x - m.w / 2, m.y - m.d / 2],
      [m.x + m.w / 2, m.y - m.d / 2],
      [m.x + m.w / 2, m.y + m.d / 2],
      [m.x - m.w / 2, m.y + m.d / 2],
    ];
    for (const [cx, cy] of corners) {
      pushBox(faces, cx, cy, post / 2, post / 2, 0, m.h, {
        front: F.wallLit,
        back: F.wallShade,
        left: F.wall,
        right: F.wallLit,
        stroke: F.outline,
        lineWidth: 0.5,
      });
    }
    const hw = m.w / 2 * 1.06, hd = m.d / 2 * 1.06;
    const peak = Math.min(6, Math.max(2.5, Math.min(m.w, m.d) * 0.28));
    pushFrustum(faces, m.x, m.y, hw, hd, m.h, 0.5, 0.5, m.h + peak, {
      front: F.roofTop,
      back: F.roofSide,
      left: F.roofSide,
      right: F.roofSide,
      top: F.roofTop,
      stroke: 'rgba(28, 25, 23, 0.5)',
      lineWidth: 0.5,
    });
  }

  /** Guard post: white body, wide glass band, deep dark hip roof. */
  function drawGuardPost(faces: Face3D[], m: FacadeMass, safeH: number) {
    const x0 = m.x - m.w / 2;
    const x1 = m.x + m.w / 2;
    const y0 = m.y - m.d / 2;
    const y1 = m.y + m.d / 2;
    const margin = Math.min(3.2, m.w * 0.1);

    southBand(faces, m, x0 + margin, x1 - margin, safeH * 0.4, safeH * 0.78, F.glassLit);
    southBand(faces, m, x0 + margin, x1 - margin, safeH * 0.36, safeH * 0.4, F.wallShade);
    for (const side of [-1, 1] as const) {
      sideBand(faces, m, side, y0 + margin, y1 - margin, safeH * 0.4, safeH * 0.78);
    }
    // Glass door, blue name plate, and a low bench on the front face.
    southBand(faces, m, m.x - 2.6, m.x + 2.6, 0, safeH * 0.62, F.glass);
    southBand(faces, m, m.x - 4.5, m.x + 4.5, safeH * 0.76, safeH * 0.9, F.accent);
    southBand(faces, m, x0 + margin, x0 + margin + m.w * 0.32, 0, 2.2, F.wall);

    // Deep overhang so the small post reads as a tiled pavilion roof.
    pushFrustum(faces, m.x, m.y, m.w / 2 * 1.18, m.d / 2 * 1.18, safeH, 0.6, 0.6, safeH + 5, {
      front: F.roofSide,
      back: F.roofSide,
      left: F.roofSide,
      right: F.roofSide,
      top: F.roofTop,
      stroke: F.outline,
      lineWidth: 0.6,
    });
  }

  /** Triangular gable roof with the ridge on the long axis. */
  function drawGableRoof(faces: Face3D[], m: FacadeMass, safeH: number) {
    const x0 = m.x - m.w / 2, x1 = m.x + m.w / 2;
    const y0 = m.y - m.d / 2, y1 = m.y + m.d / 2;
    const ov = 1.2;
    const rx0 = x0 - ov, rx1 = x1 + ov, ry0 = y0 - ov, ry1 = y1 + ov;
    const zR = safeH + Math.min(8, Math.max(3, Math.min(m.w, m.d) * 0.3));
    if (m.d >= m.w) {
      quad(faces, [{ x: x0, y: y1, z: safeH }, { x: x1, y: y1, z: safeH }, { x: m.x, y: y1, z: zR }], F.wallLit, F.outline, 0.5, 0.2);
      quad(faces, [{ x: rx0, y: ry0, z: safeH }, { x: rx0, y: ry1, z: safeH }, { x: m.x, y: y1, z: zR }, { x: m.x, y: y0, z: zR }], F.roofSide, F.outline, 0.4, 0.15);
      quad(faces, [{ x: rx1, y: ry1, z: safeH }, { x: rx1, y: ry0, z: safeH }, { x: m.x, y: y0, z: zR }, { x: m.x, y: y1, z: zR }], F.roofTop, F.outline, 0.4, 0.15);
      quad(faces, [{ x: x1, y: y0, z: safeH }, { x: x0, y: y0, z: safeH }, { x: m.x, y: y0, z: zR }], F.wallShade, F.outline, 0.5, 0.2);
    } else {
      quad(faces, [{ x: rx1, y: ry0, z: safeH }, { x: rx0, y: ry0, z: safeH }, { x: x0, y: m.y, z: zR }, { x: x1, y: m.y, z: zR }], F.roofSide, F.outline, 0.4, 0.15);
      quad(faces, [{ x: rx0, y: ry1, z: safeH }, { x: rx1, y: ry1, z: safeH }, { x: x1, y: m.y, z: zR }, { x: x0, y: m.y, z: zR }], F.roofTop, F.outline, 0.4, 0.15);
      quad(faces, [{ x: x0, y: y0, z: safeH }, { x: x0, y: y1, z: safeH }, { x: x0, y: m.y, z: zR }], F.wallShade, F.outline, 0.5, 0.2);
      quad(faces, [{ x: x1, y: y1, z: safeH }, { x: x1, y: y0, z: safeH }, { x: x1, y: m.y, z: zR }], F.wallLit, F.outline, 0.5, 0.2);
    }
  }

  function drawFacadeMass(
    faces: Face3D[],
    m: FacadeMass,
    options: { fins: boolean; entrance: boolean; hip: boolean; gable?: boolean; ribs?: boolean; door: boolean; guard?: boolean; canopy?: boolean },
  ) {
    const safeH = Math.max(4, m.h);
    pushBox(faces, m.x, m.y, m.w / 2, m.d / 2, 0, safeH, {
      front: F.wallLit,
      back: F.wallShade,
      left: F.wall,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.6,
    });

    if (options.guard) {
      drawGuardPost(faces, m, safeH);
      return;
    }

    const floors = Math.max(1, Math.round(safeH / 10.5));
    const fh = safeH / floors;
    const x0 = m.x - m.w / 2;
    const x1 = m.x + m.w / 2;
    const y0 = m.y - m.d / 2;
    const y1 = m.y + m.d / 2;
    const margin = Math.min(3.2, m.w * 0.1);

    for (let i = 0; i < floors; i++) {
      const z0 = i * fh + fh * 0.3;
      const z1 = Math.min(i * fh + fh * 0.82, safeH - 1.1);
      if (z1 - z0 < 1) continue;
      southBand(faces, m, x0 + margin, x1 - margin, z0, z1, F.glassLit);
      sideBand(faces, m, -1, y0 + margin, y1 - margin, z0, z1);
      sideBand(faces, m, 1, y0 + margin, y1 - margin, z0, z1);
      // Window mullions keep the ribbon from reading as a painted stripe.
      const count = Math.max(2, Math.floor((m.w - margin * 2) / 9));
      for (let k = 1; k < count; k++) {
        const wx = x0 + margin + ((m.w - margin * 2) * k) / count;
        southBand(faces, m, wx - 0.35, wx + 0.35, z0, z1, F.wallLit);
      }
      // Floor line.
      southBand(faces, m, x0 + 1, x1 - 1, i * fh + fh * 0.12, i * fh + fh * 0.2, F.wallShade);
    }

    if (options.fins) {
      const fins = Math.max(3, Math.floor(m.w / 12));
      for (let i = 0; i <= fins; i++) {
        const fx = x0 + 1.4 + ((m.w - 2.8) * i) / fins;
        southBand(faces, m, fx - 0.65, fx + 0.65, 0, safeH - 0.8, F.accent);
      }
    }
    // Royal-blue corner pilasters on the front corners.
    southBand(faces, m, x0 + 0.2, x0 + 1.0, 0, safeH - 0.5, F.accent);
    southBand(faces, m, x1 - 1.0, x1 - 0.2, 0, safeH - 0.5, F.accent);

    if (options.door) {
      const doorW = Math.min(m.w * 0.34, 16);
      southBand(faces, m, m.x - doorW / 2, m.x + doorW / 2, 0, Math.min(8, safeH * 0.55), F.glass);
    }

    if (options.entrance) {
      const doorW = Math.min(m.w * 0.44, 22);
      const zCanopy = Math.min(9.5, safeH * 0.42);
      if (options.canopy !== false) {
      // Slab and blue fascia.
      pushBox(faces, m.x, y1 + 2.2, doorW / 2 + 2, 3.4, zCanopy, zCanopy + 1.1, {
        front: F.wallLit,
        back: F.wallShade,
        left: F.wall,
        right: F.wallLit,
        stroke: F.outline,
        lineWidth: 0.5,
      });
      quad(faces, [
        { x: m.x - doorW / 2 - 2, y: y1 + 5.6, z: zCanopy + 0.1 },
        { x: m.x + doorW / 2 + 2, y: y1 + 5.6, z: zCanopy + 0.1 },
        { x: m.x + doorW / 2 + 2, y: y1 + 5.6, z: zCanopy + 1.2 },
        { x: m.x - doorW / 2 - 2, y: y1 + 5.6, z: zCanopy + 1.2 },
      ], F.accent, F.accentDeep, 0.4, 0.4);
      for (const side of [-1, 1] as const) {
        const px = m.x + side * doorW * 0.42;
        pushBox(faces, px, y1 + 4.7, 0.9, 0.9, 0, zCanopy, {
          front: F.wallLit,
          back: F.wallShade,
          left: F.wall,
          right: F.wallLit,
          stroke: F.outline,
          lineWidth: 0.4,
          depthBias: 0.3,
        });
      }
      }
    }

    if (options.gable) {
      drawGableRoof(faces, m, safeH);
    } else if (options.hip) {
      pushFrustum(faces, m.x, m.y, m.w / 2 + 0.8, m.d / 2 + 0.8, safeH,
        m.w >= m.d ? Math.max(0.6, m.w * 0.06) : 0.6,
        m.d > m.w ? Math.max(0.6, m.d * 0.06) : 0.6,
        safeH + 5.6, {
        front: F.roofTop,
        back: F.roofSide,
        left: F.roofSide,
        right: F.roofSide,
        top: F.roofTop,
        stroke: 'rgba(28, 25, 23, 0.5)',
        lineWidth: 0.6,
      });
      if (options.ribs) {
        // Four blue structural ribs on the south slope, Studio-style.
        const ribs = 4;
        for (let i = 0; i < ribs; i++) {
          const t = 0.16 + (0.68 * i) / (ribs - 1);
          const bx = m.x - m.w / 2 + m.w * t;
          const tx = m.x - m.w * 0.34 + m.w * 0.68 * t;
          quad(faces, [
            { x: bx - 0.7, y: m.y + m.d / 2 + 0.85, z: safeH },
            { x: bx + 0.7, y: m.y + m.d / 2 + 0.85, z: safeH },
            { x: tx + 0.5, y: m.y + m.d * 0.34, z: safeH + 5.4 },
            { x: tx - 0.5, y: m.y + m.d * 0.34, z: safeH + 5.4 },
          ], F.accent, F.accentDeep, 0.35, 0.45);
        }
      }
    } else {
      // Dark flat roof with a light parapet, matching the schematic language.
      quad(faces, [
        { x: x0, y: y0, z: safeH },
        { x: x1, y: y0, z: safeH },
        { x: x1, y: y1, z: safeH },
        { x: x0, y: y1, z: safeH },
      ], F.roofTop, 'rgba(28, 25, 23, 0.5)', 0.7, 0.05);
      quad(faces, [
        { x: x0, y: y1, z: safeH + 0.05 },
        { x: x1, y: y1, z: safeH + 0.05 },
        { x: x1, y: y1, z: safeH + 0.9 },
        { x: x0, y: y1, z: safeH + 0.9 },
      ], F.wallLit, F.outline, 0.5, 0.1);
    }
  }

  function signText(
    text: string,
    x: number,
    y: number,
    z: number,
    color: string,
    size = 5.5,
  ) {
    if (!ctx || camera.value.zoom < 0.6) return;
    const p = project(x, y, z);
    ctx.font = `800 ${Math.max(4, Math.round(size * camera.value.zoom))}px Inter, system-ui, sans-serif`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = color;
    ctx.fillText(text, p.x, p.y);
  }

  /**
   * Generic compound facade: white masses with ribbon glazing, blue TVRI
   * accents, a canopy at the entrance, and a flat or hipped roof.
   */
  function drawFacadeBuilding(b: SiteBuilding) {
    if (!ctx) return;
    activeRotation = b.rotation ? { x: b.x, y: b.y, rad: -b.rotation * Math.PI / 180 } : null;
    if (activeCapture) activeCapture.rotation = activeRotation;
    const faces: Face3D[] = [];
    const masses = facadeMasses(b);
    const labels: { text: string; x: number; y: number; z: number; color: string; size: number }[] = [];
    const isGpo = b.id === 'GPO';
    const isGor = b.id === 'BADMINTON' || b.style === 'hall';
    const isSmall = b.style === 'guard' || b.style === 'mushola';

    masses.forEach((m) => {
      if (isGpo) {
        // The GPO lobby faces the flagpole on the east side.
        drawGpoWing(faces, m, labels);
        return;
      }
      if (b.style === 'pavilion') {
        drawPavilion(faces, m);
        return;
      }
      const gableRoof = b.id === 'GPO' || b.id === 'MUSEUM' || b.id === 'KANTIN';
      drawFacadeMass(faces, m, {
        fins: b.id === 'STUDIO',
        entrance: !isSmall,
        hip: !gableRoof,
        gable: gableRoof,
        ribs: isGor || b.id === 'STUDIO',
        door: isSmall,
        // Museum, gudang utara, Gedung 3, dan kantin tidak punya kanopi asli.
        canopy: !['MUSEUM', 'GUDANG_1', 'GUDANG_2', 'GEDUNG_3', 'KANTIN'].includes(b.id),
        guard: b.style === 'guard',
      });
    });

    // Sign boards sit on the visible south wall, not floating in the air.
    if (isGpo) {
      quad(faces, [
        { x: b.x - 10, y: b.y + b.d / 2 + 0.16, z: b.h - 5.8 },
        { x: b.x + 10, y: b.y + b.d / 2 + 0.16, z: b.h - 5.8 },
        { x: b.x + 10, y: b.y + b.d / 2 + 0.16, z: b.h - 1.6 },
        { x: b.x - 10, y: b.y + b.d / 2 + 0.16, z: b.h - 1.6 },
      ], F.wallLit, F.accent, 0.7, 0.5);
    }
    if (isGor) {
      quad(faces, [
        { x: b.x - 9, y: b.y + b.d / 2 + 0.16, z: b.h - 5.4 },
        { x: b.x + 9, y: b.y + b.d / 2 + 0.16, z: b.h - 5.4 },
        { x: b.x + 9, y: b.y + b.d / 2 + 0.16, z: b.h - 1.4 },
        { x: b.x - 9, y: b.y + b.d / 2 + 0.16, z: b.h - 1.4 },
      ], F.wallLit, F.accent, 0.7, 0.5);
    }

    const sorted = faces
      .map((face) => {
        let sum = 0;
        for (const p of face.pts) sum += viewDepth(p.x, p.y, p.z);
        return { face, depth: sum / face.pts.length + (face.depthBias ?? 0) };
      })
      .sort((l, r) => l.depth - r.depth);

    const selected = selectedId.value === b.id;
    for (const { face } of sorted) {
      activeCapture?.faces.push(face);
      const path = pathOf(face.pts.map((p) => project(p.x, p.y, p.z)));
      ctx.fillStyle = face.fill;
      ctx.fill(path);
      if (face.stroke) {
        ctx.strokeStyle = face.stroke;
        ctx.lineWidth = face.lineWidth ?? 0.6;
        ctx.stroke(path);
      }
    }
    if (selected) {
      ctx.strokeStyle = palette.accent;
      ctx.lineWidth = 2;
      ctx.stroke(pathOf(facadeMasses(b)[0] ? [
        { x: b.x - b.w / 2, y: b.y - b.d / 2 },
        { x: b.x + b.w / 2, y: b.y - b.d / 2 },
        { x: b.x + b.w / 2, y: b.y + b.d / 2 },
        { x: b.x - b.w / 2, y: b.y + b.d / 2 },
      ].map((p) => project(p.x, p.y, 0.1)) : []));
    }

    if (isGpo) {
      // Garis biru tepi atap dan bargeboard pelana dari foto, digambar setelah
      // faces agar tetap terbaca sebagai garis di segala zoom (sama seperti mobile).
      const ov = 1.2;
      const zR = b.h + Math.min(8, Math.max(3, Math.min(b.w, b.d) * 0.3));
      ctx.strokeStyle = F.accent;
      ctx.lineWidth = Math.max(1.2, 1.4 * camera.value.zoom);
      ctx.stroke(pathOf([
        project(b.x - b.w / 2, b.y - b.d / 2, b.h),
        project(b.x + b.w / 2, b.y - b.d / 2, b.h),
        project(b.x + b.w / 2, b.y + b.d / 2, b.h),
        project(b.x - b.w / 2, b.y + b.d / 2, b.h),
      ]));
      activeCapture?.overlays.push({
        kind: 'line',
        pts: [
          { x: b.x - b.w / 2, y: b.y - b.d / 2, z: b.h },
          { x: b.x + b.w / 2, y: b.y - b.d / 2, z: b.h },
          { x: b.x + b.w / 2, y: b.y + b.d / 2, z: b.h },
          { x: b.x - b.w / 2, y: b.y + b.d / 2, z: b.h },
          { x: b.x - b.w / 2, y: b.y - b.d / 2, z: b.h },
        ],
        stroke: F.accent,
        width: 1.4,
      });
      ctx.lineWidth = Math.max(1.6, 2.0 * camera.value.zoom);
      for (const edgeY of [b.y - b.d / 2 - ov, b.y + b.d / 2 + ov]) {
        activeCapture?.overlays.push({
          kind: 'line',
          pts: [
            { x: b.x - b.w / 2 - ov, y: edgeY, z: b.h },
            { x: b.x, y: edgeY, z: zR },
            { x: b.x + b.w / 2 + ov, y: edgeY, z: b.h },
          ],
          stroke: F.accent,
          width: 2,
        });
        const pts = [
          project(b.x - b.w / 2 - ov, edgeY, b.h),
          project(b.x, edgeY, zR),
          project(b.x + b.w / 2 + ov, edgeY, b.h),
        ];
        ctx.beginPath();
        ctx.moveTo(pts[0].x, pts[0].y);
        ctx.lineTo(pts[1].x, pts[1].y);
        ctx.lineTo(pts[2].x, pts[2].y);
        ctx.stroke();
      }
    }

    for (const label of labels) {
      signText(label.text, label.x, label.y, label.z, label.color, label.size);
      activeCapture?.overlays.push({ kind: 'text', ...label });
    }
    const signY = b.y + b.d / 2 + 0.2;
    if (isGpo) {
      signText('TVRI', b.x, signY, b.h - 3.7, '#1e3a8a', 5.2);
      activeCapture?.overlays.push({
        kind: 'text', text: 'TVRI', x: b.x, y: signY, z: b.h - 3.7, color: '#1e3a8a', size: 5.2,
      });
    } else if (isGor) {
      signText('GOR', b.x, signY, b.h - 3.4, '#1e3a8a', 4.8);
      activeCapture?.overlays.push({
        kind: 'text', text: 'GOR', x: b.x, y: signY, z: b.h - 3.4, color: '#1e3a8a', size: 4.8,
      });
    }
    activeRotation = null;
  }

  /**
   * GPO entrance portico from the user's photo: a projecting floor-2 room
   * above the lobby balcony, its paired windows flanking the TVRI board,
   * a slotted white parapet, four ornamented columns, and a wide eave skirt
   * below the gable roof.
   */
  function drawGpoWing(
    faces: Face3D[],
    m: FacadeMass,
    labels: { text: string; x: number; y: number; z: number; color: string; size: number }[],
  ) {
    const xE = m.x + m.w / 2;
    const y0 = m.y - m.d / 2;
    const y1 = m.y + m.d / 2;
    const h = m.h;
    const signZ0 = h * 0.46;
    const signZ1 = h * 0.64;

    pushBox(faces, m.x, m.y, m.w / 2, m.d / 2, 0, h, {
      front: F.wallLit,
      back: F.wallShade,
      left: F.wall,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.6,
    });
    // Ground-floor recessed entrance on the east face.
    quad(faces, [
      { x: xE + 0.08, y: m.y - 9, z: 0 },
      { x: xE + 0.08, y: m.y + 9, z: 0 },
      { x: xE + 0.08, y: m.y + 9, z: signZ0 - 1.6 },
      { x: xE + 0.08, y: m.y - 9, z: signZ0 - 1.6 },
    ], F.glass, F.outline, 0.4, 0.45);
    // Projecting floor-2 room above the lobby balcony (photo): a bay that
    // sits on the balcony slab, narrower than the front, carrying the paired
    // windows and the TVRI board on its east face.
    pushBox(faces, xE + 2.75, m.y, 2.75, 23, signZ0 - 0.7, h - 1.2, {
      front: F.wall,
      back: F.wall,
      left: F.wallShade,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.5,
      depthBias: 0.32,
    });
    const bayWinZ0 = signZ0 + 3.4;
    const bayWinZ1 = h - 3.8;
    for (const side of [-1, 1] as const) {
      const gy = m.y + side * 15;
      quad(faces, [
        { x: xE + 5.62, y: gy - 5.5, z: bayWinZ0 },
        { x: xE + 5.62, y: gy + 5.5, z: bayWinZ0 },
        { x: xE + 5.62, y: gy + 5.5, z: bayWinZ1 },
        { x: xE + 5.62, y: gy - 5.5, z: bayWinZ1 },
      ], F.glass, F.accentDeep, 0.5, 0.48);
      quad(faces, [
        { x: xE + 5.68, y: gy - 0.55, z: bayWinZ0 },
        { x: xE + 5.68, y: gy + 0.55, z: bayWinZ0 },
        { x: xE + 5.68, y: gy + 0.55, z: bayWinZ1 },
        { x: xE + 5.68, y: gy - 0.55, z: bayWinZ1 },
      ], F.wallLit, undefined, 0.3, 0.52);
      const zMid = (bayWinZ0 + bayWinZ1) / 2;
      quad(faces, [
        { x: xE + 5.68, y: gy - 5.5, z: zMid - 0.55 },
        { x: xE + 5.68, y: gy + 5.5, z: zMid - 0.55 },
        { x: xE + 5.68, y: gy + 5.5, z: zMid + 0.55 },
        { x: xE + 5.68, y: gy - 5.5, z: zMid + 0.55 },
      ], F.wallLit, undefined, 0.3, 0.52);
      // Bay side window on the south/north cheek.
      const cheekY = m.y + side * 23.18;
      quad(faces, [
        { x: xE + 0.8, y: cheekY, z: bayWinZ0 },
        { x: xE + 4.9, y: cheekY, z: bayWinZ0 },
        { x: xE + 4.9, y: cheekY, z: bayWinZ1 },
        { x: xE + 0.8, y: cheekY, z: bayWinZ1 },
      ], F.glassLit, F.wallLit, 0.4, 0.45);
    }
    // Upper/lower east windows beyond the bay, so the wings are not blank.
    for (const [wy0, wy1] of [[y0 + 3, m.y - 26], [m.y + 26, y1 - 3]] as const) {
      quad(faces, [
        { x: xE + 0.1, y: wy0, z: signZ1 + 2 },
        { x: xE + 0.1, y: wy1, z: signZ1 + 2 },
        { x: xE + 0.1, y: wy1, z: h - 2.2 },
        { x: xE + 0.1, y: wy0, z: h - 2.2 },
      ], F.glassLit, F.wallLit, 0.4, 0.45);
      quad(faces, [
        { x: xE + 0.14, y: (wy0 + wy1) / 2 - 0.3, z: signZ1 + 2 },
        { x: xE + 0.14, y: (wy0 + wy1) / 2 + 0.3, z: signZ1 + 2 },
        { x: xE + 0.14, y: (wy0 + wy1) / 2 + 0.3, z: h - 2.2 },
        { x: xE + 0.14, y: (wy0 + wy1) / 2 - 0.3, z: h - 2.2 },
      ], F.wallLit, undefined, 0.3, 0.5);
      quad(faces, [
        { x: xE + 0.1, y: wy0, z: 2.5 },
        { x: xE + 0.1, y: wy1, z: 2.5 },
        { x: xE + 0.1, y: wy1, z: signZ0 - 3.5 },
        { x: xE + 0.1, y: wy0, z: signZ0 - 3.5 },
      ], F.glassLit, F.accent, 0.5, 0.45);
    }
    // South upper window band so the wing never reads as a blank white box.
    quad(faces, [
      { x: m.x - m.w / 2 + 2, y: y1 + 0.1, z: signZ1 + 2 },
      { x: m.x + m.w / 2 - 2, y: y1 + 0.1, z: signZ1 + 2 },
      { x: m.x + m.w / 2 - 2, y: y1 + 0.1, z: h - 2.2 },
      { x: m.x - m.w / 2 + 2, y: y1 + 0.1, z: h - 2.2 },
    ], F.glassLit, F.wallLit, 0.4, 0.45);
    for (let i = 1; i < 3; i++) {
      const wx = m.x - m.w / 2 + 2 + ((m.w - 4) * i) / 3;
      quad(faces, [
        { x: wx - 0.3, y: y1 + 0.14, z: signZ1 + 2 },
        { x: wx + 0.3, y: y1 + 0.14, z: signZ1 + 2 },
        { x: wx + 0.3, y: y1 + 0.14, z: h - 2.2 },
        { x: wx - 0.3, y: y1 + 0.14, z: h - 2.2 },
      ], F.wallLit, undefined, 0.3, 0.5);
    }
    // Narrow TVRI board centred on the room wall between the window pairs.
    quad(faces, [
      { x: xE + 5.66, y: m.y - 10.5, z: signZ0 + 2.6 },
      { x: xE + 5.66, y: m.y + 10.5, z: signZ0 + 2.6 },
      { x: xE + 5.66, y: m.y + 10.5, z: signZ0 + 7.6 },
      { x: xE + 5.66, y: m.y - 10.5, z: signZ0 + 7.6 },
    ], F.wallLit, F.accent, 0.7, 0.55);
    labels.push(
      { text: 'TVRI', x: xE + 5.8, y: m.y, z: signZ0 + 5.1, color: '#1e3a8a', size: 3.0 },
    );
    // Four white portico columns with blue ornaments, as in the photo: an
    // outer pair under the balcony corners and an inner pair by the door.
    for (const off of [-21, -12, 12, 21]) {
      const cy = m.y + off;
      pushBox(faces, xE + 7.8, cy, 1.5, 1.6, 0, signZ0 - 0.7, {
        front: F.wallLit,
        back: F.wallShade,
        left: F.wall,
        right: F.wallLit,
        stroke: F.outline,
        lineWidth: 0.45,
        depthBias: 0.35,
      });
      for (let k = 0; k < 3; k++) {
        const oy = cy + (k - 1) * 0.6;
        quad(faces, [
          { x: xE + 9.35, y: oy - 0.18, z: 1.2 },
          { x: xE + 9.35, y: oy + 0.18, z: 1.2 },
          { x: xE + 9.35, y: oy + 0.18, z: signZ0 - 1.4 },
          { x: xE + 9.35, y: oy - 0.18, z: signZ0 - 1.4 },
        ], F.accent, F.accentDeep, 0.25, 0.6);
      }
      quad(faces, [
        { x: xE + 9.35, y: cy - 0.4, z: 7.4 },
        { x: xE + 9.35, y: cy + 0.4, z: 7.4 },
        { x: xE + 9.35, y: cy - 0.4, z: 9.2 },
        { x: xE + 9.35, y: cy + 0.2, z: 9.2 },
      ], F.accent, undefined, 0.3, 0.6);
    }
    // Slab balkon lobby di bawah ruangan lantai 2, menjorok jauh seperti foto.
    pushBox(faces, xE + 4.75, m.y, 4.75, 23, signZ0 - 1.8, signZ0 - 0.7, {
      front: F.wallLit,
      back: F.wallShade,
      left: F.wall,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.45,
      depthBias: 0.4,
    });
    quad(faces, [
      { x: xE + 9.55, y: m.y - 22.6, z: signZ0 - 1.8 },
      { x: xE + 9.55, y: m.y + 22.6, z: signZ0 - 1.8 },
      { x: xE + 9.55, y: m.y + 22.6, z: signZ0 - 0.7 },
      { x: xE + 9.55, y: m.y - 22.6, z: signZ0 - 0.7 },
    ], F.accent, F.accentDeep, 0.3, 0.55);
    // Dentil kecil di bawah tepi depan slab balkon, terlihat pada foto close-up.
    for (let sy = -21; sy <= 21; sy += 3) {
      quad(faces, [
        { x: xE + 9.52, y: m.y + sy - 0.5, z: signZ0 - 2.75 },
        { x: xE + 9.52, y: m.y + sy + 0.5, z: signZ0 - 2.75 },
        { x: xE + 9.52, y: m.y + sy + 0.5, z: signZ0 - 1.8 },
        { x: xE + 9.52, y: m.y + sy - 0.5, z: signZ0 - 1.8 },
      ], F.wallLit, undefined, 0.3, 0.55);
    }
    // Parapet balkon di atas kanopi, seperti pada foto.
    pushBox(faces, xE + 9.2, m.y, 0.3, 23, signZ0 - 0.7, signZ0 + 2.5, {
      front: F.wallLit,
      back: F.wallShade,
      left: F.wall,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.45,
      depthBias: 0.5,
    });
    for (const side of [-1, 1] as const) {
      pushBox(faces, xE + 4.75, m.y + side * 23, 4.75, 0.3, signZ0 - 0.7, signZ0 + 2.5, {
        front: F.wallLit,
        back: F.wallShade,
        left: F.wall,
        right: F.wallLit,
        stroke: F.outline,
        lineWidth: 0.45,
        depthBias: 0.5,
      });
    }
    // Slot vertikal pada parapet balkon (depan dan kedua sisi), ciri khas
    // balkon GPO pada foto close-up.
    for (let sy = -20; sy <= 20; sy += 4) {
      quad(faces, [
        { x: xE + 9.56, y: m.y + sy - 0.55, z: signZ0 + 0.3 },
        { x: xE + 9.56, y: m.y + sy + 0.55, z: signZ0 + 0.3 },
        { x: xE + 9.56, y: m.y + sy + 0.55, z: signZ0 + 1.9 },
        { x: xE + 9.56, y: m.y + sy - 0.55, z: signZ0 + 1.9 },
      ], F.glass, undefined, 0.3, 0.6);
    }
    for (const side of [-1, 1] as const) {
      const slotY = m.y + side * 23.38;
      for (let sx = 1.8; sx <= 8.2; sx += 2.4) {
        quad(faces, [
          { x: xE + sx - 0.55, y: slotY, z: signZ0 + 0.3 },
          { x: xE + sx + 0.55, y: slotY, z: signZ0 + 0.3 },
          { x: xE + sx + 0.55, y: slotY, z: signZ0 + 1.9 },
          { x: xE + sx - 0.55, y: slotY, z: signZ0 + 1.9 },
        ], F.glass, undefined, 0.3, 0.6);
      }
    }
    // Banner kegiatan lebar tergantung di depan parapet balkon.
    quad(faces, [
      { x: xE + 9.85, y: m.y - 13, z: signZ0 - 2.2 },
      { x: xE + 9.85, y: m.y + 13, z: signZ0 - 2.2 },
      { x: xE + 9.85, y: m.y + 13, z: signZ0 + 2.8 },
      { x: xE + 9.85, y: m.y - 13, z: signZ0 + 2.8 },
    ], '#7dd3fc', F.accentDeep, 0.5, 0.6);
    // Balok segitiga biru di bawah tepi atap sisi timur dan kedua ujung pelana.
    for (const ty of [-24, -12, 0, 12, 24]) {
      quad(faces, [
        { x: xE + 0.12, y: m.y + ty - 0.8, z: h - 7.4 },
        { x: xE + 0.12, y: m.y + ty + 0.8, z: h - 7.4 },
        { x: xE + 10.8, y: m.y + ty + 0.8, z: h - 3.6 },
        { x: xE + 10.8, y: m.y + ty - 0.8, z: h - 3.6 },
      ], F.accent, F.accentDeep, 0.4, 0.5);
    }
    for (const tx of [-16, 0, 16]) {
      quad(faces, [
        { x: m.x + tx - 0.8, y: y1 + 1.2, z: h - 0.6 },
        { x: m.x + tx + 0.8, y: y1 + 1.2, z: h - 0.6 },
        { x: m.x + tx + 0.8, y: y1 + 0.1, z: h - 6.8 },
        { x: m.x + tx - 0.8, y: y1 + 0.1, z: h - 6.8 },
      ], F.accent, F.accentDeep, 0.4, 0.5);
      quad(faces, [
        { x: m.x + tx - 0.8, y: y0 - 1.2, z: h - 0.6 },
        { x: m.x + tx + 0.8, y: y0 - 1.2, z: h - 0.6 },
        { x: m.x + tx + 0.8, y: y0 - 0.1, z: h - 6.8 },
        { x: m.x + tx - 0.8, y: y0 - 0.1, z: h - 6.8 },
      ], F.accent, F.accentDeep, 0.4, 0.5);
    }
    // Gable roof, plus the wide dark eave skirt above the floor-2 room that
    // projects past the balcony front on blue braces (photo close-up).
    drawGableRoof(faces, m, h);
    quad(faces, [
      { x: xE - 1.2, y: m.y - 30, z: h - 0.6 },
      { x: xE + 11, y: m.y - 30, z: h - 3.4 },
      { x: xE + 11, y: m.y + 30, z: h - 3.4 },
      { x: xE - 1.2, y: m.y + 30, z: h - 0.6 },
    ], F.roofTop, F.outline, 0.5, 0.3);
    quad(faces, [
      { x: xE + 11.05, y: m.y - 30, z: h - 5.4 },
      { x: xE + 11.05, y: m.y + 30, z: h - 5.4 },
      { x: xE + 11.05, y: m.y + 30, z: h - 3.4 },
      { x: xE + 11.05, y: m.y - 30, z: h - 3.4 },
    ], F.accentDeep, F.outline, 0.4, 0.35);
  }

  /** Central balcony and gable of Studio from the reference photos: a deep
   *  upper balcony with a trapezoid fascia below tall centre windows, blue
   *  chevron braces at its corners, and the large TVRI gable above. Returns
   *  the sign-board centre so the caller can draw the TVRI text flat. */
  function drawStudioWing(faces: Face3D[], b: SiteBuilding) {
    const cx = b.x;
    const cy = b.y;
    const hw = b.w / 2;
    const hd = b.d / 2;
    const s = b.h / 48;
    const yGround = cy + hd * 0.86 + 0.35;
    const yUpper = cy + hd * 0.96 + 0.35;
    const yBalcony = cy + hd * 1.1;
    const yGable = cy + hd * 1.05;
    const balHalfTop = hw * 0.46;
    const balHalfBot = hw * 0.36;
    const zBalTop = 26 * s;
    const zBalBot = 19 * s;

    // Tall centre windows behind the balcony, with white mullions like the photo.
    quad(faces, [
      { x: cx - hw * 0.38, y: yUpper, z: 20.5 * s },
      { x: cx + hw * 0.38, y: yUpper, z: 20.5 * s },
      { x: cx + hw * 0.38, y: yUpper, z: 28.5 * s },
      { x: cx - hw * 0.38, y: yUpper, z: 28.5 * s },
    ], F.glass, F.outline, 0.4, 0.28);
    for (let i = 0; i <= 6; i++) {
      const mx = cx - hw * 0.38 + (hw * 0.76 * i) / 6;
      quad(faces, [
        { x: mx - 0.45, y: yUpper + 0.22, z: 20.5 * s },
        { x: mx + 0.45, y: yUpper + 0.22, z: 20.5 * s },
        { x: mx + 0.45, y: yUpper + 0.22, z: 28.5 * s },
        { x: mx - 0.45, y: yUpper + 0.22, z: 28.5 * s },
      ], F.wallLit, undefined, 0.3, 0.34);
    }

    // Recessed entrance and the two white columns carrying the balcony corners.
    quad(faces, [
      { x: cx - 6.5, y: yGround, z: 0 },
      { x: cx + 6.5, y: yGround, z: 0 },
      { x: cx + 6.5, y: yGround, z: 10.5 * s },
      { x: cx - 6.5, y: yGround, z: 10.5 * s },
    ], F.glass, F.outline, 0.4, 0.32);
    for (const side of [-1, 1] as const) {
      pushBox(faces, cx + side * balHalfBot, yBalcony - 3.2, 0.95, 0.95, 0, zBalBot, {
        front: F.wallLit,
        back: F.wallShade,
        left: F.wall,
        right: F.wallLit,
        stroke: F.outline,
        lineWidth: 0.45,
        depthBias: 0.3,
      });
    }

    // Balcony slab top, readable from above as a terrace strip south of the wall.
    quad(faces, [
      { x: cx - balHalfTop, y: yUpper - 1, z: zBalTop },
      { x: cx + balHalfTop, y: yUpper - 1, z: zBalTop },
      { x: cx + balHalfTop, y: yBalcony, z: zBalTop },
      { x: cx - balHalfTop, y: yBalcony, z: zBalTop },
    ], F.wall, F.outline, 0.5, 0.3);
    // Trapezoid front fascia: wide at the top, narrower at the bottom (photo).
    quad(faces, [
      { x: cx - balHalfTop, y: yBalcony, z: zBalTop },
      { x: cx + balHalfTop, y: yBalcony, z: zBalTop },
      { x: cx + balHalfBot, y: yBalcony - 2.2, z: zBalBot },
      { x: cx - balHalfBot, y: yBalcony - 2.2, z: zBalBot },
    ], F.wallLit, F.outline, 0.6, 0.45);
    // Blue trim line just under the fascia top edge.
    quad(faces, [
      { x: cx - balHalfTop + 0.8, y: yBalcony + 0.18, z: zBalTop - 1.1 * s },
      { x: cx + balHalfTop - 0.8, y: yBalcony + 0.18, z: zBalTop - 1.1 * s },
      { x: cx + balHalfTop - 0.8, y: yBalcony + 0.18, z: zBalTop },
      { x: cx - balHalfTop + 0.8, y: yBalcony + 0.18, z: zBalTop },
    ], F.accent, F.accentDeep, 0.4, 0.5);
    for (const side of [-1, 1] as const) {
      quad(faces, [
        { x: cx + side * balHalfTop, y: yUpper, z: zBalTop },
        { x: cx + side * balHalfTop, y: yBalcony, z: zBalTop },
        { x: cx + side * balHalfBot, y: yBalcony - 2.2, z: zBalBot },
        { x: cx + side * balHalfBot, y: yUpper, z: zBalBot },
      ], F.wall, F.outline, 0.5, 0.35);
    }
    // Sloped underside back to the wall.
    quad(faces, [
      { x: cx - balHalfBot, y: yBalcony - 2.2, z: zBalBot },
      { x: cx + balHalfBot, y: yBalcony - 2.2, z: zBalBot },
      { x: cx + balHalfBot, y: yUpper, z: zBalBot },
      { x: cx - balHalfBot, y: yUpper, z: zBalBot },
    ], F.wallShade, F.outline, 0.5, 0.12);
    // Event banner hanging on the balcony front, as in the photo.
    quad(faces, [
      { x: cx - hw * 0.24, y: yBalcony + 0.3, z: 20.2 * s },
      { x: cx + hw * 0.24, y: yBalcony + 0.3, z: 20.2 * s },
      { x: cx + hw * 0.24, y: yBalcony + 0.3, z: 25.2 * s },
      { x: cx - hw * 0.24, y: yBalcony + 0.3, z: 25.2 * s },
    ], '#f6a17c', '#c2410c', 0.5, 0.55);
    // Blue chevron braces flanking the balcony: down-out from the gable, then
    // down-in to the facade, forming the pointed knee struts in the photo.
    for (const side of [-1, 1] as const) {
      const kx = cx + side * (balHalfTop + 1.2);
      quad(faces, [
        { x: cx + side * hw * 0.16, y: yGable + 0.4, z: 35 * s },
        { x: cx + side * hw * 0.16, y: yGable + 0.4, z: 32.4 * s },
        { x: kx, y: yBalcony + 0.25, z: zBalTop + 0.8 },
        { x: kx, y: yBalcony + 0.25, z: zBalTop + 3.4 },
      ], F.accent, F.accentDeep, 0.5, 0.5);
      quad(faces, [
        { x: cx + side * hw * 0.22, y: yUpper + 1.2, z: 13 * s },
        { x: cx + side * hw * 0.22, y: yUpper + 1.2, z: 15.8 * s },
        { x: kx, y: yBalcony + 0.25, z: zBalTop + 0.8 },
        { x: kx, y: yBalcony + 0.25, z: zBalTop - 1.8 },
      ], F.accent, F.accentDeep, 0.5, 0.5);
    }

    // Large central gable over the balcony with blue bargeboards and the TVRI
    // sign board, projecting out of the main hipped roof as in the photo.
    const gableHalf = hw * 0.4;
    const gableBaseZ = 26.5 * s;
    const gableApexZ = 48 * s;
    for (const side of [-1, 1] as const) {
      quad(faces, [
        { x: cx + side * (gableHalf + 1.8), y: yGable - 0.25, z: gableBaseZ - 0.6 },
        { x: cx, y: yGable - 0.25, z: gableApexZ + 1.4 },
        { x: cx, y: yGable - hd * 0.22, z: gableApexZ - 6.5 * s },
        { x: cx + side * (gableHalf + 1.8), y: yGable - hd * 0.22, z: gableBaseZ + 3.5 * s },
      ], F.roofSide, 'rgba(28, 25, 23, 0.6)', 0.6, 0.18);
    }
    quad(faces, [
      { x: cx - gableHalf - 1.8, y: yGable - 0.1, z: gableBaseZ - 0.6 },
      { x: cx + gableHalf + 1.8, y: yGable - 0.1, z: gableBaseZ - 0.6 },
      { x: cx, y: yGable - 0.1, z: gableApexZ + 1.4 },
    ], F.accent, F.accentDeep, 0.6, 0.42);
    quad(faces, [
      { x: cx - gableHalf, y: yGable + 0.25, z: gableBaseZ },
      { x: cx + gableHalf, y: yGable + 0.25, z: gableBaseZ },
      { x: cx, y: yGable + 0.25, z: gableApexZ },
    ], F.wallLit, F.outline, 0.5, 0.48);
    quad(faces, [
      { x: cx - 9.5, y: yGable + 0.55, z: 34 * s },
      { x: cx + 9.5, y: yGable + 0.55, z: 34 * s },
      { x: cx + 9.5, y: yGable + 0.55, z: 39.5 * s },
      { x: cx - 9.5, y: yGable + 0.55, z: 39.5 * s },
    ], F.wallLit, F.accent, 0.6, 0.58);

    return { x: cx, y: yGable + 0.9, z: 36.8 * s };
  }

  function drawBuilding(b: SiteBuilding) {
    if (!ctx) return;
    if (b.style === 'studio_iconic') {
      drawStudioIconic(b);
      return;
    }
    if (b.style !== 'parking' && b.style !== 'court') {
      drawFacadeBuilding(b);
      return;
    }

    const halfW = b.w / 2;
    const halfD = b.d / 2;
    const base: Vec3[] = [
      { x: b.x - halfW, y: b.y - halfD, z: 0 },
      { x: b.x + halfW, y: b.y - halfD, z: 0 },
      { x: b.x + halfW, y: b.y + halfD, z: 0 },
      { x: b.x - halfW, y: b.y + halfD, z: 0 },
    ];
    const top: Vec3[] = base.map((p) => ({ x: p.x, y: p.y, z: b.h }));
    const selected = selectedId.value === b.id;
    const faces: Face3D[] = [{ pts: base, fill: palette.wall }];

    for (let i = 0; i < 4; i++) {
      const next = (i + 1) % 4;
      faces.push({
        pts: [base[i], base[next], top[next], top[i]],
        fill: palette.wall,
        stroke: palette.grid,
        lineWidth: 0.6,
      });
    }

    faces.push({
      pts: top,
      fill: b.style === 'parking' || b.style === 'court' ? palette.green : palette.roof,
      stroke: selected ? palette.accent : palette.grid,
      lineWidth: selected ? 2 : 1,
    });

    for (const face of faces) {
      activeCapture?.faces.push(face);
      const path = pathOf(face.pts.map((p) => project(p.x, p.y, p.z)));
      ctx.fillStyle = face.fill;
      ctx.fill(path);
      if (face.stroke) {
        ctx.strokeStyle = face.stroke;
        ctx.lineWidth = face.lineWidth ?? 0.6;
        ctx.stroke(path);
      }
    }
  }

  function drawTower() {
    if (!ctx) return;
    const { x, y, h } = TVRI_TOWER;
    const rBase = 5.5;
    const rTop = 2.2;
    const tiers = 4;
    for (let t = 0; t < tiers; t++) {
      const z0 = (h * t) / tiers;
      const z1 = (h * (t + 1)) / tiers;
      const r0 = rBase + ((rTop - rBase) * t) / tiers;
      const r1 = rBase + ((rTop - rBase) * (t + 1)) / tiers;
      const c0 = [
        project(x - r0, y - r0, z0),
        project(x + r0, y - r0, z0),
        project(x + r0, y + r0, z0),
        project(x - r0, y + r0, z0),
      ];
      const c1 = [
        project(x - r1, y - r1, z1),
        project(x + r1, y - r1, z1),
        project(x + r1, y + r1, z1),
        project(x - r1, y + r1, z1),
      ];
      ctx.strokeStyle = t % 2 === 0 ? palette.red : '#f8fafc';
      ctx.lineWidth = Math.max(1.1, 1.5 * camera.value.zoom);
      for (let i = 0; i < 4; i++) {
        const next = (i + 1) % 4;
        ctx.beginPath();
        ctx.moveTo(c0[i].x, c0[i].y);
        ctx.lineTo(c1[i].x, c1[i].y);
        ctx.lineTo(c1[next].x, c1[next].y);
        ctx.moveTo(c0[i].x, c0[i].y);
        ctx.lineTo(c1[next].x, c1[next].y);
        ctx.stroke();
      }
    }
    const towerTop = project(x, y, h);
    ctx.fillStyle = palette.red;
    ctx.beginPath();
    ctx.arc(towerTop.x, towerTop.y, 3.5, 0, Math.PI * 2);
    ctx.fill();
  }

  function drawFlag() {
    if (!ctx) return;
    const { x, y } = TVRI_FLAG;
    // White pyramidal pedestal base matching the front plaza monument
    const b0 = [
      project(x - 5.5, y - 5.5, 0),
      project(x + 5.5, y - 5.5, 0),
      project(x + 5.5, y + 5.5, 0),
      project(x - 5.5, y + 5.5, 0),
    ];
    const b1 = [
      project(x - 1.6, y - 1.6, 5),
      project(x + 1.6, y - 1.6, 5),
      project(x + 1.6, y + 1.6, 5),
      project(x - 1.6, y + 1.6, 5),
    ];
    ctx.fillStyle = '#0f172a';
    ctx.fill(pathOf(b0));
    for (let i = 0; i < 4; i++) {
      const next = (i + 1) % 4;
      const side = pathOf([b0[i], b0[next], b1[next], b1[i]]);
      ctx.fillStyle = i === 2 ? '#f8fafc' : '#e2e8f0';
      ctx.fill(side);
      ctx.strokeStyle = 'rgba(15,23,42,0.35)';
      ctx.lineWidth = 0.6;
      ctx.stroke(side);
    }

    const flagBase = project(x, y, 5);
    const flagTop = project(x, y, 28);
    ctx.strokeStyle = '#f8fafc';
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    ctx.moveTo(flagBase.x, flagBase.y);
    ctx.lineTo(flagTop.x, flagTop.y);
    ctx.stroke();

    // Red-and-white flag
    ctx.fillStyle = palette.red;
    ctx.beginPath();
    ctx.moveTo(flagTop.x, flagTop.y);
    ctx.lineTo(flagTop.x + 11, flagTop.y + 2);
    ctx.lineTo(flagTop.x + 11, flagTop.y + 5.5);
    ctx.lineTo(flagTop.x, flagTop.y + 3.5);
    ctx.closePath();
    ctx.fill();

    ctx.fillStyle = '#f8fafc';
    ctx.beginPath();
    ctx.moveTo(flagTop.x, flagTop.y + 3.5);
    ctx.lineTo(flagTop.x + 11, flagTop.y + 5.5);
    ctx.lineTo(flagTop.x + 11, flagTop.y + 9);
    ctx.lineTo(flagTop.x, flagTop.y + 7);
    ctx.closePath();
    ctx.fill();
  }

  function drawLabel(b: SiteBuilding) {
    if (!ctx || !showLabels.value) return;
    const labelZ = b.style === 'studio_iconic' ? b.h * 1.65 : b.h + 12;
    const p = project(b.x, b.y, labelZ);
    // Parking areas get a single "P" so their long names do not clutter the map.
  const name = b.style === 'parking' ? 'P' : buildingName(b, overrides.value);
    ctx.font = '600 11px Inter, system-ui, sans-serif';
    const metrics = ctx.measureText(name);
    const padX = 6;
    const w = Math.min(220, metrics.width + padX * 2);
    const h = 18;
    const x = p.x - w / 2;
    const y = p.y - h;
    const selected = selectedId.value === b.id;

    ctx.fillStyle = selected ? palette.accent : palette.roof;
    ctx.globalAlpha = 0.92;
    roundedRect(x, y, w, h, 6);
    ctx.fill();
    ctx.globalAlpha = 1;
    ctx.strokeStyle = selected ? palette.accent : palette.grid;
    ctx.lineWidth = 1;
    roundedRect(x, y, w, h, 6);
    ctx.stroke();

    ctx.fillStyle = selected ? '#fff' : palette.text;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    const text = metrics.width > 208 ? `${name.slice(0, 28)}…` : name;
    ctx.fillText(text, p.x, y + h / 2);

    hits.push({ id: b.id, x, y, w, h });
  }

  function roundedRect(x: number, y: number, w: number, h: number, r: number) {
    if (!ctx) return;
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.arcTo(x + w, y, x + w, y + h, r);
    ctx.arcTo(x + w, y + h, x, y + h, r);
    ctx.arcTo(x, y + h, x, y, r);
    ctx.arcTo(x, y, x + w, y, r);
    ctx.closePath();
  }

  function drawSatelliteTiles() {
    if (!ctx) return;
    const terrain = layer.value === 'terrain';
    if (terrain) ctx.filter = TERRAIN_FILTER;
    for (const tile of [...contextTiles, ...satelliteTiles]) {
      const tl = project(tile.topLeft.x, tile.topLeft.y, 0);
      const tr = project(tile.topRight.x, tile.topRight.y, 0);
      const bl = project(tile.bottomLeft.x, tile.bottomLeft.y, 0);
      const brX = bl.x + (tr.x - tl.x);
      const brY = bl.y + (tr.y - tl.y);
      const minX = Math.min(tl.x, tr.x, bl.x, brX);
      const maxX = Math.max(tl.x, tr.x, bl.x, brX);
      const minY = Math.min(tl.y, tr.y, bl.y, brY);
      const maxY = Math.max(tl.y, tr.y, bl.y, brY);
      if (maxX < 0 || minX > width || maxY < 0 || minY > height) continue;
      ctx.save();
      ctx.setTransform(
        dpr * (tr.x - tl.x),
        dpr * (tr.y - tl.y),
        dpr * (bl.x - tl.x),
        dpr * (bl.y - tl.y),
        dpr * tl.x,
        dpr * tl.y,
      );
      ctx.drawImage(tile.image, 0, 0, 1, 1);
      ctx.restore();
    }
    if (terrain) ctx.filter = 'none';
  }

  function draw() {
    if (!ctx || width === 0) return;
    hits = [];
    ctx.clearRect(0, 0, width, height);
    ctx.fillStyle = palette.bg;
    ctx.fillRect(0, 0, width, height);

    const imagery = layer.value !== 'schematic' && satelliteTiles.length > 0;
    if (imagery) {
      drawSatelliteTiles();
      // Latar konteks kota hanya dimuat saat kamera di-zoom out jauh.
      if (camera.value.zoom <= CONTEXT_LOAD_ZOOM) void loadContextTiles();
    } else {
    // Ground grid.
    ctx.strokeStyle = palette.grid;
    ctx.lineWidth = 1;
    for (let g = -300; g <= 300; g += 60) {
      const a = project(g, -340);
      const b = project(g, 320);
      ctx.beginPath();
      ctx.moveTo(a.x, a.y);
      ctx.lineTo(b.x, b.y);
      ctx.stroke();
      const c = project(-320, g);
      const d = project(320, g);
      ctx.beginPath();
      ctx.moveTo(c.x, c.y);
      ctx.lineTo(d.x, d.y);
      ctx.stroke();
    }

    // Plaza.
    for (const plaza of TVRI_PLAZAS) {
      ctx.fillStyle = palette.plaza;
      ctx.fill(pathOf(polygon(plaza)));
    }

    }
    const designVisible = !imagery || showDesign.value;
    if (designVisible) {
    // Roads.
    for (const road of TVRI_ROADS) {
      const pts = road.map((p) => project(p.x, p.y));
      ctx.strokeStyle = palette.road;
      ctx.lineWidth = 16 * camera.value.zoom;
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.beginPath();
      pts.forEach((p, i) => (i === 0 ? ctx!.moveTo(p.x, p.y) : ctx!.lineTo(p.x, p.y)));
      ctx.stroke();
      ctx.strokeStyle = palette.roadLine;
      ctx.lineWidth = 1.5;
      ctx.stroke();
    }

    // Buildings, tower, and flagpole sorted far-to-near along camera depth.
    const items: BuildingRenderItem[] = [
      ...TVRI_BUILDINGS.map((building) => ({
        kind: 'building' as const,
        depth: viewDepth(building.x, building.y, 0),
                                           building,
      })),
      { kind: 'tower' as const, depth: viewDepth(TVRI_TOWER.x, TVRI_TOWER.y, 0) },
      { kind: 'flag' as const, depth: viewDepth(TVRI_FLAG.x, TVRI_FLAG.y, 0) },
    ].sort(compareBuildingRenderItems);

    for (const item of items) {
      if (item.kind === 'building') {
        drawBuilding(item.building);
      } else if (item.kind === 'tower') {
        drawTower();
      } else {
        drawFlag();
      }
    }

    }
    // Labels drawn above structures so they stay readable and clickable.
    const labelOrder = [...TVRI_BUILDINGS].sort(
      (a, b) => viewDepth(a.x, a.y, 0) - viewDepth(b.x, b.y, 0),
    );
    for (const b of labelOrder) {
      drawLabel(b);
    }

    // Checkpoint pins.
    if (showCheckpoints.value) {
      for (const cp of TVRI_CHECKPOINTS) {
        const p = project(cp.x, cp.y, 14);
        ctx.fillStyle = palette.amber;
        ctx.beginPath();
        ctx.arc(p.x, p.y, 5, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = palette.bg;
        ctx.lineWidth = 1.5;
        ctx.stroke();
      }
    }
  }

  const dragging = ref(false);
  let dragMode: 'rotate' | 'pan' = 'rotate';
  let moved = 0;
  let last = { x: 0, y: 0 };

  function onPointerDown(event: PointerEvent) {
    dragging.value = true;
    moved = 0;
    last = { x: event.clientX, y: event.clientY };
    dragMode =
    event.shiftKey || event.button === 1 || event.button === 2 ? 'pan' : 'rotate';
    (event.target as HTMLElement).setPointerCapture?.(event.pointerId);
    event.preventDefault();
  }

  function onPointerMove(event: PointerEvent) {
    if (!dragging.value) return;
    const dx = event.clientX - last.x;
    const dy = event.clientY - last.y;
    moved += Math.abs(dx) + Math.abs(dy);
    last = { x: event.clientX, y: event.clientY };
    camera.value =
    dragMode === 'pan'
    ? panCamera(camera.value, dx, dy, width, height)
    : rotateCamera(camera.value, dx, dy, width, height);
    requestDraw();
  }

  /** Returns true when the pointer travelled little enough to count as a click. */
  function onPointerUp(): boolean {
    const clicked = dragging.value && moved < 4;
    dragging.value = false;
    requestDraw();
    return clicked;
  }

  // Zoom out maksimum sama seperti mobile: berhenti di framing penuh compound.
  function fitZoom(): number {
    if (!width || !height) return MIN_ZOOM;
    const spanX = TVRI_PLAN_BOUNDS.maxX - TVRI_PLAN_BOUNDS.minX;
    const spanY = TVRI_PLAN_BOUNDS.maxY - TVRI_PLAN_BOUNDS.minY;
    return Math.min(width / (spanX * 1.15), height / (spanY * 1.15));
  }

  function clampCam(next: MapCamera): MapCamera {
    // Zoom out boleh melewati framing compound agar latar konteks kota terlihat.
    return clampCamera(next, width, height, Math.min(fitZoom(), CONTEXT_MIN_ZOOM));
  }

  function onWheel(event: WheelEvent) {
    const factor = event.deltaY < 0 ? 1.12 : 1 / 1.12;
    camera.value = clampCam({ ...camera.value, zoom: camera.value.zoom * factor });
    requestDraw();
  }

  function rotate(delta: number) {
    camera.value = clampCam({ ...camera.value, yaw: camera.value.yaw + delta });
    requestDraw();
  }

  function zoom(factor: number) {
    camera.value = clampCam({ ...camera.value, zoom: camera.value.zoom * factor });
    requestDraw();
  }

  function toggleProjection() {
    const next = camera.value.is3D ? CAMERA_2D : CAMERA_3D;
    camera.value = clampCam({
      ...camera.value,
      is3D: next.is3D,
      yaw: next.yaw,
      pitch: next.pitch,
    });
    requestDraw();
  }

  function panBy(dx: number, dy: number) {
    camera.value = clampCam(panCamera(camera.value, dx, dy, width, height));
    requestDraw();
  }

  function focusBuilding(id: string) {
    const building = TVRI_BUILDINGS.find((b) => b.id === id);
    if (!building || !width) return;
    camera.value = clampCam(
      focusCamera(camera.value, building.x, building.y, building.h / 2, width, height, fitZoom()),
    );
    requestDraw();
  }

  function reset() {
    const base = { ...(camera.value.is3D ? CAMERA_3D : CAMERA_2D) };
    if (width && height) base.zoom = fitZoom();
    camera.value = clampCam(base);
    requestDraw();
  }

  function select(id: string) {
    selectedId.value = selectedId.value === id ? null : id;
    requestDraw();
  }

  async function loadTiles() {
    if (satelliteLoading.value || satelliteTiles.length > 0) return;
    satelliteLoading.value = true;
    satelliteUnavailable.value = false;
    requestDraw();
    try {
      satelliteTiles = await fetchSatelliteTiles();
      satelliteUnavailable.value = satelliteTiles.length === 0;
    } catch {
      satelliteUnavailable.value = true;
    } finally {
      satelliteLoading.value = false;
      requestDraw();
    }
  }

  /** Memuat latar konteks kota sekali; gagal jaringan dicoba lagi nanti. */
  async function loadContextTiles() {
    if (contextLoading || contextTiles.length > 0) return;
    if (Date.now() - contextAttemptAt < 15000) return;
    contextAttemptAt = Date.now();
    contextLoading = true;
    try {
      contextTiles = await fetchContextTiles();
    } catch {
      contextTiles = [];
    } finally {
      contextLoading = false;
      requestDraw();
    }
  }

  function toggleLayer() {
    layer.value = nextLayer(layer.value);
  }

  function toggleDesign() {
    showDesign.value = !showDesign.value;
  }

  watch([showLabels, showCheckpoints, showDesign, layer], () => {
    if (layer.value !== 'schematic') void loadTiles();
    requestDraw();
  });

  function refreshPalette() {
    palette = readPalette();
    requestDraw();
  }

  async function loadSettings() {
    try {
      const settings = await getSettings();
      overrides.value = settings.building_name_overrides ?? {};
    } catch {
      overrides.value = {};
    }
    requestDraw();
  }

  /** No-op 2D context so the painters can run headless while geometry is captured. */
  function makeDummyContext(): CanvasRenderingContext2D {
    const props: Record<string, unknown> = {};
    return new Proxy(props, {
      get(target, prop) {
        if (prop === 'measureText') return () => ({ width: 0 });
        if (prop in target) return target[prop as string];
        return () => undefined;
      },
      set(target, prop, value) {
        target[prop as string] = value;
        return true;
      },
    }) as unknown as CanvasRenderingContext2D;
  }

  /**
   * Rebuilds the exact 3D face geometry of every building without painting.
   * The WebGL renderer consumes this, so both renderers share one layout.
   */
  function captureScene(): CapturedBuilding[] {
    const previousCtx = ctx;
    const previousWidth = width;
    const previousHeight = height;
    ctx = makeDummyContext();
    if (!width || !height) {
      width = 1280;
      height = 800;
    }

    const items: BuildingRenderItem[] = [
      ...TVRI_BUILDINGS.map((building) => ({
        kind: 'building' as const,
        depth: viewDepth(building.x, building.y, 0),
        building,
      })),
      { kind: 'tower' as const, depth: viewDepth(TVRI_TOWER.x, TVRI_TOWER.y, 0) },
      { kind: 'flag' as const, depth: viewDepth(TVRI_FLAG.x, TVRI_FLAG.y, 0) },
    ].sort(compareBuildingRenderItems);

    const captured: CapturedBuilding[] = [];
    for (const item of items) {
      if (item.kind !== 'building') continue;
      const target: CapturedBuilding = {
        id: item.building.id,
        rotation: null,
        faces: [],
        overlays: [],
      };
      activeCapture = target;
      drawBuilding(item.building);
      activeCapture = null;
      captured.push(target);
    }

    ctx = previousCtx;
    width = previousWidth;
    height = previousHeight;
    return captured;
  }

  return {
    camera,
    overrides,
    selectedId,
    showLabels,
    showCheckpoints,
    layer,
    showDesign,
    satelliteLoading,
    satelliteUnavailable,
    dragging,
    hits: () => hits,
    // Konteks kota digambar lebih dulu agar compound menimpanya.
    tiles: () => [...contextTiles, ...satelliteTiles],
    loadContextTiles,
    palette: () => palette,
    viewport: () => ({ width, height, dpr }),
    setDrawHook,
    setViewport,
    requestDraw,
    draw,
    resize,
    captureScene,
    refreshPalette,
    loadSettings,
    onPointerDown,
    onPointerMove,
    onPointerUp,
    onWheel,
    rotate,
    zoom,
    toggleProjection,
    panBy,
    focusBuilding,
    reset,
    select,
    toggleLayer,
    toggleDesign,
    loadTiles,
    fitZoom,
    clampCam,
  };
}

/**
 * Canvas 2D painter for the compound map. Owns the DOM wiring; the geometry
 * itself comes from `createMapScene` so it can be reused by the WebGL renderer.
 */
export function useSiteMapCanvas() {
  const wrap = ref<HTMLDivElement | null>(null);
  const canvas = ref<HTMLCanvasElement | null>(null);
  const scene = createMapScene();
  let frame = 0;
  let observer: ResizeObserver | null = null;
  let themeObserver: MutationObserver | null = null;

  scene.setDrawHook(() => {
    if (frame) return;
    frame = requestAnimationFrame(() => {
      frame = 0;
      scene.draw();
    });
  });

  function resize() {
    if (!wrap.value || !canvas.value) return;
    scene.resize(wrap.value, canvas.value);
  }

  function onPointerUp(event: PointerEvent) {
    if (!scene.onPointerUp()) return;
    const rect = canvas.value?.getBoundingClientRect();
    if (!rect) return;
    const x = event.clientX - rect.left;
    const y = event.clientY - rect.top;
    const hit = scene
      .hits()
      .find((h) => x >= h.x && x <= h.x + h.w && y >= h.y && y <= h.y + h.h);
    scene.selectedId.value = hit?.id ?? null;
    scene.requestDraw();
  }

  onMounted(async () => {
    if (wrap.value) {
      observer = new ResizeObserver(resize);
      observer.observe(wrap.value);
    }
    themeObserver = new MutationObserver(() => scene.refreshPalette());
    themeObserver.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['data-theme'],
    });
    resize();
    await scene.loadSettings();
  });

  onBeforeUnmount(() => {
    observer?.disconnect();
    themeObserver?.disconnect();
    if (frame) cancelAnimationFrame(frame);
  });

  return {
    wrap,
    canvas,
    camera: scene.camera,
    overrides: scene.overrides,
    selectedId: scene.selectedId,
    showLabels: scene.showLabels,
    showCheckpoints: scene.showCheckpoints,
    layer: scene.layer,
    showDesign: scene.showDesign,
    satelliteLoading: scene.satelliteLoading,
    satelliteUnavailable: scene.satelliteUnavailable,
    dragging: scene.dragging,
    toggleLayer: scene.toggleLayer,
    toggleDesign: scene.toggleDesign,
    panBy: scene.panBy,
    focusBuilding: scene.focusBuilding,
    onPointerDown: scene.onPointerDown,
    onPointerMove: scene.onPointerMove,
    onPointerUp,
    onWheel: scene.onWheel,
    rotate: scene.rotate,
    zoom: scene.zoom,
    toggleProjection: scene.toggleProjection,
    reset: scene.reset,
    select: scene.select,
  };
}
