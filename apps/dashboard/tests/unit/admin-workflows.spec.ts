import { describe, expect, it, vi } from 'vitest';
import { api } from '../../src/api/client';
import { publishSchedule, resetGuardPassword } from '../../src/api/admin';
import { changePriority } from '../../src/api/incidents';

describe('admin workflow API contracts', () => {
  it('publishes a schedule without a request body', async () => {
    const request = vi.spyOn(api, 'post').mockResolvedValue({ data: { data: { id: 'schedule-1' } } } as never);

    await publishSchedule('schedule-1');

    expect(request).toHaveBeenCalledWith('/admin/schedules/schedule-1/publish');
    request.mockRestore();
  });

  it('resets a guard password without returning the password', async () => {
    const request = vi.spyOn(api, 'post').mockResolvedValue({ data: { message: 'Password updated.' } } as never);

    await resetGuardPassword('guard-1', 'long-password', 'long-password');

    expect(request).toHaveBeenCalledWith('/admin/guards/guard-1/reset-password', {
      password: 'long-password',
      password_confirmation: 'long-password',
    });
    expect(request.mock.results[0]?.value).not.toContain?.('long-password');
    request.mockRestore();
  });

  it('changes incident priority with the priority id and reason', async () => {
    const request = vi.spyOn(api, 'patch').mockResolvedValue({ data: { data: { id: 'incident-1' } } } as never);

    await changePriority('incident-1', 'priority-urgent', 'Escalation is confirmed.', 'urgent');

    expect(request).toHaveBeenCalledWith('/admin/incidents/incident-1/priority', {
      priority_id: 'priority-urgent',
      priority: 'urgent',
      reason: 'Escalation is confirmed.',
    });
    request.mockRestore();
  });
});
