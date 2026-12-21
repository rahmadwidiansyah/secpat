import { checkpointCode } from './codegen';
import { zoneForRoom, type RoomScopeRoom, type RoomScopeZone } from './roomScope';

export type CheckpointRoomInput = RoomScopeRoom & {
  name: string;
  room_code?: string | null;
};

export type CheckpointZoneInput = RoomScopeZone & {
  id: string;
};

export const CHECKPOINT_DEFAULTS = {
  gps_required: false,
  gps_radius_m: 50,
  requires_photo: true,
  selfie_eligible: true,
  is_active: true,
} as const;

export function checkpointDraft(
  room: CheckpointRoomInput,
  zones: CheckpointZoneInput[],
  existingCodes: Iterable<string> = [],
): { zone_id: string | null; code: string; name: string } {
  const zone = zoneForRoom(room, zones);
  const buildingCode = room.floor?.building?.code ?? zone?.building?.code ?? '';

  return {
    zone_id: zone?.id ?? null,
    code: checkpointCode(
      { buildingCode, roomCode: room.room_code, name: room.name },
      existingCodes,
    ),
    name: room.name,
  };
}

export function sortRoomsForBatch<T extends CheckpointRoomInput>(rooms: T[]): T[] {
  return [...rooms].sort((a, b) => {
    const buildingA = a.floor?.building?.code ?? '';
    const buildingB = b.floor?.building?.code ?? '';
    if (buildingA !== buildingB) return buildingA.localeCompare(buildingB);

    const floorA = a.floor?.floor_number ?? 0;
    const floorB = b.floor?.floor_number ?? 0;
    if (floorA !== floorB) return floorA - floorB;

    const roomA = a.room_code ?? '';
    const roomB = b.room_code ?? '';
    if (roomA !== roomB) return roomA.localeCompare(roomB);

    return a.id.localeCompare(b.id);
  });
}
