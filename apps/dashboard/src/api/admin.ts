import { api } from './client';
export async function list(endpoint: string): Promise<any[]> { const { data } = await api.get(endpoint); return data.data ?? []; }
export async function get(endpoint: string, id: string): Promise<any> { const { data } = await api.get(`${endpoint}/${id}`); return data.data ?? data; }
export async function create(endpoint: string, body: unknown): Promise<any> { const { data } = await api.post(endpoint, body); return data.data ?? data; }
export async function update(endpoint: string, id: string, body: unknown): Promise<any> { const { data } = await api.patch(`${endpoint}/${id}`, body); return data.data ?? data; }
export async function remove(endpoint: string, id: string): Promise<void> { await api.delete(`${endpoint}/${id}`); }
export async function post(endpoint: string, body?: unknown): Promise<any> { const { data } = await api.post(endpoint, body); return data.data ?? data; }

export async function publishSchedule(id: string): Promise<any> { const { data } = await api.post(`/admin/schedules/${id}/publish`); return data.data ?? data; }
export async function resetGuardPassword(id: string, password: string, password_confirmation: string): Promise<void> { await api.post(`/admin/guards/${id}/reset-password`, { password, password_confirmation }); }
