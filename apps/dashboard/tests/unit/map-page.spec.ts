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

  it('gives every icon-only control an explicit accessible name', () => {
    for (const label of ['Perbesar', 'Perkecil', 'Putar kiri', 'Putar kanan', 'Atur ulang tampilan', 'Tutup daftar', 'Tutup detail', 'Tutup panduan']) {
      expect(page).toContain(`aria-label="${label}"`);
    }
    for (const binding of [':aria-label="controlsOpen ? ', ':aria-label="isFullscreen ? ', ':aria-label="camera.is3D ? ', ':aria-label="`Lapisan: ${layerLabel}`', ':aria-label="showLegend ? ']) {
      expect(page).toContain(binding);
    }
    expect(page).toContain(':aria-pressed="showLabels"');
    expect(page).toContain(':aria-pressed="showCheckpoints"');
    expect(page).toContain(':aria-pressed="showLegend"');
    expect(page).not.toContain('aria-label="Daftar bangunan"\n               :aria-pressed="panelOpen"\n               aria-label="Daftar bangunan"');
  });
});
