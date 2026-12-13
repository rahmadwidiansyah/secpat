import { describe, expect, it, vi } from 'vitest';
import { api } from '../../src/api/client';
import { list, revokeDevice } from '../../src/api/admin';

describe('device admin API contract', () => {
  it('sends the revoke reason in the DELETE body', async () => {
    const request = vi.spyOn(api, 'delete').mockResolvedValue({} as never);

    await revokeDevice('device-1', 'Perangkat hilang');

    expect(request).toHaveBeenCalledWith('/admin/devices/device-1', {
      data: { reason: 'Perangkat hilang' },
    });
    request.mockRestore();
  });

  it('sends the selected status as a query parameter', async () => {
    const request = vi.spyOn(api, 'get').mockResolvedValue({ data: { data: [] } } as never);

    await list('/admin/devices', { status: 'active' });

    expect(request).toHaveBeenCalledWith('/admin/devices', { params: { status: 'active' } });
    request.mockRestore();
  });
});
