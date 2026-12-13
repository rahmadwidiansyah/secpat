export type RoomScopeRoom = {
  id: string;
  floor?: { name?: string | null; building_id?: string | null; building?: { id: string } | null } | null;
};

export type RoomScopeZone = { building_id?: string | null; floor_label?: string | null } | null;

/**
 * Narrows the room picker to the selected zone: same building first, then the
 * zone floor when its label matches a floor name. `keepId` keeps an already
 * selected room visible when editing a checkpoint whose room is out of scope.
 */
export function roomsForZone<T extends RoomScopeRoom>(rooms: T[], zone: RoomScopeZone, keepId?: string | null): T[] {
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
