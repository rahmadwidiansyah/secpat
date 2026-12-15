import { describe, expect, it } from 'vitest';
import { TVRI_BUILDINGS, buildingName } from './siteLayout';

describe('site layout', () => {
  it('memuat 14 bangunan dari desain dengan id unik', () => {
    expect(TVRI_BUILDINGS).toHaveLength(22);
    expect(new Set(TVRI_BUILDINGS.map((b) => b.id)).size).toBe(22);
    expect(TVRI_BUILDINGS.map((b) => b.name)).toContain('Gedung Studio Utama');
    expect(TVRI_BUILDINGS.map((b) => b.name)).toContain('Bangunan Utara 1');
    expect(TVRI_BUILDINGS.map((b) => b.id)).not.toContain('STUDIO_LOBBY');
    expect(TVRI_BUILDINGS.map((b) => b.id)).not.toContain('GPO_LOBBY');
  });

  it('memakai footprint gedung asli tanpa sayap terpisah', () => {
    const studio = TVRI_BUILDINGS.find((b) => b.id === 'STUDIO')!;
    const gpo = TVRI_BUILDINGS.find((b) => b.id === 'GPO')!;
    expect(studio.parts ?? []).toHaveLength(0);
    expect(gpo.parts ?? []).toHaveLength(0);
    expect(gpo.w).toBe(50.2);
    expect(gpo.d).toBe(87.1);

    const gor = TVRI_BUILDINGS.find((b) => b.id === 'BADMINTON')!;
    expect(gor.parts ?? []).toHaveLength(0);
    expect(gor.w).toBe(52.9);
    expect(gor.d).toBe(62.2);
  });

  it('pos satpam punya dua bangunan di kiri-kanan jalan', () => {
    const pos = TVRI_BUILDINGS.find((b) => b.id === 'POS_SATPAM')!;
    expect(pos.parts).toHaveLength(1);
    expect(pos.parts![0].x).not.toBeCloseTo(pos.x);
    expect(pos.parts![0].w).toBe(pos.w);
    expect(pos.parts![0].d).toBe(pos.d);
  });

  it('memutar panggung acara 30 derajat ke kiri', () => {
    const panggung = TVRI_BUILDINGS.find((b) => b.id === 'PANGGUNG')!;
    expect(panggung.rotation).toBe(30);
  });

  it('override rename menang atas nama desain', () => {    const studio = TVRI_BUILDINGS.find((b) => b.id === 'STUDIO')!;
    expect(buildingName(studio, { STUDIO: 'Studio Baru' })).toBe('Studio Baru');
  });

  it('override kosong jatuh kembali ke nama desain', () => {
    const gpo = TVRI_BUILDINGS.find((b) => b.id === 'GPO')!;
    expect(buildingName(gpo, { GPO: '   ' })).toBe('Gedung GPO');
    expect(buildingName(gpo, {})).toBe('Gedung GPO');
  });
});
