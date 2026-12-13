import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('../../src/api/client', () => ({
  api: { post: vi.fn(), get: vi.fn() },
  ensureCsrfCookie: vi.fn().mockResolvedValue(undefined),
}));

import { api } from '../../src/api/client';
import { sessionLogin } from '../../src/api/auth';

describe('session login API contract', () => {
  beforeEach(() => {
    vi.mocked(api.post).mockReset();
  });

  it('sends the username in the `login` field validated by the server', async () => {
    vi.mocked(api.post).mockResolvedValue({
      data: { user: { id: 'u1', username: 'supervisor', role: 'supervisor' } },
    } as never);

    await sessionLogin('supervisor', 'secret-password');

    expect(api.post).toHaveBeenCalledWith('/auth/session-login', {
      login: 'supervisor',
      password: 'secret-password',
    });
  });

  it('returns the user from the session login response', async () => {
    vi.mocked(api.post).mockResolvedValue({
      data: { user: { id: 'u1', username: 'supervisor', role: 'supervisor' } },
    } as never);

    const user = await sessionLogin('supervisor', 'secret-password');

    expect(user).toMatchObject({ id: 'u1', username: 'supervisor', role: 'supervisor' });
  });
});
