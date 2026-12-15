import { describe, expect, it } from 'vitest';
import {
  CAMERA_2D,
  CAMERA_3D,
  clampCamera,
  focusCamera,
  MAX_PITCH,
  panCamera,
  rotateCamera,
  MAX_ZOOM,
  MIN_ZOOM,
  projectPoint,
} from './mapProjection';

describe('map projection', () => {
  it('menaruh titik nol di tengah kanvas pada tampilan 2D datar', () => {
    const p = projectPoint(0, 0, 0, { ...CAMERA_2D, pitch: Math.PI / 2 }, 400, 600);
    expect(p.x).toBeCloseTo(200, 9);
    expect(p.y).toBeCloseTo(300, 9);
  });

  it('zoom memperbesar jarak dari pusat', () => {
    const cam = { ...CAMERA_2D, pitch: Math.PI / 2 };
    const a = projectPoint(10, 0, 0, cam, 400, 600);
    const b = projectPoint(10, 0, 0, { ...cam, zoom: 2 }, 400, 600);
    expect((b.x - 200) / (a.x - 200)).toBeCloseTo(2, 9);
  });

  it('yaw memutar sumbu x', () => {
    const p = projectPoint(
      10,
      0,
      0,
      { ...CAMERA_2D, pitch: Math.PI / 2, yaw: Math.PI / 2 },
      400,
      600,
    );
    expect(p.x).toBeCloseTo(200, 6);
    expect(p.y).toBeCloseTo(310, 6);
  });

  it('tinggi bangunan mengangkat layar pada pandangan miring', () => {
    const ground = projectPoint(0, 0, 0, CAMERA_3D, 400, 600);
    const top = projectPoint(0, 0, 40, CAMERA_3D, 400, 600);
    expect(top.y).toBeLessThan(ground.y - 1);
  });

  it('clamp membatasi zoom, pitch, dan pan', () => {
    const clamped = clampCamera(
      { yaw: 10, pitch: 3, zoom: 99, panX: 1e6, panY: -1e6, is3D: true },
      400,
      600,
    );
    expect(clamped.zoom).toBe(MAX_ZOOM);
    expect(clamped.pitch).toBe(MAX_PITCH);
    expect(clamped.panX).toBe(200);
    expect(clamped.panY).toBe(-300);
    expect(clamped.yaw).toBeLessThanOrEqual(Math.PI);
  });

  it('seret mouse memutar yaw dan pitch', () => {
    const rotated = rotateCamera(CAMERA_3D, 120, 40, 800, 600);
    expect(rotated.yaw).toBeGreaterThan(CAMERA_3D.yaw);
    expect(rotated.pitch).toBeGreaterThan(CAMERA_3D.pitch);
    expect(rotated.panX).toBe(CAMERA_3D.panX);
  });

  it('rotasi menghormati batas pitch', () => {
    const rotated = rotateCamera(CAMERA_3D, 0, 10000, 800, 600);
    expect(rotated.pitch).toBe(MAX_PITCH);
  });

  it('shift-seret menggeser peta, bukan memutar', () => {
    const panned = panCamera(CAMERA_3D, 50, -20, 800, 600);
    expect(panned.panX).toBe(50);
    expect(panned.panY).toBe(-20);
    expect(panned.yaw).toBe(CAMERA_3D.yaw);
  });

  it('zoom minimum tidak membuat peta hilang', () => {
    expect(clampCamera({ ...CAMERA_3D, zoom: 0 }, 400, 600).zoom).toBe(MIN_ZOOM);
  });

  it('focusCamera menempatkan titik rencana di tengah layar', () => {
    const focused = focusCamera({ ...CAMERA_3D }, 100, 50, 10, 800, 600);
    const p = projectPoint(100, 50, 10, focused, 800, 600);

    expect(p.x).toBeCloseTo(400);
    expect(p.y).toBeCloseTo(300);
    expect(focused.zoom).toBeGreaterThanOrEqual(1.2);
  });

  it('zoom minimum khusus menahan zoom out pada framing penuh', () => {
    expect(clampCamera({ ...CAMERA_3D, zoom: 0 }, 400, 600, 0.65).zoom).toBe(0.65);
  });
});
