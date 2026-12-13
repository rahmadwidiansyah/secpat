import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('./client', () => ({
  api: { get: vi.fn(), put: vi.fn() },
}));

import { api } from './client';
import {
  getSettings,
  updateBuildingNameOverrides,
  updateDeviceBindingPolicy,
} from './settings';

const mockedApi = vi.mocked(api);

describe('settings api', () => {
  beforeEach(() => vi.clearAllMocks());

  it('membaca kebijakan perangkat dari envelope data', async () => {
    mockedApi.get.mockResolvedValue({
      data: { data: { device_binding_policy: 'replace' } },
    } as never);

    await expect(getSettings()).resolves.toEqual({
      device_binding_policy: 'replace',
    });
    expect(mockedApi.get).toHaveBeenCalledWith('/admin/settings');
  });

  it('mengirim rename bangunan sebagai objek overrides', async () => {
    mockedApi.put.mockResolvedValue({
      data: { data: { building_name_overrides: { STUDIO: 'Studio Baru' } } },
    } as never);

    await expect(
      updateBuildingNameOverrides({ STUDIO: 'Studio Baru' }),
    ).resolves.toEqual({ STUDIO: 'Studio Baru' });
    expect(mockedApi.put).toHaveBeenCalledWith(
      '/admin/settings/building-name-overrides',
      { overrides: { STUDIO: 'Studio Baru' } },
    );
  });

  it('mengirim nilai baru dan mengembalikan nilai tersimpan', async () => {
    mockedApi.put.mockResolvedValue({
      data: { data: { device_binding_policy: 'strict' } },
    } as never);

    await expect(updateDeviceBindingPolicy('strict')).resolves.toBe('strict');
    expect(mockedApi.put).toHaveBeenCalledWith(
      '/admin/settings/device-binding-policy',
      { value: 'strict' },
    );
  });
});
