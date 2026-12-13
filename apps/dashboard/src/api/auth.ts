import { api, ensureCsrfCookie } from './client';
import type { User } from '../types/api';

export async function setupStatus(): Promise<{ requires_setup: boolean }> {
  const { data } = await api.get('/setup/status');
  return data;
}

export async function setupSupervisor(input: {
  name: string;
  username: string;
  email?: string;
  phone?: string;
  password: string;
  password_confirmation: string;
}): Promise<{ data?: { user?: User } }> {
  await ensureCsrfCookie();
  const { data } = await api.post('/setup', input);
  return data;
}

export async function sessionLogin(username: string, password: string): Promise<User> {
  await ensureCsrfCookie();
  const { data } = await api.post('/auth/session-login', { login: username, password });
  // response shape: { data: { user } } or { user }
  return (data?.data?.user ?? data?.user ?? data) as User;
}

export async function logout(): Promise<void> {
  await ensureCsrfCookie();
  await api.post('/auth/logout');
}

export async function me(): Promise<User> {
  const { data } = await api.get('/auth/me');
  return (data?.data ?? data) as User;
}
