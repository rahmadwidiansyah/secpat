import { describe, expect, it } from 'vitest';
import { geotagLabel } from './geotag';

describe('geotagLabel', () => {
  it('memuat koordinat, akurasi, dan waktu', () => {
    const label = geotagLabel({
      latitude: -7.0394885,
      longitude: 110.4870303,
      gps_accuracy_m: 100,
      captured_at_device: '2026-12-14T09:47:00Z',
    });
    expect(label).toContain('-7.0394885, 110.4870303');
    expect(label).toContain('±100m');
    expect(label).toContain('·');
  });

  it('tanpa akurasi tetap menampilkan koordinat', () => {
    expect(geotagLabel({ latitude: -7.05, longitude: 110.4 })).toBe('-7.05, 110.4');
  });

  it('tanpa koordinat mengembalikan null', () => {
    expect(geotagLabel({ captured_at_device: '2026-12-14T09:47:00Z' })).toBeNull();
  });
});
