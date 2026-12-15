import { describe, expect, it } from 'vitest';

import {
  TERRAIN_FILTER,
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

  it('siklus layer skema, satelit, medan berurutan', () => {
    expect(nextLayer('schematic')).toBe('satellite');
    expect(nextLayer('satellite')).toBe('terrain');
    expect(nextLayer('terrain')).toBe('schematic');
  });

  it('filter medan berisi sepia', () => {
    expect(TERRAIN_FILTER).toContain('sepia');
  });
});
