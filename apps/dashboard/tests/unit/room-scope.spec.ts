import { describe, expect, it } from 'vitest';
import { roomsForZone, zoneForRoom } from '../../src/lib/roomScope';

type Room = { id: string; floor: { name: string; building_id: string } | null };

const rooms: Room[] = [
  { id: 'gpo-l2-a', floor: { name: 'Lantai 2', building_id: 'gpo' } },
  { id: 'gpo-l2-b', floor: { name: 'Lantai 2', building_id: 'gpo' } },
  { id: 'gpo-l1', floor: { name: 'Lantai 1', building_id: 'gpo' } },
  { id: 'studio-l1', floor: { name: 'Lantai 1', building_id: 'studio' } },
  { id: 'no-floor', floor: null },
];

describe('roomsForZone', () => {
  it('returns every room when no zone is selected', () => {
    expect(roomsForZone(rooms, null).map(r => r.id)).toEqual(['gpo-l2-a', 'gpo-l2-b', 'gpo-l1', 'studio-l1', 'no-floor']);
  });

  it('keeps only rooms of the zone building', () => {
    const result = roomsForZone(rooms, { building_id: 'studio', floor_label: null });
    expect(result.map(r => r.id)).toEqual(['studio-l1']);
  });

  it('narrows to the zone floor when the floor label matches', () => {
    const result = roomsForZone(rooms, { building_id: 'gpo', floor_label: 'Lantai 2' });
    expect(result.map(r => r.id)).toEqual(['gpo-l2-a', 'gpo-l2-b']);
  });

  it('falls back to the whole building when the floor label matches no floor', () => {
    const result = roomsForZone(rooms, { building_id: 'gpo', floor_label: 'Basement' });
    expect(result.map(r => r.id)).toEqual(['gpo-l2-a', 'gpo-l2-b', 'gpo-l1']);
  });

  it('keeps the currently selected room visible even when it is out of scope', () => {
    const result = roomsForZone(rooms, { building_id: 'gpo', floor_label: 'Lantai 2' }, 'studio-l1');
    expect(result.map(r => r.id)).toEqual(['gpo-l2-a', 'gpo-l2-b', 'studio-l1']);
  });

  it('drops rooms without a floor once a zone narrows the list', () => {
    const result = roomsForZone(rooms, { building_id: 'gpo', floor_label: null });
    expect(result.map(r => r.id)).not.toContain('no-floor');
  });
});

describe('zoneForRoom', () => {
  const zones = [
    { id: 'gpo-l1', building_id: 'gpo', floor_label: 'Lantai 1' },
    { id: 'gpo-l2', building_id: 'gpo', floor_label: 'Lantai 2' },
    { id: 'studio-l1', building_id: 'studio', floor_label: 'Lantai 1' },
  ];

  it('matches the room building and floor label case-insensitively', () => {
    const room = { id: 'r1', floor: { name: ' lantai 2 ', building_id: 'gpo' } };
    expect(zoneForRoom(room, zones)?.id).toBe('gpo-l2');
  });

  it('falls back to the only zone of the building', () => {
    const room = { id: 'r1', floor: { name: 'Lantai 5', building_id: 'studio' } };
    expect(zoneForRoom(room, zones)?.id).toBe('studio-l1');
  });

  it('returns null when multiple zones do not match the floor', () => {
    const room = { id: 'r1', floor: { name: 'Lantai 5', building_id: 'gpo' } };
    expect(zoneForRoom(room, zones)).toBeNull();
  });

  it('returns null for a different building or a room without a floor', () => {
    const other = { id: 'r1', floor: { name: 'Lantai 1', building_id: 'lain' } };
    expect(zoneForRoom(other, zones)).toBeNull();
    expect(zoneForRoom({ id: 'r2', floor: null }, zones)).toBeNull();
  });
});
