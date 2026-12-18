import { describe, expect, it } from 'vitest';

import {
  CONTEXT_MAX_TILES,
  CONTEXT_ZOOM,
  TERRAIN_FILTER,
  contextTileKeys,
  geoFromPlan,
  latForTileY,
  lngForTileX,
  nextLayer,
  planFromGeo,
  tileKeysForBounds,
  tileXForLng,
  tileYForLat,
} from './satelliteTiles';

describe('satellite tile math', () => {
  it('tile pada khatulistiwa dan meridian utama sesuai rumus mercator', () => {
    const n = 2 ** 19;
    expect(tileXForLng(0, n)).toBe(n / 2);
    expect(tileYForLat(0, n)).toBe(n / 2);
    expect(lngForTileX(n / 2, n)).toBe(0);
    expect(latForTileY(n / 2, n)).toBeCloseTo(0, 9);
  });

  it('plan dan geo saling inversi pada affine TVRI', () => {
    const geo = geoFromPlan(120, -80);
    const plan = planFromGeo(geo.latitude, geo.longitude);

    expect(plan.x).toBeCloseTo(120, 6);
    expect(plan.y).toBeCloseTo(-80, 6);
  });

  it('kunci tile compound lengkap di dalam batas maksimum', () => {
    const keys = tileKeysForBounds();

    expect(keys.length).toBeGreaterThan(0);
    expect(keys.length).toBeLessThanOrEqual(40);
    expect(keys.every((k) => k.z === 19)).toBe(true);
    expect(new Set(keys.map((k) => `${k.x}_${k.y}`)).size).toBe(keys.length);
  });

  it('kunci tile konteks mencakup Semarang, Demak, dan sekitarnya', () => {
    const keys = contextTileKeys();

    expect(keys.length).toBeGreaterThan(50);
    expect(keys.length).toBeLessThanOrEqual(CONTEXT_MAX_TILES);
    expect(keys.every((k) => k.z === CONTEXT_ZOOM)).toBe(true);
    expect(new Set(keys.map((k) => `${k.x}_${k.y}`)).size).toBe(keys.length);

    const n = 2 ** CONTEXT_ZOOM;
    const xs = keys.map((k) => k.x);
    const ys = keys.map((k) => k.y);
    const places = [
      { lat: -6.9932, lng: 110.4203 }, // Semarang
      { lat: -6.8915, lng: 110.6384 }, // Demak
      { lat: -7.1386, lng: 110.4053 }, // Ungaran
    ];
    for (const place of places) {
      expect(Math.min(...xs)).toBeLessThanOrEqual(tileXForLng(place.lng, n));
      expect(Math.max(...xs)).toBeGreaterThanOrEqual(tileXForLng(place.lng, n));
      expect(Math.min(...ys)).toBeLessThanOrEqual(tileYForLat(place.lat, n));
      expect(Math.max(...ys)).toBeGreaterThanOrEqual(tileYForLat(place.lat, n));
    }
  });

  it('batas jumlah tile konteks dihormati', () => {
    expect(contextTileKeys(CONTEXT_ZOOM, 10)).toHaveLength(10);
  });

  it('siklus layer skema, satelit, medan berurutan', () => {
    expect(nextLayer('schematic')).toBe('satellite');
    expect(nextLayer('satellite')).toBe('terrain');
    expect(nextLayer('terrain')).toBe('schematic');
  });

  it('filter medan berisi sepia', () => {
    expect(TERRAIN_FILTER).toContain('sepia');
  });
});
