import { describe, expect, it } from 'vitest';
import {
  CHECKPOINT_DEFAULTS,
  checkpointDraft,
  sortRoomsForBatch,
  type CheckpointRoomInput,
  type CheckpointZoneInput,
} from '../../src/lib/checkpointDraft';

const room = (overrides: Partial<CheckpointRoomInput> = {}): CheckpointRoomInput => ({
  id: 'room-1',
  room_code: 'SEKRE',
  name: 'Ruang Sekretariat',
  floor: {
    name: 'Lantai 1',
    floor_number: 1,
    building_id: 'gpo',
    building: { id: 'gpo', code: 'TVRI-GPO', name: 'Gedung GPO' },
  },
  ...overrides,
});

const zones: CheckpointZoneInput[] = [
  {
    id: 'z-gpo-l1',
    building_id: 'gpo',
    code: 'Z-GPO-L1',
    name: 'Gedung GPO · Lantai 1',
    floor_label: 'Lantai 1',
    building: { id: 'gpo', code: 'TVRI-GPO', name: 'Gedung GPO' },
  },
  {
    id: 'z-gpo-l2',
    building_id: 'gpo',
    code: 'Z-GPO-L2',
    name: 'Gedung GPO · Lantai 2',
    floor_label: 'Lantai 2',
    building: { id: 'gpo', code: 'TVRI-GPO', name: 'Gedung GPO' },
  },
];

describe('CHECKPOINT_DEFAULTS', () => {
  it('enables photo and selfie requirements by default', () => {
    expect(CHECKPOINT_DEFAULTS).toEqual({
      gps_required: false,
      gps_radius_m: 50,
      requires_photo: true,
      selfie_eligible: true,
      is_active: true,
    });
  });
});

describe('checkpointDraft', () => {
  it('derives name, zone, and code from a room', () => {
    expect(checkpointDraft(room(), zones)).toEqual({
      zone_id: 'z-gpo-l1',
      code: 'CP-GPO-SEKRE',
      name: 'Ruang Sekretariat',
    });
  });

  it('keeps the code when no zone matches the room floor', () => {
    const draft = checkpointDraft(
      room({
        floor: {
          name: 'Lantai 3',
          floor_number: 3,
          building_id: 'gpo',
          building: { id: 'gpo', code: 'TVRI-GPO', name: 'Gedung GPO' },
        },
      }),
      zones,
    );

    expect(draft).toEqual({
      zone_id: null,
      code: 'CP-GPO-SEKRE',
      name: 'Ruang Sekretariat',
    });
  });

  it('suffixes duplicate codes within one batch', () => {
    const first = checkpointDraft(room(), zones, []);
    const existing = ['CP-GPO-SEKRE', first.code];
    const second = checkpointDraft(room({ id: 'room-2' }), zones, existing);

    expect(first.code).toBe('CP-GPO-SEKRE');
    expect(second.code).toBe('CP-GPO-SEKRE-2');
  });
});

describe('sortRoomsForBatch', () => {
  it('orders by building code, floor number, then room code', () => {
    const rooms: CheckpointRoomInput[] = [
      room({
        id: 'studio-l1',
        room_code: 'B',
        floor: { name: 'Lantai 1', floor_number: 1, building: { id: 'studio', code: 'TVRI-STUDIO' } },
      }),
      room({
        id: 'gpo-l2',
        room_code: 'A',
        floor: { name: 'Lantai 2', floor_number: 2, building: { id: 'gpo', code: 'TVRI-GPO' } },
      }),
      room({
        id: 'gpo-l1-b',
        room_code: 'B',
        floor: { name: 'Lantai 1', floor_number: 1, building: { id: 'gpo', code: 'TVRI-GPO' } },
      }),
      room({
        id: 'gpo-l1-a',
        room_code: 'A',
        floor: { name: 'Lantai 1', floor_number: 1, building: { id: 'gpo', code: 'TVRI-GPO' } },
      }),
    ];

    expect(sortRoomsForBatch(rooms).map((item) => item.id)).toEqual([
      'gpo-l1-a',
      'gpo-l1-b',
      'gpo-l2',
      'studio-l1',
    ]);
  });
});
