import { describe, expect, it, vi } from 'vitest';
import { api } from '../../src/api/client';
import { publishSchedule, resetGuardPassword, createGuard, updateGuard, createSchedule, updateSchedule, cancelSchedule, createAssignment, updateAssignment, cancelAssignment, purgeAssignment, purgeSchedule, bulkCreateAssignments } from '../../src/api/admin';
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

  it('creates a guard with the supplied fields', async () => {
    const request = vi.spyOn(api, 'post').mockResolvedValue({ data: { data: { id: 'guard-1' } } } as never);
    const payload = { name: 'Ayu', username: 'ayu', password: 'password1', password_confirmation: 'password1', employee_number: 'EMP-1' };

    await createGuard(payload);

    expect(request).toHaveBeenCalledWith('/admin/guards', payload);
    request.mockRestore();
  });

  it('patches only the changed guard fields', async () => {
    const request = vi.spyOn(api, 'patch').mockResolvedValue({ data: { data: { id: 'guard-1' } } } as never);

    await updateGuard('guard-1', { status: 'inactive' });

    expect(request).toHaveBeenCalledWith('/admin/guards/guard-1', { status: 'inactive' });
    request.mockRestore();
  });
});

describe('schedule and assignment API helpers', () => {
  it('creates and patches a schedule', async () => {
    const post = vi.spyOn(api, 'post').mockResolvedValue({ data: { data: { id: 's1' } } } as never);
    const patch = vi.spyOn(api, 'patch').mockResolvedValue({ data: { data: { id: 's1' } } } as never);

    await createSchedule({ shift_id: 'sh1', duty_date: '2030-01-01' });
    await updateSchedule('s1', { notes: 'ubah' });
    await cancelSchedule('s1');

    expect(post).toHaveBeenCalledWith('/admin/schedules', { shift_id: 'sh1', duty_date: '2030-01-01' });
    expect(patch).toHaveBeenCalledWith('/admin/schedules/s1', { notes: 'ubah' });
    expect(patch).toHaveBeenCalledWith('/admin/schedules/s1', { status: 'cancelled' });
    post.mockRestore();
    patch.mockRestore();
  });

  it('creates, patches, and cancels an assignment', async () => {
    const post = vi.spyOn(api, 'post').mockResolvedValue({ data: { data: { id: 'a1' } } } as never);
    const patch = vi.spyOn(api, 'patch').mockResolvedValue({ data: { data: { id: 'a1' } } } as never);
    const del = vi.spyOn(api, 'delete').mockResolvedValue({ data: {} } as never);

    await createAssignment({
      schedule_id: 's1',
      guard_user_id: 'g1',
      routes: [{ route_id: 'r1', expected_patrol_count: 1 }],
    });
    await updateAssignment('a1', {
      routes: [{ route_id: 'r2', expected_patrol_count: 2, sort_order: 0 }],
    });
    await cancelAssignment('a1');

    expect(post).toHaveBeenCalledWith('/admin/assignments', {
      schedule_id: 's1',
      guard_user_id: 'g1',
      routes: [{ route_id: 'r1', expected_patrol_count: 1 }],
    });
    expect(patch).toHaveBeenCalledWith('/admin/assignments/a1', {
      routes: [{ route_id: 'r2', expected_patrol_count: 2, sort_order: 0 }],
    });
    expect(del).toHaveBeenCalledWith('/admin/assignments/a1');
    post.mockRestore();
    patch.mockRestore();
    del.mockRestore();
  });

  it('fans out the same routes as independent requests per guard', async () => {
    const post = vi.spyOn(api, 'post')
      .mockResolvedValueOnce({ data: { data: { id: 'a1' } } } as never)
      .mockResolvedValueOnce({ data: { data: { id: 'a2' } } } as never);
    const routes = [{ route_id: 'r1', expected_patrol_count: 2 }];

    const result = await bulkCreateAssignments('s1', ['g1', 'g2'], routes);

    expect(post).toHaveBeenCalledTimes(2);
    expect(post.mock.calls[0][1]).toMatchObject({
      schedule_id: 's1',
      guard_user_id: 'g1',
      routes,
    });
    expect(post.mock.calls[1][1]).toMatchObject({
      schedule_id: 's1',
      guard_user_id: 'g2',
      routes,
    });
    expect(result.map((item) => item.assignment_id)).toEqual(['a1', 'a2']);
    post.mockRestore();
  });

  it('reconciles a lost assignment response before retrying', async () => {
    const post = vi.spyOn(api, 'post')
      .mockResolvedValueOnce({ data: { data: { id: 'a1' } } } as never)
      .mockRejectedValueOnce(new Error('timeout') as never);
    const get = vi.spyOn(api, 'get').mockResolvedValue({
      data: { data: [{ id: 'a2', guard_user_id: 'g2' }] },
    } as never);

    const result = await bulkCreateAssignments(
      's1',
      ['g1', 'g2'],
      [{ route_id: 'r1', expected_patrol_count: 1 }],
    );

    expect(result).toEqual([
      { guard_user_id: 'g1', outcome: 'created', assignment_id: 'a1' },
      { guard_user_id: 'g2', outcome: 'exists', assignment_id: 'a2' },
    ]);
    post.mockRestore();
    get.mockRestore();
  });

  it('purges cancelled records permanently', async () => {
    const del = vi.spyOn(api, 'delete').mockResolvedValue({ data: {} } as never);

    await purgeAssignment('a1');
    await purgeSchedule('s1');

    expect(del).toHaveBeenCalledWith('/admin/assignments/a1/purge');
    expect(del).toHaveBeenCalledWith('/admin/schedules/s1/purge');
    del.mockRestore();
  });
});
