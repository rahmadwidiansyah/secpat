import { describe, expect, it } from 'vitest';
import { TVRI_BUILDINGS, buildingName } from './siteLayout';

describe('site layout', () => {
  it('memuat 14 bangunan dari desain dengan id unik', () => {
    expect(TVRI_BUILDINGS).toHaveLength(14);
    expect(new Set(TVRI_BUILDINGS.map((b) => b.id)).size).toBe(14);
    expect(TVRI_BUILDINGS.map((b) => b.name)).toContain('Gedung Studio Utama');
    expect(TVRI_BUILDINGS.map((b) => b.name)).toContain('Bangunan Utara 1');
    expect(TVRI_BUILDINGS.map((b) => b.id)).not.toContain('STUDIO_LOBBY');
    expect(TVRI_BUILDINGS.map((b) => b.id)).not.toContain('GPO_LOBBY');
  });

  it('menyatukan lobi Studio dan GPO sebagai sayap gedung induk', () => {
    const studio = TVRI_BUILDINGS.find((b) => b.id === 'STUDIO')!;
    const gpo = TVRI_BUILDINGS.find((b) => b.id === 'GPO')!;
    expect(studio.parts).toHaveLength(1);
    expect(gpo.parts).toHaveLength(1);
    expect(studio.parts![0].h).toBe(20);
    expect(studio.parts![0].w).toBe(36);
    expect(studio.parts![0].d).toBe(18);
    expect(gpo.parts![0].h).toBe(20);
    expect(gpo.parts![0].w).toBe(11);
    expect(gpo.parts![0].d).toBe(20);
    expect(gpo.w).toBe(28);
    expect(gpo.d).toBe(94);

    const gor = TVRI_BUILDINGS.find((b) => b.id === 'BADMINTON')!;
    expect(gor.parts).toHaveLength(1);
    expect(gor.parts![0].w).toBe(40);
    expect(gor.parts![0].d).toBe(24);
    expect(gor.w).toBe(62);
    expect(gor.d).toBe(56);
  });

  it('override rename menang atas nama desain', () => {
    const studio = TVRI_BUILDINGS.find((b) => b.id === 'STUDIO')!;
    expect(buildingName(studio, { STUDIO: 'Studio Baru' })).toBe('Studio Baru');
  });

  it('override kosong jatuh kembali ke nama desain', () => {
    const gpo = TVRI_BUILDINGS.find((b) => b.id === 'GPO')!;
    expect(buildingName(gpo, { GPO: '   ' })).toBe('Gedung GPO');
    expect(buildingName(gpo, {})).toBe('Gedung GPO');
  });
});
