import { api } from './client';
import type { IncidentPriorityCode, IncidentStatus } from '../types/api';
export type { IncidentPriorityCode, IncidentStatus };

export interface IncidentPriority { id: string; code: IncidentPriorityCode; name: string; severity_order?: number }
export interface Incident {
  id: string; report_number: string|null; title: string; description: string; status: IncidentStatus;
  priority?: IncidentPriority|null; priority_id?: string|null; category?: {id:string;name:string}|null;
  reporter?: { id: string; name: string }|null; received_at_server: string; occurred_at_device?: string|null;
  duty_session_id?: string|null; patrol_session_id?: string|null; checkpoint_id?: string|null;
  recipients?: Array<{ user_id: string; acknowledged_at: string|null }>;
  attachments?: Array<{ id:string; media_asset_id:string; attachment_type:string; caption?:string|null }>;
  actions?: Array<{ id:string; action_type:string; note?:string|null; actor?:{name?:string}|null; created_at:string }>;
  assignments?: Array<{ id:string; assigned_to_user_id:string; status:string; assigned_at:string }>;
}
export interface IncidentDocument { id:string; version:number; document_number:string; status:string; generated_at?:string }

export async function listIncidents(status?: string): Promise<Incident[]> {
  const { data } = await api.get('/incidents', { params: status ? { status } : undefined });
  return data.data ?? [];
}
export async function getIncident(id: string): Promise<Incident> { const { data } = await api.get(`/incidents/${id}`); return data.data; }
export async function changePriority(id: string, priority_id: string, reason: string, priority_code?: IncidentPriorityCode): Promise<Incident> {
  // `priority_id` preferred. `priority` code fallback if id unknown. no fake id.
  const body: Record<string, string> = { priority_id, reason };
  if (priority_code) body.priority = priority_code;
  const { data } = await api.patch(`/admin/incidents/${id}/priority`, body); return data.data;
}
export async function listIncidentPriorities(): Promise<IncidentPriority[]> { const { data } = await api.get('/admin/incident-priorities'); return data.data ?? []; }
export async function changeStatus(id: string, status: IncidentStatus, note?: string): Promise<Incident> { const { data } = await api.patch(`/admin/incidents/${id}/status`, { status, note }); return data.data; }
export async function assign(id: string, assigned_to_user_id: string): Promise<unknown> { const { data } = await api.post(`/admin/incidents/${id}/assignments`, { assigned_to_user_id }); return data; }
export async function addAction(id: string, action_type: string, note?: string, media_ids?: string[]): Promise<unknown> { const { data } = await api.post(`/admin/incidents/${id}/actions`, { action_type, note, media_ids }); return data; }
export async function listDocuments(id: string): Promise<IncidentDocument[]> { const { data } = await api.get(`/admin/incidents/${id}/documents`); return data.data ?? []; }
export async function generatePdf(id: string): Promise<IncidentDocument> { const { data } = await api.post(`/admin/incidents/${id}/documents`); return data.data; }
export function documentDownloadUrl(id: string): string { return `${api.defaults.baseURL}/admin/documents/${id}/download`; }
export async function listAuditLogs(params?: Record<string,string>): Promise<unknown[]> { const { data } = await api.get('/admin/audit-logs', { params }); return data.data ?? data ?? []; }
