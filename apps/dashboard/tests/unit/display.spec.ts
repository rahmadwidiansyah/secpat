import { describe, expect, it } from 'vitest';
import { displayName, formatActionTypeLabel, formatPriorityLabel } from '../../src/lib/display';

describe('display helpers', () => {
  it('prefers a human name and uses a safe fallback when it is missing', () => {
    expect(displayName('  Siti  ', 'Petugas tidak diketahui')).toBe('Siti');
    expect(displayName(null, 'Petugas tidak diketahui')).toBe('Petugas tidak diketahui');
    expect(displayName('   ', 'Petugas tidak diketahui')).toBe('Petugas tidak diketahui');
  });

  it('formats incident priorities with safe labels', () => {
    expect(formatPriorityLabel('urgent')).toBe('Mendesak');
    expect(formatPriorityLabel('high', 'Tinggi')).toBe('Tinggi');
    expect(formatPriorityLabel('new_priority')).toBe('Prioritas tidak dikenal');
  });

  it('formats incident action types without exposing technical enum values', () => {
    expect(formatActionTypeLabel('dispatched')).toBe('Satpam dikirim ke lokasi');
    expect(formatActionTypeLabel('new_action')).toBe('Tindakan lain');
  });
});
