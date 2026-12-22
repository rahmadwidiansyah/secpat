import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('./client', () => ({
  api: { get: vi.fn(), post: vi.fn() },
}));

import { api } from './client';
import { getPatrolSession, promotePatrolFinding } from './patrol';

const mockedApi = vi.mocked(api);

describe('patrol api', () => {
  beforeEach(() => vi.clearAllMocks());

  it('membaca detail sesi patroli dari envelope data', async () => {
    mockedApi.get.mockResolvedValue({
      data: { data: { id: 'ps-1', findings: [] } },
    } as never);

    const session = await getPatrolSession('ps-1');
    expect(session.id).toBe('ps-1');
    expect(mockedApi.get).toHaveBeenCalledWith('/admin/patrol-sessions/ps-1');
  });

  it('mempromosikan temuan ke insiden lewat endpoint admin', async () => {
    mockedApi.post.mockResolvedValue({
      data: {
        data: {
          id: 'finding-1',
          can_promote: false,
          incident: { id: 'inc-1', report_number: 'INC-001', title: 'Temuan', status: 'submitted' },
        },
      },
    } as never);

    const finding = await promotePatrolFinding('ps-1', 'finding-1');

    expect(mockedApi.post).toHaveBeenCalledWith(
      '/admin/patrol-sessions/ps-1/findings/finding-1/promote',
    );
    expect(finding.can_promote).toBe(false);
    expect(finding.incident?.report_number).toBe('INC-001');
  });
});
