import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('./client', () => ({
  api: { get: vi.fn(), post: vi.fn(), patch: vi.fn(), delete: vi.fn() },
}));

import { api } from './client';
import {
  createFloor,
  createRoom,
  deleteFloor,
  deleteRoom,
  listFloors,
  listRooms,
  updateFloor,
  updateRoom,
} from './interior';

const mockedApi = vi.mocked(api);

describe('interior api', () => {
  beforeEach(() => vi.clearAllMocks());

  it('membaca daftar lantai dan ruangan dari envelope data', async () => {
    mockedApi.get.mockResolvedValueOnce({ data: { data: [{ id: 'f1' }] } } as never);
    await expect(listFloors('b1')).resolves.toEqual([{ id: 'f1' }]);
    expect(mockedApi.get).toHaveBeenCalledWith('/admin/buildings/b1/floors');

    mockedApi.get.mockResolvedValueOnce({ data: { data: [{ id: 'r1' }] } } as never);
    await expect(listRooms('f1')).resolves.toEqual([{ id: 'r1' }]);
    expect(mockedApi.get).toHaveBeenCalledWith('/admin/floors/f1/rooms');
  });

  it('mengirim payload pembuatan lantai dan ruangan', async () => {
    mockedApi.post.mockResolvedValue({ data: { data: { id: 'x' } } } as never);

    await createFloor('b1', { floor_code: 'L1', floor_number: 1, name: 'Lantai 1' });
    expect(mockedApi.post).toHaveBeenCalledWith('/admin/buildings/b1/floors', {
      floor_code: 'L1',
      floor_number: 1,
      name: 'Lantai 1',
    });

    await createRoom('f1', { room_code: 'TU', name: 'Tata Usaha' });
    expect(mockedApi.post).toHaveBeenCalledWith('/admin/floors/f1/rooms', {
      room_code: 'TU',
      name: 'Tata Usaha',
    });
  });

  it('memperbarui dan menghapus berdasarkan id', async () => {
    mockedApi.patch.mockResolvedValue({ data: { data: { id: 'f1' } } } as never);
    await updateFloor('f1', { name: 'Lantai Satu' });
    expect(mockedApi.patch).toHaveBeenCalledWith('/admin/floors/f1', { name: 'Lantai Satu' });

    await updateRoom('r1', { verification_status: 'verified' });
    expect(mockedApi.patch).toHaveBeenCalledWith('/admin/rooms/r1', {
      verification_status: 'verified',
    });

    await deleteFloor('f1');
    expect(mockedApi.delete).toHaveBeenCalledWith('/admin/floors/f1');
    await deleteRoom('r1');
    expect(mockedApi.delete).toHaveBeenCalledWith('/admin/rooms/r1');
  });
});
