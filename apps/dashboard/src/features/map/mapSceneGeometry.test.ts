import { describe, expect, it, vi } from 'vitest';

import { createMapScene } from './useSiteMapCanvas';

function captureScene() {
  vi.stubGlobal('document', { documentElement: {} });
  vi.stubGlobal('getComputedStyle', () => ({ getPropertyValue: () => '' }));
  vi.stubGlobal('requestAnimationFrame', () => 0);
  vi.stubGlobal('cancelAnimationFrame', () => {});
  vi.stubGlobal(
    'Path2D',
    class {
      moveTo() {}
      lineTo() {}
      closePath() {}
    },
  );
  const scene = createMapScene();
  scene.setViewport(1280, 800);
  return scene.captureScene();
}

describe('geometri bangunan peta', () => {
  it('GPO memiliki dinding solid di sisi selatan dan timur', () => {
    const gpo = captureScene().find((building) => building.id === 'GPO')!;
    const southWall = gpo.faces.find(
      (face) =>
        face.fill === '#f8fafc' &&
        face.pts.length === 4 &&
        face.pts.every((point) => Math.abs(point.y - (157.1 + 87.1 / 2)) < 0.01) &&
        face.pts.some((point) => point.z === 0) &&
        face.pts.some((point) => point.z === 32),
    );
    expect(southWall).toBeDefined();

    const eastWall = gpo.faces.find(
      (face) =>
        face.fill === '#f8fafc' &&
        face.pts.length === 4 &&
        face.pts.every((point) => Math.abs(point.x - (-107.1 + 50.2 / 2)) < 0.01) &&
        face.pts.some((point) => point.z === 0) &&
        face.pts.some((point) => point.z === 32),
    );
    expect(eastWall).toBeDefined();
  });

  it('Badminton memakai desain iconic Studio Utama yang diperkecil', () => {
    const captured = captureScene();
    const studio = captured.find((building) => building.id === 'STUDIO')!;
    const gor = captured.find((building) => building.id === 'BADMINTON')!;

    expect(gor.faces.length).toBe(studio.faces.length);
    expect(gor.faces.length).toBeGreaterThan(100);

    const fills = new Set(gor.faces.map((face) => face.fill));
    expect(fills.has('#292524')).toBe(true);
    expect(fills.has('#f6a17c')).toBe(true);

    const studioTexts = studio.overlays.filter((o) => o.kind === 'text').map((o) => o.text);
    const gorTexts = gor.overlays.filter((o) => o.kind === 'text').map((o) => o.text);
    expect(gorTexts).toEqual(studioTexts);
    expect(gorTexts).toContain('TVRI');

    const sign = gor.overlays.find((o) => o.kind === 'text' && o.text === 'TVRI');
    expect(sign).toBeDefined();
    if (sign?.kind === 'text') {
      expect(sign.z).toBeCloseTo((36.8 * 30) / 48, 5);
    }
  });
});
