import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/MapPage.vue'), 'utf8');
const navigation = readFileSync(resolve(process.cwd(), 'src/lib/navigation.ts'), 'utf8');

describe('MapPage contract', () => {
  it('labels the map as a static location reference', () => {
    expect(page).toContain('Peta lokasi & gedung');
    expect(page).toContain('Bukan pelacakan petugas langsung');
    expect(navigation).not.toContain("label: 'Peta'");
  });

  it('does not render guard or incident live overlays', () => {
    expect(page).not.toContain('guardPositions');
    expect(page).not.toContain('presence');
  });
});
