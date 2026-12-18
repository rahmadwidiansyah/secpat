export type MapLayer = 'schematic' | 'satellite' | 'terrain';

export function nextLayer(layer: MapLayer): MapLayer {
  return layer === 'schematic' ? 'satellite' : layer === 'satellite' ? 'terrain' : 'schematic';
}

/** Filter canvas untuk mode medan: desaturasi ke arah hijau-coklat (paritas tint mobile). */
export const TERRAIN_FILTER = 'sepia(0.35) hue-rotate(45deg) saturate(0.75) brightness(0.98)';

export const SATELLITE_ATTRIBUTION = '© Esri, Maxar, Earthstar Geographics';

/** Bounds rencana compound, sama dengan bounds layout mobile. */
export const TVRI_PLAN_BOUNDS = { minX: -240, minY: -320, maxX: 240, maxY: 320 };

/** Affine plan ke WGS84 dari layout mobile (geo di tvri_jateng_site.json). */
const GEO = {
  lat0: -7.0388978,
  latPerX: 9.7144e-08,
  latPerY: -3.69379e-06,
  lng0: 110.48745,
  lngPerX: 3.81368e-06,
  lngPerY: -6.14977e-08,
};

export function geoFromPlan(x: number, y: number): { latitude: number; longitude: number } {
  return {
    latitude: GEO.lat0 + GEO.latPerX * x + GEO.latPerY * y,
    longitude: GEO.lng0 + GEO.lngPerX * x + GEO.lngPerY * y,
  };
}

export function planFromGeo(latitude: number, longitude: number): { x: number; y: number } {
  const det = GEO.latPerX * GEO.lngPerY - GEO.latPerY * GEO.lngPerX;
  const dLat = latitude - GEO.lat0;
  const dLng = longitude - GEO.lng0;
  return {
    x: (dLat * GEO.lngPerY - GEO.latPerY * dLng) / det,
    y: (GEO.latPerX * dLng - dLat * GEO.lngPerX) / det,
  };
}

export const SATELLITE_ZOOM = 19;
export const SATELLITE_MAX_TILES = 40;

/** Latar konteks kota di sekitar compound, dimuat hanya saat zoom out. */
export const CONTEXT_ZOOM = 13;
export const CONTEXT_MAX_TILES = 260;
/** Ambang zoom kamera untuk mulai memuat latar konteks. */
export const CONTEXT_LOAD_ZOOM = 0.15;
/** Batas zoom out terendah agar area konteks bisa dijangkau. */
export const CONTEXT_MIN_ZOOM = 0.01;
/** Area Semarang, Demak, dan sekitarnya (derajat WGS84). */
export const CONTEXT_GEO_BOUNDS = {
  north: -6.8,
  south: -7.3,
  west: 110.2,
  east: 110.8,
};

const TILE_URL =
  'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

export function tileXForLng(longitude: number, n: number): number {
  return Math.floor(((longitude + 180) / 360) * n);
}

export function tileYForLat(latitude: number, n: number): number {
  const rad = (latitude * Math.PI) / 180;
  return Math.floor((((1 - Math.log(Math.tan(rad) + 1 / Math.cos(rad)) / Math.PI) / 2) * n));
}

export function lngForTileX(x: number, n: number): number {
  return (x / n) * 360 - 180;
}

export function latForTileY(y: number, n: number): number {
  const mercator = Math.PI - (2 * Math.PI * y) / n;
  return (Math.atan((Math.exp(mercator) - Math.exp(-mercator)) / 2) * 180) / Math.PI;
}

export interface TileKey {
  z: number;
  x: number;
  y: number;
}

function tileKeysForGeoBounds(
  zoom: number,
  maxTiles: number,
  north: number,
  south: number,
  west: number,
  east: number,
): TileKey[] {
  const n = 2 ** zoom;
  const minX = tileXForLng(west, n) - 1;
  const maxX = tileXForLng(east, n) + 1;
  const minY = tileYForLat(north, n) - 1;
  const maxY = tileYForLat(south, n) + 1;

  const keys: TileKey[] = [];
  for (let tx = minX; tx <= maxX; tx++) {
    for (let ty = minY; ty <= maxY; ty++) {
      keys.push({ z: zoom, x: tx, y: ty });
    }
  }
  return keys.slice(0, maxTiles);
}

/** Kunci tile yang menutupi compound pada zoom satelit, sama seperti loader mobile. */
export function tileKeysForBounds(
  zoom = SATELLITE_ZOOM,
  maxTiles = SATELLITE_MAX_TILES,
): TileKey[] {
  const corners = [
    geoFromPlan(TVRI_PLAN_BOUNDS.minX, TVRI_PLAN_BOUNDS.minY),
    geoFromPlan(TVRI_PLAN_BOUNDS.maxX, TVRI_PLAN_BOUNDS.minY),
    geoFromPlan(TVRI_PLAN_BOUNDS.minX, TVRI_PLAN_BOUNDS.maxY),
    geoFromPlan(TVRI_PLAN_BOUNDS.maxX, TVRI_PLAN_BOUNDS.maxY),
  ];
  const north = Math.max(...corners.map((c) => c.latitude));
  const south = Math.min(...corners.map((c) => c.latitude));
  const west = Math.min(...corners.map((c) => c.longitude));
  const east = Math.max(...corners.map((c) => c.longitude));

  return tileKeysForGeoBounds(zoom, maxTiles, north, south, west, east);
}

/** Kunci tile latar konteks kota (zoom rendah) di sekitar compound. */
export function contextTileKeys(
  zoom = CONTEXT_ZOOM,
  maxTiles = CONTEXT_MAX_TILES,
): TileKey[] {
  const { north, south, west, east } = CONTEXT_GEO_BOUNDS;
  return tileKeysForGeoBounds(zoom, maxTiles, north, south, west, east);
}

export interface SatelliteTile {
  topLeft: { x: number; y: number };
  topRight: { x: number; y: number };
  bottomLeft: { x: number; y: number };
  image: HTMLImageElement;
}

const imageCache = new Map<string, HTMLImageElement>();

function loadImage(url: string): Promise<HTMLImageElement | null> {
  return new Promise((resolve) => {
    const img = new Image();
    img.crossOrigin = 'anonymous';
    const timer = window.setTimeout(() => resolve(null), 12000);
    img.onload = () => {
      window.clearTimeout(timer);
      resolve(img);
    };
    img.onerror = () => {
      window.clearTimeout(timer);
      resolve(null);
    };
    img.src = url;
  });
}

async function loadKeys(keys: TileKey[]): Promise<SatelliteTile[]> {
  if (typeof Image === 'undefined') return [];
  const loaded = await Promise.all(
    keys.map(async (key) => {
      const id = `${key.z}_${key.x}_${key.y}`;
      let image = imageCache.get(id);
      if (!image) {
        const url = TILE_URL.replace('{z}', `${key.z}`)
          .replace('{x}', `${key.x}`)
          .replace('{y}', `${key.y}`);
        const fetched = await loadImage(url);
        if (!fetched) return null;
        image = fetched;
        imageCache.set(id, image);
      }
      const n = 2 ** key.z;
      return {
        topLeft: planFromGeo(latForTileY(key.y, n), lngForTileX(key.x, n)),
        topRight: planFromGeo(latForTileY(key.y, n), lngForTileX(key.x + 1, n)),
        bottomLeft: planFromGeo(latForTileY(key.y + 1, n), lngForTileX(key.x, n)),
        image,
      } satisfies SatelliteTile;
    }),
  );
  return loaded.filter((tile): tile is SatelliteTile => tile !== null);
}

/**
 * Memuat tile Esri World Imagery untuk compound (sama seperti mobile).
 * Kegagalan per tile dilewati; pemanggil jatuh ke skema bila hasilnya kosong.
 */
export async function loadSatelliteTiles(): Promise<SatelliteTile[]> {
  return loadKeys(tileKeysForBounds());
}

/** Memuat latar konteks kota (zoom rendah) untuk ditumpuk di bawah compound. */
export async function loadContextSatelliteTiles(): Promise<SatelliteTile[]> {
  return loadKeys(contextTileKeys());
}
