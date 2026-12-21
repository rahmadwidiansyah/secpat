export type RoomScopeRoom = {
  id: string;
  name?: string | null;
  room_code?: string | null;
  floor?: {
    id?: string | null;
    name?: string | null;
    floor_number?: number | null;
    building_id?: string | null;
    building?: { id?: string | null; code?: string | null; name?: string | null } | null;
  } | null;
};

export type RoomScopeZone = {
  id?: string;
  building_id?: string | null;
  floor_label?: string | null;
  is_active?: boolean;
  building?: { id?: string | null; code?: string | null; name?: string | null } | null;
};

/**
 * Narrows the room picker to the selected zone: same building first, then the
 * zone floor when its label matches a floor name. `keepId` keeps an already
 * selected room visible when editing a checkpoint whose room is out of scope.
 */
export function roomsForZone<T extends RoomScopeRoom>(
  rooms: T[],
  zone: RoomScopeZone | null,
  keepId?: string | null,
): T[] {
  let scoped = rooms;

  if (zone?.building_id) {
    scoped = scoped.filter((room) => (room.floor?.building_id ?? room.floor?.building?.id) === zone.building_id);
    const label = zone.floor_label?.trim();
    if (label) {
      const onFloor = scoped.filter((room) => room.floor?.name === label);
      if (onFloor.length) scoped = onFloor;
    }
  }

  if (keepId && !scoped.some((room) => room.id === keepId)) {
    const kept = rooms.find((room) => room.id === keepId);
    if (kept) scoped = [...scoped, kept];
  }

  return scoped;
}

/**
 * Derives the zone for a room from its building and floor name. A building with
 * exactly one zone falls back to that zone even when the floor label differs.
 */
export function zoneForRoom<T extends RoomScopeZone>(room: RoomScopeRoom, zones: T[]): T | null {
  const buildingId = room.floor?.building_id ?? room.floor?.building?.id;
  if (!buildingId) return null;

  const candidates = zones.filter((zone) => zone.building_id === buildingId);
  if (!candidates.length) return null;

  const floorName = room.floor?.name?.trim().toLowerCase();
  if (floorName) {
    const match = candidates.find((zone) => zone.floor_label?.trim().toLowerCase() === floorName);
    if (match) return match;
  }

  return candidates.length === 1 ? candidates[0] : null;
}
