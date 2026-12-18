import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/MapPage.vue'), 'utf8');
const shell = readFileSync(resolve(process.cwd(), 'src/layouts/AppShell.vue'), 'utf8');

describe('MapPage contract', () => {
  it('labels the map as a static location reference', () => {
    expect(page).toContain('Peta lokasi & gedung');
    expect(page).toContain('Bukan pelacakan petugas langsung');
    expect(shell).toContain('Peta lokasi & gedung');
  });

  it('does not render guard or incident live overlays', () => {
    expect(page).not.toContain('guardPositions');
    expect(page).not.toContain('presence');
  });
});
