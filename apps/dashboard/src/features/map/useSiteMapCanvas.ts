import { onBeforeUnmount, onMounted, ref, watch } from 'vue';

import { getSettings } from '../../api/settings';
import {
  CAMERA_2D,
  CAMERA_3D,
  clampCamera,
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

/**
 * All canvas, camera, gesture, and drawing logic for the compound map. Kept in
 * one dedicated file so map changes never touch page layout or vice versa.
 */
export function useSiteMapCanvas() {
  const wrap = ref<HTMLDivElement | null>(null);
  const canvas = ref<HTMLCanvasElement | null>(null);
  const camera = ref<MapCamera>({ ...CAMERA_3D });
  const overrides = ref<Record<string, string>>({});
  const selectedId = ref<string | null>(null);
  const showLabels = ref(true);
  const showCheckpoints = ref(true);
  let ctx: CanvasRenderingContext2D | null = null;
  let observer: ResizeObserver | null = null;
  let themeObserver: MutationObserver | null = null;
  let frame = 0;
  let width = 0;
  let height = 0;
  let palette: Palette = readPalette();
  let hits: HitArea[] = [];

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

  function requestDraw() {
    if (frame) return;
    frame = requestAnimationFrame(() => {
      frame = 0;
      draw();
    });
  }

  function resize() {
    const element = wrap.value;
    const c = canvas.value;
    if (!element || !c) return;
    const dpr = window.devicePixelRatio || 1;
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

  function project(x: number, y: number, z = 0) {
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
   * protruding front car drop-off porte-cochère with triangular TVRI pediment.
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

    // 8. Merged front lobby wing (see parts in siteLayout.ts)
    drawStudioWing(faces, b);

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
    const crownCorners = [
      project(cx - wRoof2Top * 0.85, cy - dRoof2Top * 0.85, z6),
      project(cx + wRoof2Top * 0.85, cy - dRoof2Top * 0.85, z6),
      project(cx + wRoof2Top * 0.85, cy + dRoof2Top * 0.85, z6),
      project(cx - wRoof2Top * 0.85, cy + dRoof2Top * 0.85, z6),
    ];

    // Translucent royal blue pyramid panels + crisp blue frame struts
    for (let i = 0; i < 4; i++) {
      const next = (i + 1) % 4;
      const tri = pathOf([crownCorners[i], crownCorners[next], apexPt]);
      ctx.fillStyle = 'rgba(29, 78, 216, 0.35)';
      ctx.fill(tri);
      ctx.strokeStyle = C.blueBright;
      ctx.lineWidth = Math.max(1.1, 1.4 * camera.value.zoom);
      ctx.stroke(tri);
    }
    // Lightning rod spire
    ctx.strokeStyle = C.whiteLit;
    ctx.lineWidth = Math.max(1, 1.2 * camera.value.zoom);
    ctx.beginPath();
    ctx.moveTo(apexPt.x, apexPt.y);
    ctx.lineTo(spirePt.x, spirePt.y);
    ctx.stroke();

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

  function drawFacadeMass(
    faces: Face3D[],
    m: FacadeMass,
    options: { fins: boolean; entrance: boolean; hip: boolean; door: boolean },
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

    if (options.hip) {
      pushFrustum(faces, m.x, m.y, m.w / 2 + 0.8, m.d / 2 + 0.8, safeH, m.w * 0.34, m.d * 0.34, safeH + 5.6, {
        front: F.roofTop,
        back: F.roofSide,
        left: F.roofSide,
        right: F.roofSide,
        top: F.roofTop,
        stroke: 'rgba(28, 25, 23, 0.5)',
        lineWidth: 0.6,
      });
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
    const faces: Face3D[] = [];
    const masses = facadeMasses(b);
    const labels: { text: string; x: number; y: number; z: number; color: string; size: number }[] = [];
    const isGpo = b.id === 'GPO';
    const isGor = b.id === 'BADMINTON' || b.style === 'hall';
    const isSmall = b.style === 'guard' || b.style === 'mushola';

    masses.forEach((m) => {
      if (isGpo && m.h < b.h) {
        drawGpoWing(faces, m, labels);
        return;
      }
      drawFacadeMass(faces, m, {
        fins: isGpo || b.id === 'STUDIO',
        entrance: isGpo ? false : !isSmall,
        hip: isGor,
        door: isSmall,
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

    for (const label of labels) {
      signText(label.text, label.x, label.y, label.z, label.color, label.size);
    }
    const signY = b.y + b.d / 2 + 0.2;
    if (isGpo) {
      signText('TVRI', b.x, signY, b.h - 3.7, '#1e3a8a', 5.2);
    } else if (isGor) {
      signText('GOR', b.x, signY, b.h - 3.4, '#1e3a8a', 4.8);
    }
  }

  /**
   * GPO entrance portico from the user's photo: two white columns with blue
   * ornaments, a recessed glass door, the TVRI Jawa Tengah sign band, and a
   * full second-storey window band above it.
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
      { x: xE + 0.08, y: m.y - m.d * 0.3, z: 0 },
      { x: xE + 0.08, y: m.y + m.d * 0.3, z: 0 },
      { x: xE + 0.08, y: m.y + m.d * 0.3, z: signZ0 - 1.6 },
      { x: xE + 0.08, y: m.y - m.d * 0.3, z: signZ0 - 1.6 },
    ], F.glass, F.outline, 0.4, 0.45);
    // Second-floor window band.
    quad(faces, [
      { x: xE + 0.1, y: y0 + 2, z: signZ1 + 2 },
      { x: xE + 0.1, y: y1 - 2, z: signZ1 + 2 },
      { x: xE + 0.1, y: y1 - 2, z: h - 2.2 },
      { x: xE + 0.1, y: y0 + 2, z: h - 2.2 },
    ], F.glassLit, F.wallLit, 0.4, 0.45);
    for (let i = 1; i < 4; i++) {
      const wy = y0 + 2 + ((m.d - 4) * i) / 4;
      quad(faces, [
        { x: xE + 0.14, y: wy - 0.3, z: signZ1 + 2 },
        { x: xE + 0.14, y: wy + 0.3, z: signZ1 + 2 },
        { x: xE + 0.14, y: wy + 0.3, z: h - 2.2 },
        { x: xE + 0.14, y: wy - 0.3, z: h - 2.2 },
      ], F.wallLit, undefined, 0.3, 0.5);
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
    // White sign fascia with a blue frame.
    quad(faces, [
      { x: xE + 0.16, y: y0 + 0.6, z: signZ0 },
      { x: xE + 0.16, y: y1 - 0.6, z: signZ0 },
      { x: xE + 0.16, y: y1 - 0.6, z: signZ1 },
      { x: xE + 0.16, y: y0 + 0.6, z: signZ1 },
    ], F.wallLit, F.accent, 0.7, 0.55);
    labels.push(
      { text: 'TVRI', x: xE + 0.24, y: m.y - 0.6, z: (signZ0 + signZ1) / 2 + 0.5, color: '#1e3a8a', size: 2.6 },
      { text: 'JAWA TENGAH', x: xE + 0.24, y: m.y - 0.6, z: signZ0 + 1.1, color: '#1d4ed8', size: 1.15 },
    );
    // Two white portico columns with the blue ornament from the photo.
    for (const side of [-1, 1] as const) {
      const cy = m.y + side * (m.d / 2 - 3);
      pushBox(faces, xE + 1.4, cy, 1.5, 1.6, 0, signZ0 + 0.4, {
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
          { x: xE + 2.95, y: oy - 0.18, z: 1.2 },
          { x: xE + 2.95, y: oy + 0.18, z: 1.2 },
          { x: xE + 2.95, y: oy + 0.18, z: signZ0 - 1.4 },
          { x: xE + 2.95, y: oy - 0.18, z: signZ0 - 1.4 },
        ], F.accent, F.accentDeep, 0.25, 0.6);
      }
      quad(faces, [
        { x: xE + 3.0, y: cy - 0.4, z: 7.4 },
        { x: xE + 3.0, y: cy + 0.4, z: 7.4 },
        { x: xE + 3.0, y: cy - 0.4, z: 9.2 },
        { x: xE + 3.0, y: cy + 0.2, z: 9.2 },
      ], F.accent, undefined, 0.3, 0.6);
    }
    // Drop-off canopy under the sign.
    pushBox(faces, xE + 2.2, m.y, 2.2, m.d / 2 - 1, signZ0 - 1.8, signZ0 - 0.7, {
      front: F.wallLit,
      back: F.wallShade,
      left: F.wall,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.45,
      depthBias: 0.4,
    });
    quad(faces, [
      { x: xE + 3.05, y: y0 + 0.4, z: signZ0 - 0.4 },
      { x: xE + 3.05, y: y1 - 0.4, z: signZ0 - 0.4 },
      { x: xE + 3.05, y: y1 - 0.4, z: signZ1 - 1.2 },
      { x: xE + 3.05, y: y0 + 0.4, z: signZ1 - 1.2 },
    ], F.accent, F.accentDeep, 0.3, 0.55);
    // Flat roof.
    quad(faces, [
      { x: m.x - m.w / 2, y: y0, z: h },
      { x: m.x + m.w / 2, y: y0, z: h },
      { x: m.x + m.w / 2, y: y1, z: h },
      { x: m.x - m.w / 2, y: y1, z: h },
    ], F.roofTop, 'rgba(28, 25, 23, 0.5)', 0.7, 0.05);
  }

  /** Low merged lobby wing for Studio, replacing the old attached polygon. */
  function drawStudioWing(faces: Face3D[], b: SiteBuilding) {
    const part = b.parts?.[0];
    const m: FacadeMass = part
      ? { x: part.x, y: part.y, w: part.w, d: part.d, h: part.h }
      : { x: b.x, y: b.y + b.d / 2, w: b.w * 0.46, d: 18, h: 20 };
    const x0 = m.x - m.w / 2;
    const x1 = m.x + m.w / 2;
    const y1 = m.y + m.d / 2;

    pushBox(faces, m.x, m.y, m.w / 2, m.d / 2, 0, m.h, {
      front: F.wallLit,
      back: F.wallShade,
      left: F.wall,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.6,
    });
    // Two planted floor bands.
    southBand(faces, m, x0 + 2, x1 - 2, 4.2, 8.4, F.glassLit);
    southBand(faces, m, x0 + 2, x1 - 2, 13.4, 17.4, F.glassLit);
    for (const side of [-1, 1] as const) {
      sideBand(faces, m, side, m.y - m.d / 2 + 2, y1 - 2, 4.2, 8.4);
      sideBand(faces, m, side, m.y - m.d / 2 + 2, y1 - 2, 13.4, 17.4);
    }
    // Six blue ribs frame the glazed lobby front.
    for (let i = 0; i <= 5; i++) {
      const fx = x0 + 2.4 + ((m.w - 4.8) * i) / 5;
      southBand(faces, m, fx - 0.6, fx + 0.6, 0.6, m.h - 0.6, F.accent);
    }
    // Recessed entry and drop-off canopy.
    southBand(faces, m, m.x - 8, m.x + 8, 0, 8.2, F.glass);
    pushBox(faces, m.x, y1 + 2.6, 12, 2.6, 9.4, 10.4, {
      front: F.wallLit,
      back: F.wallShade,
      left: F.wall,
      right: F.wallLit,
      stroke: F.outline,
      lineWidth: 0.5,
    });
    quad(faces, [
      { x: m.x - 12.4, y: y1 + 5.2, z: 9.5 },
      { x: m.x + 12.4, y: y1 + 5.2, z: 9.5 },
      { x: m.x + 12.4, y: y1 + 5.2, z: 10.5 },
      { x: m.x - 12.4, y: y1 + 5.2, z: 10.5 },
    ], F.accent, F.accentDeep, 0.4, 0.4);
    // Low blue pediment with the TVRI badge above the wing, never a tall gable.
    quad(faces, [
      { x: m.x - 13, y: y1 + 0.2, z: m.h - 0.4 },
      { x: m.x + 13, y: y1 + 0.2, z: m.h - 0.4 },
      { x: m.x, y: y1 + 0.2, z: m.h + 8.6 },
    ], F.accent, F.accentDeep, 0.5, 0.5);
    quad(faces, [
      { x: m.x - 9.6, y: y1 + 0.3, z: m.h + 0.2 },
      { x: m.x + 9.6, y: y1 + 0.3, z: m.h + 0.2 },
      { x: m.x, y: y1 + 0.3, z: m.h + 5.6 },
    ], F.wallLit, F.outline, 0.4, 0.55);
    // Flat roof over the wing.
    quad(faces, [
      { x: x0, y: m.y - m.d / 2, z: m.h },
      { x: x1, y: m.y - m.d / 2, z: m.h },
      { x: x1, y: y1, z: m.h },
      { x: x0, y: y1, z: m.h },
    ], F.roofTop, 'rgba(28, 25, 23, 0.5)', 0.7, 0.05);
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
    const corners = [
      { x: b.x - halfW, y: b.y - halfD },
      { x: b.x + halfW, y: b.y - halfD },
      { x: b.x + halfW, y: b.y + halfD },
      { x: b.x - halfW, y: b.y + halfD },
    ];
    const base = polygon(corners, 0);
    const top = polygon(corners, b.h);
    const selected = selectedId.value === b.id;

    ctx.fillStyle = palette.wall;
    ctx.fill(pathOf(base));

    for (let i = 0; i < 4; i++) {
      const next = (i + 1) % 4;
      const face = pathOf([base[i], base[next], top[next], top[i]]);
      ctx.fillStyle = palette.wall;
      ctx.fill(face);
      ctx.strokeStyle = palette.grid;
      ctx.lineWidth = 0.6;
      ctx.stroke(face);
    }

    const roof = pathOf(top);
    ctx.fillStyle =
    b.style === 'parking' || b.style === 'court'
    ? `${palette.green}33`
    : palette.roof;
    ctx.fill(roof);
    ctx.strokeStyle = selected ? palette.accent : palette.grid;
    ctx.lineWidth = selected ? 2 : 1;
    ctx.stroke(roof);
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

  function draw() {
    if (!ctx || width === 0) return;
    hits = [];
    ctx.clearRect(0, 0, width, height);
    ctx.fillStyle = palette.bg;
    ctx.fillRect(0, 0, width, height);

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
    type RenderItem =
    | { kind: 'building'; depth: number; building: SiteBuilding }
    | { kind: 'tower'; depth: number }
    | { kind: 'flag'; depth: number };

    const items: RenderItem[] = [
      ...TVRI_BUILDINGS.map((building) => ({
        kind: 'building' as const,
        depth: viewDepth(building.x, building.y, 0),
                                           building,
      })),
      { kind: 'tower' as const, depth: viewDepth(TVRI_TOWER.x, TVRI_TOWER.y, 0) },
      { kind: 'flag' as const, depth: viewDepth(TVRI_FLAG.x, TVRI_FLAG.y, 0) },
    ].sort((a, b) => a.depth - b.depth);

    for (const item of items) {
      if (item.kind === 'building') {
        drawBuilding(item.building);
      } else if (item.kind === 'tower') {
        drawTower();
      } else {
        drawFlag();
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

  function onPointerUp(event: PointerEvent) {
    if (dragging.value && moved < 4) {
      const rect = canvas.value?.getBoundingClientRect();
      if (rect) {
        const x = event.clientX - rect.left;
        const y = event.clientY - rect.top;
        const hit = hits.find(
          (h) => x >= h.x && x <= h.x + h.w && y >= h.y && y <= h.y + h.h,
        );
        selectedId.value = hit?.id ?? null;
      }
    }
    dragging.value = false;
    requestDraw();
  }

  function onWheel(event: WheelEvent) {
    const factor = event.deltaY < 0 ? 1.12 : 1 / 1.12;
    camera.value = clampCamera(
      { ...camera.value, zoom: camera.value.zoom * factor },
      width,
      height,
    );
    requestDraw();
  }

  function rotate(delta: number) {
    camera.value = clampCamera(
      { ...camera.value, yaw: camera.value.yaw + delta },
      width,
      height,
    );
    requestDraw();
  }

  function zoom(factor: number) {
    camera.value = clampCamera(
      { ...camera.value, zoom: camera.value.zoom * factor },
      width,
      height,
    );
    requestDraw();
  }

  function toggleProjection() {
    const next = camera.value.is3D ? CAMERA_2D : CAMERA_3D;
    camera.value = {
      ...camera.value,
      is3D: next.is3D,
      yaw: next.yaw,
      pitch: next.pitch,
    };
    requestDraw();
  }

  function reset() {
    camera.value = { ...(camera.value.is3D ? CAMERA_3D : CAMERA_2D) };
    requestDraw();
  }

  function select(id: string) {
    selectedId.value = selectedId.value === id ? null : id;
    requestDraw();
  }

  watch([showLabels, showCheckpoints], requestDraw);

  onMounted(async () => {
    if (wrap.value) {
      observer = new ResizeObserver(resize);
      observer.observe(wrap.value);
    }
    themeObserver = new MutationObserver(() => {
      palette = readPalette();
      requestDraw();
    });
    themeObserver.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['data-theme'],
    });
    resize();
    try {
      const settings = await getSettings();
      overrides.value = settings.building_name_overrides ?? {};
      requestDraw();
    } catch {
      overrides.value = {};
    }
  });

  onBeforeUnmount(() => {
    observer?.disconnect();
    themeObserver?.disconnect();
    if (frame) cancelAnimationFrame(frame);
  });

    return {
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
    };
}
