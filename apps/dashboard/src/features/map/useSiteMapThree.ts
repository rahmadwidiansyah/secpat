import { onBeforeUnmount, onMounted, ref, watch } from 'vue';
import * as THREE from 'three';

import { projectPoint } from './mapProjection';
import { CONTEXT_LOAD_ZOOM, TERRAIN_FILTER } from './satelliteTiles';
import {
  TVRI_BUILDINGS,
  TVRI_CHECKPOINTS,
  TVRI_FLAG,
  TVRI_PLAZAS,
  TVRI_ROADS,
  TVRI_TOWER,
  buildingName,
} from './siteLayout';
import {
  createMapScene,
  type SceneBuilding,
  type SceneOverlay,
  type SceneVec3,
} from './useSiteMapCanvas';

type ScenePalette = {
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

type Bucket = {
  geometries: THREE.BufferGeometry[];
  materials: THREE.Material[];
  textures: THREE.Texture[];
};

const GROUND_Z = -0.5;
const ROAD_WIDTH = 16;
const ROAD_LINE_WIDTH = 1.6;
const CHECKPOINT_Z = 14;
const MAX_PIXEL_RATIO = 1.5;
const VIEW_DISTANCE = 4000;

function makeBucket(): Bucket {
  return { geometries: [], materials: [], textures: [] };
}

function disposeBucket(bucket: Bucket) {
  for (const geometry of bucket.geometries) geometry.dispose();
  for (const material of bucket.materials) material.dispose();
  for (const texture of bucket.textures) texture.dispose();
  bucket.geometries.length = 0;
  bucket.materials.length = 0;
  bucket.textures.length = 0;
}

function parseColor(css: string, backdrop: THREE.Color): THREE.Color {
  const value = css.trim();
  const match = value.match(/^rgba?\(([^)]+)\)$/i);
  if (!match) {
    const color = new THREE.Color();
    try {
      color.setStyle(value);
    } catch {
      color.set(0xffffff);
    }
    return color;
  }
  const parts = match[1].split(',').map((part) => Number.parseFloat(part.trim()));
  const alpha = parts.length > 3 && Number.isFinite(parts[3]) ? parts[3] : 1;
  const channels = {
    r: (parts[0] ?? 255) / 255,
    g: (parts[1] ?? 255) / 255,
    b: (parts[2] ?? 255) / 255,
  };
  if (alpha < 1) {
    // Canvas composites translucent colours in sRGB, not in linear space.
    const under = backdrop.getRGB({ r: 0, g: 0, b: 0 }, THREE.SRGBColorSpace);
    channels.r = channels.r * alpha + under.r * (1 - alpha);
    channels.g = channels.g * alpha + under.g * (1 - alpha);
    channels.b = channels.b * alpha + under.b * (1 - alpha);
  }
  return new THREE.Color().setRGB(channels.r, channels.g, channels.b, THREE.SRGBColorSpace);
}

function parseRgb(css: string): THREE.Color {
  const match = css.trim().match(/^rgba?\(([^)]+)\)$/i);
  if (!match) {
    const color = new THREE.Color();
    try {
      color.setStyle(css.trim());
    } catch {
      color.set(0xffffff);
    }
    return color;
  }
  const parts = match[1].split(',').map((part) => Number.parseFloat(part.trim()));
  return new THREE.Color().setRGB(
    (parts[0] ?? 255) / 255,
    (parts[1] ?? 255) / 255,
    (parts[2] ?? 255) / 255,
    THREE.SRGBColorSpace,
  );
}

function toRgba(css: string, alpha: number): string {
  const value = css.trim();
  const hex = value.match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i);
  if (hex) {
    const raw = hex[1].length === 3 ? hex[1].split('').map((part) => part + part).join('') : hex[1];
    const r = Number.parseInt(raw.slice(0, 2), 16);
    const g = Number.parseInt(raw.slice(2, 4), 16);
    const b = Number.parseInt(raw.slice(4, 6), 16);
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
  }
  const rgb = value.match(/^rgba?\(([^)]+)\)$/i);
  if (rgb) {
    const parts = rgb[1].split(',').map((part) => Number.parseFloat(part.trim()));
    return `rgba(${parts[0] ?? 0}, ${parts[1] ?? 0}, ${parts[2] ?? 0}, ${alpha})`;
  }
  return value;
}

function rotatePoint(point: SceneVec3, rotation: SceneBuilding['rotation']): THREE.Vector3 {
  if (!rotation) return new THREE.Vector3(point.x, point.y, point.z);
  const dx = point.x - rotation.x;
  const dy = point.y - rotation.y;
  const cos = Math.cos(rotation.rad);
  const sin = Math.sin(rotation.rad);
  return new THREE.Vector3(
    rotation.x + dx * cos - dy * sin,
    rotation.y + dx * sin + dy * cos,
    point.z,
  );
}

/**
 * WebGL renderer for the compound map. It consumes the same captured geometry
 * as the canvas painter, so building footprints, heights, and facade details
 * are pixel-for-pixel the same layout - only the rasterisation moves to the GPU.
 */
export function useSiteMapThree() {
  const wrap = ref<HTMLDivElement | null>(null);
  const canvas = ref<HTMLCanvasElement | null>(null);
  const scene = createMapScene();

  let renderer: THREE.WebGLRenderer | null = null;
  let world: THREE.Scene | null = null;
  let view: THREE.OrthographicCamera | null = null;
  let baseGroup: THREE.Group | null = null;
  let designGroup: THREE.Group | null = null;
  let gridGroup: THREE.Group | null = null;
  let plazaGroup: THREE.Group | null = null;
  let tileGroup: THREE.Group | null = null;
  let highlightGroup: THREE.Group | null = null;
  let flagBillboard: THREE.Object3D | null = null;
  let checkpointGroup: THREE.Group | null = null;
  let towerCap: THREE.Sprite | null = null;
  const checkpointPins: THREE.Sprite[] = [];
  let frame = 0;
  let width = 0;
  let height = 0;
  let captured: SceneBuilding[] = [];
  let hitBoxes: { id: string; box: THREE.Box3 }[] = [];
  let palette: ScenePalette = scene.palette() as ScenePalette;
  let tileSignature = '';
  let highlightZoom = 0;

  const staticBucket = makeBucket();
  const tileBucket = makeBucket();
  const highlightBucket = makeBucket();
  const labelButtons = new Map<string, HTMLButtonElement>();
  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();
  const hitPoint = new THREE.Vector3();
  let observer: ResizeObserver | null = null;
  let themeObserver: MutationObserver | null = null;

  function requestRender() {
    if (frame) return;
    frame = requestAnimationFrame(() => {
      frame = 0;
      renderFrame();
    });
  }

  function syncCamera() {
    if (!view || !width || !height) return;
    const cam = scene.camera.value;
    const zoom = cam.zoom;
    const halfW = width / (2 * zoom);
    const halfH = height / (2 * zoom);
    // The canvas projection mirrors x, so the frustum is flipped to match it.
    view.left = halfW;
    view.right = -halfW;
    view.top = halfH;
    view.bottom = -halfH;
    view.near = 1;
    view.far = VIEW_DISTANCE * 2;

    const sinYaw = Math.sin(cam.yaw);
    const cosYaw = Math.cos(cam.yaw);
    const sinPitch = Math.sin(cam.pitch);
    const cosPitch = Math.cos(cam.pitch);
    const right = new THREE.Vector3(cosYaw, -sinYaw, 0);
    const up = new THREE.Vector3(-sinYaw * sinPitch, -cosYaw * sinPitch, cosPitch);
    const forward = new THREE.Vector3(
      -sinYaw * cosPitch,
      -cosYaw * cosPitch,
      -sinPitch,
    );
    // The canvas projects +panX to the right; the flipped frustum inverts the
    // camera's local x axis, so the pan offset is applied negated.
    const target = new THREE.Vector3()
      .addScaledVector(right, -cam.panX / zoom)
      .addScaledVector(up, cam.panY / zoom);

    view.up.copy(up);
    view.position.copy(target).addScaledVector(forward, -VIEW_DISTANCE);
    view.lookAt(target);
    view.updateProjectionMatrix();
    view.updateMatrixWorld();
  }

  function updateLabels() {
    const cam = scene.camera.value;
    for (const building of TVRI_BUILDINGS) {
      const button = labelButtons.get(building.id);
      if (!button) continue;
      if (!scene.showLabels.value) {
        button.style.display = 'none';
        continue;
      }
      const labelZ = building.style === 'studio_iconic' ? building.h * 1.65 : building.h + 12;
      const point = projectPoint(building.x, building.y, labelZ, cam, width, height);
      const offscreen =
        point.x < -180 || point.x > width + 180 || point.y < -80 || point.y > height + 80;
      button.style.display = offscreen ? 'none' : '';
      button.style.transform =
        `translate3d(${Math.round(point.x)}px, ${Math.round(point.y)}px, 0) translate(-50%, -100%)`;
      const text = building.style === 'parking' ? 'P' : buildingName(building, scene.overrides.value);
      if (button.textContent !== text) button.textContent = text;
      const selected = scene.selectedId.value === building.id;
      // Same fill/border/text as the canvas label so switching renderers is invisible.
      button.style.background = selected ? palette.accent : toRgba(palette.roof, 0.92);
      button.style.color = selected ? '#fff' : palette.text;
      button.style.borderColor = selected ? palette.accent : palette.grid;
    }
  }

  function renderFrame() {
    if (!renderer || !world || !view || !width || !height) return;
    syncCamera();
    const zoom = scene.camera.value.zoom;
    if (flagBillboard) {
      flagBillboard.quaternion.copy(view.quaternion);
      flagBillboard.scale.set(11 / zoom, 9 / zoom, 1);
    }
    for (const pin of checkpointPins) pin.scale.set(10 / zoom, 10 / zoom, 1);
    if (towerCap) towerCap.scale.set(7 / zoom, 7 / zoom, 1);
    updateLabels();
    renderer.render(world, view);
  }

  function pushFan(
    target: { positions: number[]; colors: number[] },
    points: THREE.Vector3[],
    color: THREE.Color,
  ) {
    for (let index = 1; index < points.length - 1; index += 1) {
      for (const point of [points[0], points[index], points[index + 1]]) {
        target.positions.push(point.x, point.y, point.z);
        target.colors.push(color.r, color.g, color.b);
      }
    }
  }

  function pushSegment(
    target: { positions: number[]; colors: number[] },
    from: THREE.Vector3,
    to: THREE.Vector3,
    color: THREE.Color,
  ) {
    target.positions.push(from.x, from.y, from.z, to.x, to.y, to.z);
    target.colors.push(color.r, color.g, color.b, color.r, color.g, color.b);
  }

  function makeSolidMesh(
    data: { positions: number[]; colors: number[] },
    bucket: Bucket,
    options: {
      transparent?: boolean;
      opacity?: number;
      depthWrite?: boolean;
      depthTest?: boolean;
    } = {},
  ): THREE.Mesh | null {
    if (!data.positions.length) return null;
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute('position', new THREE.Float32BufferAttribute(data.positions, 3));
    geometry.setAttribute('color', new THREE.Float32BufferAttribute(data.colors, 3));
    bucket.geometries.push(geometry);
    const material = new THREE.MeshBasicMaterial({
      vertexColors: true,
      side: THREE.DoubleSide,
      transparent: options.transparent ?? false,
      opacity: options.opacity ?? 1,
      depthWrite: options.depthWrite ?? true,
      depthTest: options.depthTest ?? true,
      // Faces sit behind their own outline so the crisp edges stay visible.
      polygonOffset: true,
      polygonOffsetFactor: 1,
      polygonOffsetUnits: 1,
    });
    bucket.materials.push(material);
    return new THREE.Mesh(geometry, material);
  }

  function makeLines(data: { positions: number[]; colors: number[] }, bucket: Bucket) {
    if (!data.positions.length) return null;
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute('position', new THREE.Float32BufferAttribute(data.positions, 3));
    geometry.setAttribute('color', new THREE.Float32BufferAttribute(data.colors, 3));
    bucket.geometries.push(geometry);
    const material = new THREE.LineBasicMaterial({ vertexColors: true });
    bucket.materials.push(material);
    return new THREE.LineSegments(geometry, material);
  }

  function makeDiscTexture(fill: string, ring: string): THREE.Texture | null {
    if (typeof document === 'undefined') return null;
    const size = 64;
    const surface = document.createElement('canvas');
    surface.width = size;
    surface.height = size;
    const context = surface.getContext('2d');
    if (!context) return null;
    context.fillStyle = fill;
    context.beginPath();
    context.arc(size / 2, size / 2, 26, 0, Math.PI * 2);
    context.fill();
    context.strokeStyle = ring;
    context.lineWidth = 6;
    context.stroke();
    const texture = new THREE.CanvasTexture(surface);
    texture.colorSpace = THREE.SRGBColorSpace;
    staticBucket.textures.push(texture);
    return texture;
  }

  function makeTextPlane(
    text: string,
    color: string,
    size: number,
    bucket: Bucket,
  ): THREE.Mesh | null {
    if (typeof document === 'undefined') return null;
    const fontSize = 96;
    const padding = 18;
    const probe = document.createElement('canvas').getContext('2d');
    if (!probe) return null;
    const font = `800 ${fontSize}px Inter, system-ui, sans-serif`;
    probe.font = font;
    const textWidth = Math.max(1, Math.ceil(probe.measureText(text).width));
    const surface = document.createElement('canvas');
    surface.width = textWidth + padding * 2;
    surface.height = fontSize + padding * 2;
    const context = surface.getContext('2d');
    if (!context) return null;
    context.font = font;
    context.fillStyle = color;
    context.textAlign = 'center';
    context.textBaseline = 'middle';
    context.fillText(text, surface.width / 2, surface.height / 2);

    const texture = new THREE.CanvasTexture(surface);
    texture.colorSpace = THREE.SRGBColorSpace;
    // The plane is rotated so its normal points south; flip so the text reads.
    texture.center.set(0.5, 0.5);
    texture.repeat.y = -1;
    bucket.textures.push(texture);

    const aspect = surface.width / surface.height;
    const geometry = new THREE.PlaneGeometry(size * aspect, size);
    bucket.geometries.push(geometry);
    const material = new THREE.MeshBasicMaterial({
      map: texture,
      transparent: true,
      depthWrite: false,
      side: THREE.DoubleSide,
    });
    bucket.materials.push(material);
    const mesh = new THREE.Mesh(geometry, material);
    mesh.rotation.x = -Math.PI / 2;
    return mesh;
  }

  function addOverlay(
    overlay: SceneOverlay,
    rotation: SceneBuilding['rotation'],
    edges: { positions: number[]; colors: number[] },
    glow: { positions: number[]; colors: number[] },
    group: THREE.Group,
    bucket: Bucket,
    bg: THREE.Color,
  ) {
    if (overlay.kind === 'text') {
      const mesh = makeTextPlane(overlay.text, overlay.color, overlay.size, bucket);
      if (mesh) {
        mesh.position.set(overlay.x, overlay.y + 0.2, overlay.z);
        group.add(mesh);
      }
      return;
    }
    const points = overlay.pts.map((point) => rotatePoint(point, rotation));
    if (overlay.kind === 'poly') {
      const fill = parseRgb(overlay.fill ?? '#38bdf8');
      pushFan(glow, points, fill);
      if (overlay.stroke) {
        const stroke = parseColor(overlay.stroke, fill);
        for (let index = 0; index < points.length; index += 1) {
          pushSegment(edges, points[index], points[(index + 1) % points.length], stroke);
        }
      }
      return;
    }
    const stroke = parseColor(overlay.stroke, bg);
    for (let index = 0; index < points.length - 1; index += 1) {
      pushSegment(edges, points[index], points[index + 1], stroke);
    }
  }

  function buildDesign(): THREE.Group {
    const group = new THREE.Group();
    const bg = parseColor(palette.bg, new THREE.Color(0x000000));
    const solid = { positions: [] as number[], colors: [] as number[] };
    const edges = { positions: [] as number[], colors: [] as number[] };
    const glow = { positions: [] as number[], colors: [] as number[] };
    hitBoxes = [];

    for (const building of captured) {
      const box = new THREE.Box3();
      for (const face of building.faces) {
        const points = face.pts.map((point) => rotatePoint(point, building.rotation));
        const fill = parseColor(face.fill, bg);
        for (const point of points) box.expandByPoint(point);
        pushFan(solid, points, fill);
        if (face.stroke) {
          const stroke = parseColor(face.stroke, fill);
          for (let index = 0; index < points.length; index += 1) {
            pushSegment(edges, points[index], points[(index + 1) % points.length], stroke);
          }
        }
      }
      if (!box.isEmpty()) hitBoxes.push({ id: building.id, box });
      for (const overlay of building.overlays) {
        addOverlay(overlay, building.rotation, edges, glow, group, staticBucket, bg);
      }
    }

    const mesh = makeSolidMesh(solid, staticBucket);
    if (mesh) group.add(mesh);
    const lines = makeLines(edges, staticBucket);
    if (lines) group.add(lines);
    const glowMesh = makeSolidMesh(glow, staticBucket, {
      transparent: true,
      opacity: 0.55,
      depthWrite: false,
    });
    if (glowMesh) {
      glowMesh.renderOrder = 3;
      group.add(glowMesh);
    }

    group.add(buildTower());
    group.add(buildFlag());

    return group;
  }

  function buildTower(): THREE.Group {
    const group = new THREE.Group();
    const { x, y, h } = TVRI_TOWER;
    const rBase = 5.5;
    const rTop = 2.2;
    const tiers = 4;
    const edges = { positions: [] as number[], colors: [] as number[] };
    for (let tier = 0; tier < tiers; tier += 1) {
      const z0 = (h * tier) / tiers;
      const z1 = (h * (tier + 1)) / tiers;
      const r0 = rBase + ((rTop - rBase) * tier) / tiers;
      const r1 = rBase + ((rTop - rBase) * (tier + 1)) / tiers;
      const color = new THREE.Color(tier % 2 === 0 ? palette.red : '#f8fafc');
      const low = [
        new THREE.Vector3(x - r0, y - r0, z0),
        new THREE.Vector3(x + r0, y - r0, z0),
        new THREE.Vector3(x + r0, y + r0, z0),
        new THREE.Vector3(x - r0, y + r0, z0),
      ];
      const high = [
        new THREE.Vector3(x - r1, y - r1, z1),
        new THREE.Vector3(x + r1, y - r1, z1),
        new THREE.Vector3(x + r1, y + r1, z1),
        new THREE.Vector3(x - r1, y + r1, z1),
      ];
      for (let index = 0; index < 4; index += 1) {
        const next = (index + 1) % 4;
        pushSegment(edges, low[index], high[index], color);
        pushSegment(edges, low[index], high[next], color);
        pushSegment(edges, high[index], high[next], color);
      }
    }
    const lines = makeLines(edges, staticBucket);
    if (lines) group.add(lines);

    const capTexture = makeDiscTexture(palette.red, palette.red);
    if (capTexture) {
      const capMaterial = new THREE.SpriteMaterial({
        map: capTexture,
        depthTest: false,
        depthWrite: false,
        transparent: true,
        // The mirrored frustum reverses sprite quad winding; culling drops them.
        side: THREE.DoubleSide,
      });
      staticBucket.materials.push(capMaterial);
      const cap = new THREE.Sprite(capMaterial);
      cap.position.set(x, y, h);
      cap.renderOrder = 21;
      group.add(cap);
      towerCap = cap;
    }
    return group;
  }

  function buildFlag(): THREE.Group {
    const group = new THREE.Group();
    const { x, y } = TVRI_FLAG;
    const bg = parseColor(palette.bg, new THREE.Color(0x000000));
    const base = [
      new THREE.Vector3(x - 5.5, y - 5.5, 0),
      new THREE.Vector3(x + 5.5, y - 5.5, 0),
      new THREE.Vector3(x + 5.5, y + 5.5, 0),
      new THREE.Vector3(x - 5.5, y + 5.5, 0),
    ];
    const top = [
      new THREE.Vector3(x - 1.6, y - 1.6, 5),
      new THREE.Vector3(x + 1.6, y - 1.6, 5),
      new THREE.Vector3(x + 1.6, y + 1.6, 5),
      new THREE.Vector3(x - 1.6, y + 1.6, 5),
    ];
    const solid = { positions: [] as number[], colors: [] as number[] };
    const edges = { positions: [] as number[], colors: [] as number[] };
    pushFan(solid, [...base].reverse(), parseColor('#0f172a', bg));
    for (let index = 0; index < 4; index += 1) {
      const next = (index + 1) % 4;
      pushFan(
        solid,
        [base[index], base[next], top[next], top[index]],
        parseColor(index === 2 ? '#f8fafc' : '#e2e8f0', bg),
      );
      pushSegment(edges, base[index], base[next], parseColor('rgba(15,23,42,0.35)', bg));
    }
    const pedestal = makeSolidMesh(solid, staticBucket);
    if (pedestal) group.add(pedestal);
    const lines = makeLines(edges, staticBucket);
    if (lines) group.add(lines);

    const pole = { positions: [] as number[], colors: [] as number[] };
    pushSegment(
      pole,
      new THREE.Vector3(x, y, 5),
      new THREE.Vector3(x, y, 28),
      new THREE.Color('#f8fafc'),
    );
    const poleLines = makeLines(pole, staticBucket);
    if (poleLines) group.add(poleLines);

    // Screen-space flag like the canvas: 11x9 px hanging from the pole top.
    const billboard = new THREE.Group();
    billboard.position.set(x, y, 28);
    const flagSurface = document.createElement('canvas');
    flagSurface.width = 44;
    flagSurface.height = 36;
    const flagContext = flagSurface.getContext('2d');
    if (flagContext) {
      flagContext.fillStyle = palette.red;
      flagContext.beginPath();
      flagContext.moveTo(0, 0);
      flagContext.lineTo(44, 8);
      flagContext.lineTo(44, 22);
      flagContext.lineTo(0, 14);
      flagContext.closePath();
      flagContext.fill();
      flagContext.fillStyle = '#f8fafc';
      flagContext.beginPath();
      flagContext.moveTo(0, 14);
      flagContext.lineTo(44, 22);
      flagContext.lineTo(44, 36);
      flagContext.lineTo(0, 28);
      flagContext.closePath();
      flagContext.fill();
    }
    const flagTexture = new THREE.CanvasTexture(flagSurface);
    flagTexture.colorSpace = THREE.SRGBColorSpace;
    staticBucket.textures.push(flagTexture);
    const flagGeometry = new THREE.PlaneGeometry(1, 1);
    staticBucket.geometries.push(flagGeometry);
    const flagMaterial = new THREE.MeshBasicMaterial({
      map: flagTexture,
      transparent: true,
      depthWrite: false,
      side: THREE.DoubleSide,
    });
    staticBucket.materials.push(flagMaterial);
    const flag = new THREE.Mesh(flagGeometry, flagMaterial);
    flag.position.set(0.5, -0.5, 0);
    billboard.add(flag);
    group.add(billboard);
    flagBillboard = billboard;

    return group;
  }

  function buildGrid(): THREE.Group {
    const group = new THREE.Group();
    const data = { positions: [] as number[], colors: [] as number[] };
    const color = parseColor(palette.grid, parseColor(palette.bg, new THREE.Color(0x000000)));
    for (let line = -300; line <= 300; line += 60) {
      pushSegment(
        data,
        new THREE.Vector3(line, -340, 0.02),
        new THREE.Vector3(line, 320, 0.02),
        color,
      );
      pushSegment(
        data,
        new THREE.Vector3(-320, line, 0.02),
        new THREE.Vector3(320, line, 0.02),
        color,
      );
    }
    const lines = makeLines(data, staticBucket);
    if (lines) group.add(lines);
    return group;
  }

  function buildPlazas(): THREE.Group {
    const group = new THREE.Group();
    const bg = parseColor(palette.bg, new THREE.Color(0x000000));
    const color = parseColor(palette.plaza, bg);
    const data = { positions: [] as number[], colors: [] as number[] };
    for (const plaza of TVRI_PLAZAS) {
      pushFan(
        data,
        plaza.map((point) => new THREE.Vector3(point.x, point.y, 0.03)),
        color,
      );
    }
    const mesh = makeSolidMesh(data, staticBucket);
    if (mesh) group.add(mesh);
    return group;
  }

  function buildRoads(): THREE.Group {
    const group = new THREE.Group();
    const bg = parseColor(palette.bg, new THREE.Color(0x000000));
    const surface = { positions: [] as number[], colors: [] as number[] };
    const center = { positions: [] as number[], colors: [] as number[] };
    const roadColor = parseColor(palette.road, bg);
    const lineColor = parseColor(palette.roadLine, bg);
    const half = ROAD_WIDTH / 2;
    const halfLine = ROAD_LINE_WIDTH / 2;

    for (const road of TVRI_ROADS) {
      for (let index = 0; index < road.length; index += 1) {
        const from = road[index];
        const to = road[index + 1];
        if (!to) break;
        const dx = to.x - from.x;
        const dy = to.y - from.y;
        const length = Math.hypot(dx, dy) || 1;
        const nx = (-dy / length) * half;
        const ny = (dx / length) * half;
        pushFan(
          surface,
          [
            new THREE.Vector3(from.x - nx, from.y - ny, 0.04),
            new THREE.Vector3(to.x - nx, to.y - ny, 0.04),
            new THREE.Vector3(to.x + nx, to.y + ny, 0.04),
            new THREE.Vector3(from.x + nx, from.y + ny, 0.04),
          ],
          roadColor,
        );
        const lx = (-dy / length) * halfLine;
        const ly = (dx / length) * halfLine;
        pushFan(
          center,
          [
            new THREE.Vector3(from.x - lx, from.y - ly, 0.05),
            new THREE.Vector3(to.x - lx, to.y - ly, 0.05),
            new THREE.Vector3(to.x + lx, to.y + ly, 0.05),
            new THREE.Vector3(from.x + lx, from.y + ly, 0.05),
          ],
          lineColor,
        );
      }
      // Round joints, matching the canvas line caps.
      for (const point of road) {
        const disc: THREE.Vector3[] = [];
        for (let step = 0; step < 14; step += 1) {
          const angle = (step / 14) * Math.PI * 2;
          disc.push(
            new THREE.Vector3(
              point.x + Math.cos(angle) * half,
              point.y + Math.sin(angle) * half,
              0.04,
            ),
          );
        }
        pushFan(surface, disc, roadColor);
      }
    }

    const mesh = makeSolidMesh(surface, staticBucket);
    if (mesh) group.add(mesh);
    const lineMesh = makeSolidMesh(center, staticBucket);
    if (lineMesh) group.add(lineMesh);
    return group;
  }

  function buildCheckpoints(): THREE.Group {
    const group = new THREE.Group();
    const texture = makeDiscTexture(palette.amber, palette.bg);
    if (!texture) return group;
    const material = new THREE.SpriteMaterial({
      map: texture,
      depthTest: false,
      depthWrite: false,
      transparent: true,
      // The mirrored frustum reverses sprite quad winding; culling drops them.
      side: THREE.DoubleSide,
    });
    staticBucket.materials.push(material);
    for (const checkpoint of TVRI_CHECKPOINTS) {
      const pin = new THREE.Sprite(material);
      pin.position.set(checkpoint.x, checkpoint.y, CHECKPOINT_Z);
      pin.renderOrder = 20;
      group.add(pin);
      checkpointPins.push(pin);
    }
    return group;
  }

  function clearGroup(group: THREE.Group | null) {
    if (!group) return;
    group.clear();
  }

  function rebuildStatic() {
    if (!world) return;
    if (baseGroup) world.remove(baseGroup);
    clearGroup(baseGroup);
    clearGroup(designGroup);
    clearGroup(gridGroup);
    clearGroup(plazaGroup);
    disposeBucket(staticBucket);
    flagBillboard = null;
    checkpointGroup = null;
    towerCap = null;
    checkpointPins.length = 0;

    palette = scene.palette() as ScenePalette;
    captured = scene.captureScene();

    baseGroup = new THREE.Group();
    const ground = new THREE.Mesh(
      new THREE.PlaneGeometry(4000, 4000),
      new THREE.MeshBasicMaterial({
        color: parseColor(palette.bg, new THREE.Color(0x000000)),
      }),
    );
    staticBucket.geometries.push(ground.geometry);
    staticBucket.materials.push(ground.material as THREE.Material);
    ground.position.z = GROUND_Z;
    baseGroup.add(ground);

    gridGroup = buildGrid();
    baseGroup.add(gridGroup);
    plazaGroup = buildPlazas();
    baseGroup.add(plazaGroup);

    designGroup = new THREE.Group();
    designGroup.add(buildRoads());
    designGroup.add(buildDesign());
    baseGroup.add(designGroup);
    checkpointGroup = buildCheckpoints();
    baseGroup.add(checkpointGroup);

    world.add(baseGroup);
    applyLayerVisibility();
  }

  function rebuildTiles() {
    if (!world) return;
    if (tileGroup) world.remove(tileGroup);
    clearGroup(tileGroup);
    disposeBucket(tileBucket);
    tileGroup = new THREE.Group();

    const tiles = scene.tiles();
    const terrain = scene.layer.value === 'terrain';
    for (const tile of tiles) {
      const tl = new THREE.Vector3(tile.topLeft.x, tile.topLeft.y, 0.08);
      const tr = new THREE.Vector3(tile.topRight.x, tile.topRight.y, 0.08);
      const bl = new THREE.Vector3(tile.bottomLeft.x, tile.bottomLeft.y, 0.08);
      const br = new THREE.Vector3().copy(tr).add(bl).sub(tl);
      const geometry = new THREE.BufferGeometry();
      geometry.setAttribute(
        'position',
        new THREE.Float32BufferAttribute(
          [
            tl.x, tl.y, tl.z, bl.x, bl.y, bl.z, br.x, br.y, br.z,
            tl.x, tl.y, tl.z, br.x, br.y, br.z, tr.x, tr.y, tr.z,
          ],
          3,
        ),
      );
      geometry.setAttribute(
        'uv',
        new THREE.Float32BufferAttribute([0, 1, 0, 0, 1, 0, 0, 1, 1, 0, 1, 1], 2),
      );
      tileBucket.geometries.push(geometry);

      let texture: THREE.Texture;
      if (terrain && typeof document !== 'undefined') {
        // Same CSS filter the canvas applies to imagery in terrain mode.
        const surface = document.createElement('canvas');
        surface.width = tile.image.naturalWidth || tile.image.width;
        surface.height = tile.image.naturalHeight || tile.image.height;
        const context = surface.getContext('2d');
        if (context) {
          context.filter = TERRAIN_FILTER;
          context.drawImage(tile.image, 0, 0);
        }
        const filtered = new THREE.CanvasTexture(surface);
        filtered.colorSpace = THREE.SRGBColorSpace;
        texture = filtered;
      } else {
        const raw = new THREE.Texture(tile.image);
        raw.colorSpace = THREE.SRGBColorSpace;
        raw.needsUpdate = true;
        texture = raw;
      }
      tileBucket.textures.push(texture);

      const material = new THREE.MeshBasicMaterial({ map: texture });
      tileBucket.materials.push(material);
      tileGroup.add(new THREE.Mesh(geometry, material));
    }

    world.add(tileGroup);
    applyLayerVisibility();
  }

  function applyLayerVisibility() {
    const imagery = scene.layer.value !== 'schematic' && scene.tiles().length > 0;
    if (gridGroup) gridGroup.visible = !imagery;
    if (plazaGroup) plazaGroup.visible = !imagery;
    if (designGroup) designGroup.visible = !imagery || scene.showDesign.value;
    if (checkpointGroup) checkpointGroup.visible = scene.showCheckpoints.value;
    if (tileGroup) tileGroup.visible = imagery;
  }

  function rebuildHighlight() {
    if (!highlightGroup) return;
    clearGroup(highlightGroup);
    disposeBucket(highlightBucket);
    const selected = scene.selectedId.value;
    if (!selected) return;
    const building = TVRI_BUILDINGS.find((entry) => entry.id === selected);
    if (!building) return;
    // Mirror the canvas selection ring: studio glows along its roof eave,
    // every other footprint is outlined on the ground plane.
    const studio = building.style === 'studio_iconic';
    const z = studio ? (29 * building.h) / 48 : 0.1;
    const spread = studio ? 1.05 : 1;
    const hx = (building.w / 2) * spread;
    const hy = (building.d / 2) * spread;
    // 2 screen pixels wide, so the ring keeps the canvas weight at any zoom.
    const zoom = scene.camera.value.zoom || 1;
    highlightZoom = zoom;
    const thickness = 2 / zoom;
    const outer: [number, number][] = [
      [-hx, -hy],
      [hx, -hy],
      [hx, hy],
      [-hx, hy],
    ];
    const inner: [number, number][] = [
      [-hx + thickness, -hy + thickness],
      [hx - thickness, -hy + thickness],
      [hx - thickness, hy - thickness],
      [-hx + thickness, hy - thickness],
    ];
    const color = parseColor(palette.accent, new THREE.Color(0x000000));
    const data = { positions: [] as number[], colors: [] as number[] };
    for (let index = 0; index < 4; index += 1) {
      const next = (index + 1) % 4;
      pushFan(
        data,
        [
          new THREE.Vector3(outer[index][0], outer[index][1], z),
          new THREE.Vector3(outer[next][0], outer[next][1], z),
          new THREE.Vector3(inner[next][0], inner[next][1], z),
          new THREE.Vector3(inner[index][0], inner[index][1], z),
        ],
        color,
      );
    }
    const mesh = makeSolidMesh(data, highlightBucket, {
      transparent: true,
      opacity: 0.92,
      depthWrite: false,
      depthTest: false,
    });
    if (!mesh) return;
    mesh.renderOrder = 30;
    highlightGroup.add(mesh);
  }

  function createLabels() {
    const host = wrap.value;
    if (!host) return;
    for (const button of labelButtons.values()) button.remove();
    labelButtons.clear();
    checkpointPins.length = 0;
    for (const building of TVRI_BUILDINGS) {
      const button = document.createElement('button');
      button.type = 'button';
      button.dataset.buildingId = building.id;
      button.textContent =
        building.style === 'parking' ? 'P' : buildingName(building, scene.overrides.value);
      Object.assign(button.style, {
        position: 'absolute',
        top: '0',
        left: '0',
        boxSizing: 'border-box',
        height: '18px',
        maxWidth: '220px',
        padding: '0 6px',
        borderRadius: '6px',
        border: '1px solid',
        font: '600 11px Inter, system-ui, sans-serif',
        lineHeight: '16px',
        whiteSpace: 'nowrap',
        overflow: 'hidden',
        textOverflow: 'ellipsis',
        cursor: 'pointer',
        userSelect: 'none',
        willChange: 'transform',
      });
      button.addEventListener('click', (event) => {
        event.stopPropagation();
        scene.select(building.id);
      });
      host.appendChild(button);
      labelButtons.set(building.id, button);
    }
  }

  function pick(clientX: number, clientY: number): string | null {
    const element = canvas.value;
    if (!element || !view) return null;
    const rect = element.getBoundingClientRect();
    if (!rect.width || !rect.height) return null;
    pointer.x = ((clientX - rect.left) / rect.width) * 2 - 1;
    pointer.y = -((clientY - rect.top) / rect.height) * 2 + 1;
    raycaster.setFromCamera(pointer, view);
    let best: { id: string; distance: number } | null = null;
    for (const entry of hitBoxes) {
      const point = raycaster.ray.intersectBox(entry.box, hitPoint);
      if (!point) continue;
      const distance = raycaster.ray.origin.distanceTo(point);
      if (!best || distance < best.distance) best = { id: entry.id, distance };
    }
    return best?.id ?? null;
  }

  function onPointerUp(event: PointerEvent) {
    if (!scene.onPointerUp()) return;
    scene.selectedId.value = pick(event.clientX, event.clientY);
    scene.requestDraw();
  }

  function resize() {
    const host = wrap.value;
    if (!host || !renderer) return;
    width = host.clientWidth;
    height = Math.max(420, host.clientHeight);
    if (!width || !height) return;
    // Pin the CSS box like the canvas painter does; otherwise the canvas
    // attribute height feeds back into the wrap height and never settles.
    renderer.setSize(width, height);
    // Camera clamping and hit-test math live in the shared scene.
    scene.setViewport(width, height);
    requestRender();
  }

  onMounted(async () => {
    const element = canvas.value;
    const host = wrap.value;
    if (!element || !host) return;

    palette = scene.palette() as ScenePalette;
    renderer = new THREE.WebGLRenderer({
      canvas: element,
      antialias: true,
      alpha: false,
      powerPreference: 'low-power',
    });
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, MAX_PIXEL_RATIO));

    world = new THREE.Scene();
    world.background = new THREE.Color(parseColor(palette.bg, new THREE.Color(0x000000)));

    view = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, VIEW_DISTANCE * 2);

    highlightGroup = new THREE.Group();
    world.add(highlightGroup);

    rebuildStatic();
    rebuildHighlight();
    createLabels();
    scene.setDrawHook(requestRender);

    observer = new ResizeObserver(resize);
    observer.observe(host);
    themeObserver = new MutationObserver(() => {
      palette = scene.palette() as ScenePalette;
      if (world?.background instanceof THREE.Color) {
        world.background.set(parseColor(palette.bg, new THREE.Color(0x000000)));
      }
      rebuildStatic();
      rebuildHighlight();
      requestRender();
    });
    themeObserver.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['data-theme'],
    });

    resize();
    await scene.loadSettings();
    createLabels();
    updateLabels();
    requestRender();
  });

  watch(
    [
      scene.layer,
      scene.satelliteLoading,
      scene.showDesign,
      scene.showLabels,
      scene.showCheckpoints,
      scene.selectedId,
      scene.overrides,
    ],
    () => {
      const signature = `${scene.layer.value}:${scene.tiles().length}`;
      if (signature !== tileSignature) {
        tileSignature = signature;
        if (scene.tiles().length > 0) rebuildTiles();
      }
      applyLayerVisibility();
      rebuildHighlight();
      updateLabels();
      requestRender();
    },
  );

  watch(
    () => scene.camera.value,
    () => {
      // Zoom out jauh memicu latar konteks kota.
      if (scene.camera.value.zoom <= CONTEXT_LOAD_ZOOM) {
        void scene.loadContextTiles();
      }
      // The selection ring is a fixed screen width, so it is rebuilt on zoom.
      if (scene.selectedId.value && scene.camera.value.zoom !== highlightZoom) {
        rebuildHighlight();
      }
      requestRender();
    },
    { deep: true },
  );

  onBeforeUnmount(() => {
    observer?.disconnect();
    themeObserver?.disconnect();
    if (frame) cancelAnimationFrame(frame);
    for (const button of labelButtons.values()) button.remove();
    labelButtons.clear();
    disposeBucket(staticBucket);
    disposeBucket(tileBucket);
    disposeBucket(highlightBucket);
    world?.clear();
    renderer?.dispose();
    renderer = null;
    world = null;
    view = null;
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
