import { describe, expect, it } from 'vitest';
import {
  boundaryBounds,
  niceGridStep,
  padBounds,
  polygonCentroid,
  rectangleBoundary,
} from './floorPlanGeometry';

describe('floor plan geometry', () => {
  it('menghitung batas gabungan semua boundary', () => {
    expect(
      boundaryBounds([
        [
          { x: 0, y: 0 },
          { x: 10, y: 5 },
        ],
        [{ x: -2, y: 8 }],
        null,
      ]),
    ).toEqual({ minX: -2, minY: 0, maxX: 10, maxY: 8 });
  });

  it('mengembalikan null bila tidak ada boundary', () => {
    expect(boundaryBounds([null, []])).toBeNull();
  });

  it('padding memperluas batas secara proporsional', () => {
    const padded = padBounds({ minX: 0, minY: 0, maxX: 100, maxY: 50 }, 0.1);
    expect(padded.minX).toBe(-10);
    expect(padded.maxY).toBe(60);
  });

  it('rectangle dinormalisasi dari dua titik mana pun', () => {
    expect(rectangleBoundary({ x: 5, y: 5 }, { x: 1, y: 2 })).toEqual([
      { x: 1, y: 2 },
      { x: 5, y: 2 },
      { x: 5, y: 5 },
      { x: 1, y: 5 },
    ]);
  });

  it('centroid jatuh di tengah persegi', () => {
    const c = polygonCentroid([
      { x: 0, y: 0 },
      { x: 10, y: 0 },
      { x: 10, y: 4 },
      { x: 0, y: 4 },
    ]);
    expect(c.x).toBeCloseTo(5, 6);
    expect(c.y).toBeCloseTo(2, 6);
  });

  it('centroid aman untuk polygon degenerat', () => {
    const c = polygonCentroid([
      { x: 1, y: 1 },
      { x: 1, y: 1 },
      { x: 1, y: 1 },
    ]);
    expect(c).toEqual({ x: 1, y: 1 });
  });

  it('step grid membulat ke angka yang mudah dibaca', () => {
    expect(niceGridStep(100)).toBe(20);
    expect(niceGridStep(8)).toBe(1);
    expect(niceGridStep(3)).toBe(1);
  });
});
