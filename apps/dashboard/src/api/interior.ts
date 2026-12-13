import { api } from './client';

export type VerificationStatus = 'draft' | 'needs_verification' | 'verified';
export type PlanPoint = { x: number; y: number };

export type Floor = {
  id: string;
  building_id: string;
  floor_code: string;
  floor_number: number;
  name: string;
  elevation_m: string | null;
  floor_height_m: string | null;
  description: string | null;
  verification_status: VerificationStatus;
  is_active: boolean;
  rooms_count?: number;
};

export type Room = {
  id: string;
  floor_id: string;
  room_code: string;
  name: string;
  aliases: string[];
  room_type: string | null;
  function_description: string | null;
  length_m: string | null;
  width_m: string | null;
  height_m: string | null;
  area_m2: string | null;
  boundary: PlanPoint[] | null;
  center_x: string | null;
  center_y: string | null;
  is_restricted: boolean;
  verification_status: VerificationStatus;
  is_active: boolean;
};

export type FloorPayload = {
  floor_code: string;
  floor_number: number;
  name: string;
  description?: string | null;
  verification_status?: VerificationStatus;
};

export type RoomPayload = {
  room_code: string;
  name: string;
  aliases?: string[];
  room_type?: string | null;
  function_description?: string | null;
  area_m2?: number | null;
  boundary?: PlanPoint[] | null;
  center_x?: number | null;
  center_y?: number | null;
  verification_status?: VerificationStatus;
};

export async function listFloors(buildingId: string): Promise<Floor[]> {
  const { data } = await api.get(`/admin/buildings/${buildingId}/floors`);
  return data.data;
}

export async function getFloor(id: string): Promise<Floor & { building: { id: string; name: string; code: string }; rooms_count: number }> {
  const { data } = await api.get(`/admin/floors/${id}`);
  return data.data;
}

export async function createFloor(buildingId: string, body: FloorPayload): Promise<Floor> {
  const { data } = await api.post(`/admin/buildings/${buildingId}/floors`, body);
  return data.data;
}

export async function updateFloor(id: string, body: Partial<FloorPayload>): Promise<Floor> {
  const { data } = await api.patch(`/admin/floors/${id}`, body);
  return data.data;
}

export async function deleteFloor(id: string): Promise<void> {
  await api.delete(`/admin/floors/${id}`);
}

export async function listRooms(floorId: string): Promise<Room[]> {
  const { data } = await api.get(`/admin/floors/${floorId}/rooms`);
  return data.data;
}

export async function createRoom(floorId: string, body: RoomPayload): Promise<Room> {
  const { data } = await api.post(`/admin/floors/${floorId}/rooms`, body);
  return data.data;
}

export async function updateRoom(id: string, body: Partial<RoomPayload>): Promise<Room> {
  const { data } = await api.patch(`/admin/rooms/${id}`, body);
  return data.data;
}

export async function deleteRoom(id: string): Promise<void> {
  await api.delete(`/admin/rooms/${id}`);
}
