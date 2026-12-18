import { describe, expect, it } from 'vitest';
import { normalizeRouteRows, templateRows, validateRouteRows } from '../../src/lib/scheduleRoutes';

describe('scheduleRoutes', () => {
  it('copies shift template routes in sort order', () => {
    expect(
      templateRows([
        { route_id: 'r2', expected_patrol_count: 1, sort_order: 1 },
        { route_id: 'r1', expected_patrol_count: 2, sort_order: 0 },
      ]),
    ).toEqual([
      { route_id: 'r1', expected_patrol_count: 2 },
      { route_id: 'r2', expected_patrol_count: 1 },
    ]);
  });

  it('requires at least one route and rejects duplicates or invalid targets', () => {
    expect(validateRouteRows([])).toBe('Pilih minimal satu rute.');
    expect(
      validateRouteRows([
        { route_id: 'r1', expected_patrol_count: 1 },
        { route_id: 'r1', expected_patrol_count: 2 },
      ]),
    ).toBe('Rute tidak boleh dipilih lebih dari sekali.');
    expect(validateRouteRows([{ route_id: 'r1', expected_patrol_count: 0 }])).toBe('Target putaran minimal 1.');
    expect(validateRouteRows([{ route_id: 'r1', expected_patrol_count: 51 }])).toBe('Target putaran maksimal 50.');
    expect(validateRouteRows([{ route_id: '', expected_patrol_count: 1 }])).toBe('Rute wajib dipilih pada setiap baris.');
    expect(validateRouteRows([{ route_id: 'r1', expected_patrol_count: 2 }])).toBeNull();
  });

  it('normalizes sort order before sending to the API', () => {
    expect(
      normalizeRouteRows([
        { route_id: 'r2', expected_patrol_count: 1 },
        { route_id: 'r1', expected_patrol_count: 3 },
      ]),
    ).toEqual([
      { route_id: 'r2', expected_patrol_count: 1, sort_order: 0 },
      { route_id: 'r1', expected_patrol_count: 3, sort_order: 1 },
    ]);
  });
});
