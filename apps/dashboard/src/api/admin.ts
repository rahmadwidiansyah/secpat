import { api } from './client';
export async function list(endpoint: string, params?: Record<string, unknown>): Promise<any[]> { const { data } = await api.get(endpoint, params ? { params } : undefined); return data.data ?? []; }
export async function get(endpoint: string, id: string): Promise<any> { const { data } = await api.get(`${endpoint}/${id}`); return data.data ?? data; }
export async function create(endpoint: string, body: unknown): Promise<any> { const { data } = await api.post(endpoint, body); return data.data ?? data; }
export async function update(endpoint: string, id: string, body: unknown): Promise<any> { const { data } = await api.patch(`${endpoint}/${id}`, body); return data.data ?? data; }
export async function remove(endpoint: string, id: string): Promise<void> { await api.delete(`${endpoint}/${id}`); }
export async function post(endpoint: string, body?: unknown): Promise<any> { const { data } = await api.post(endpoint, body); return data.data ?? data; }
export async function uploadMedia(file: File): Promise<{ id: string; mime_type: string; size_bytes: number; sha256: string; download_path: string | null }> {
  const form = new FormData();
  form.append('file', file);
  const { data } = await api.post('/admin/media', form);
  return data.data;
}
export async function postRaw(endpoint: string, body?: unknown): Promise<any> { const { data } = await api.post(endpoint, body); return data; }

export type GuardPayload = { name?: string; username?: string; email?: string | null; phone?: string | null; password?: string; password_confirmation?: string; employee_number?: string; hired_at?: string | null; status?: 'active' | 'inactive' | 'suspended'; role?: 'guard' | 'supervisor' };
export async function createGuard(body: GuardPayload): Promise<any> { return create('/admin/guards', body); }
export async function updateGuard(id: string, body: Partial<GuardPayload>): Promise<any> { return update('/admin/guards', id, body); }

export async function revokeDevice(id: string, reason: string): Promise<void> { await api.delete(`/admin/devices/${id}`, { data: { reason } }); }

export async function publishSchedule(id: string): Promise<any> { const { data } = await api.post(`/admin/schedules/${id}/publish`); return data.data ?? data; }
export async function resetGuardPassword(id: string, password: string, password_confirmation: string): Promise<void> { await api.post(`/admin/guards/${id}/reset-password`, { password, password_confirmation }); }

export type SchedulePayload = {
  shift_id: string; duty_date: string;
  starts_at?: string | null; ends_at?: string | null;
  early_start_minutes?: number; late_grace_minutes?: number;
  notes?: string | null; status?: 'draft' | 'published';
  guard_user_ids?: string[];
};
export type ScheduleUpdatePayload = {
  starts_at?: string; ends_at?: string;
  early_start_minutes?: number; late_grace_minutes?: number;
  notes?: string | null; status?: 'draft' | 'published' | 'cancelled';
};
export type AssignmentRouteInput = {
  route_id: string; expected_patrol_count: number; sort_order?: number;
};
export type AssignmentPayload = {
  schedule_id: string; guard_user_id: string; routes: AssignmentRouteInput[];
};
export type AssignmentUpdatePayload = {
  routes?: AssignmentRouteInput[];
  status?: 'cancelled';
};

export async function createSchedule(body: SchedulePayload): Promise<any> { return create('/admin/schedules', body); }
export async function updateSchedule(id: string, body: ScheduleUpdatePayload): Promise<any> { return update('/admin/schedules', id, body); }
export async function cancelSchedule(id: string): Promise<any> { return update('/admin/schedules', id, { status: 'cancelled' }); }
export async function createAssignment(body: AssignmentPayload): Promise<any> { return create('/admin/assignments', body); }
export async function updateAssignment(id: string, body: AssignmentUpdatePayload): Promise<any> { return update('/admin/assignments', id, body); }
export async function cancelAssignment(id: string): Promise<void> { await remove('/admin/assignments', id); }

export async function purgeAssignment(id: string): Promise<void> { await api.delete(`/admin/assignments/${id}/purge`); }
export async function purgeSchedule(id: string): Promise<void> { await api.delete(`/admin/schedules/${id}/purge`); }

export type AssignmentBatchOutcome = {
  guard_user_id: string;
  outcome: 'created' | 'exists' | 'failed';
  assignment_id?: string;
  message?: string;
};

/** Tugaskan banyak satpam ke satu jadwal sekaligus. Mengirim POST satu per satu
 *  karena backend belum punya endpoint bulk. Setelah error yang mungkin terjadi
 *  setelah server menyimpan, daftar penugasan jadwal dibaca ulang sebelum retry. */
export async function bulkCreateAssignments(
  schedule_id: string,
  guard_user_ids: string[],
  routes: AssignmentRouteInput[],
): Promise<AssignmentBatchOutcome[]> {
  return Promise.all(
    guard_user_ids.map(async (guard_user_id): Promise<AssignmentBatchOutcome> => {
      try {
        const assignment = await createAssignment({ schedule_id, guard_user_id, routes });
        return {
          guard_user_id,
          outcome: 'created',
          assignment_id: assignment?.id,
        };
      } catch (err: any) {
        const message: string =
          err?.response?.data?.message ?? err?.message ?? 'Gagal.';
        const status = err?.response?.status;
        const code = err?.response?.data?.code;
        const uncertain = status == null || status >= 500 || code === 'GUARD_ALREADY_ASSIGNED';

        if (uncertain) {
          try {
            const rows = await list('/admin/assignments', { schedule_id });
            const existing = rows.find((row: any) => row.guard_user_id === guard_user_id);
            if (existing) {
              return {
                guard_user_id,
                outcome: 'exists',
                assignment_id: existing.id,
              };
            }
          } catch {
            // Rekonsiliasi gagal: laporkan kegagalan asli, jangan retry buta.
          }
        }

        return { guard_user_id, outcome: 'failed', message };
      }
    }),
  );
}

/** Ambil daftar penugasan untuk satu jadwal, dipakai oleh expand row ScheduleAdmin. */
export async function listScheduleAssignments(schedule_id: string): Promise<any[]> {
  return list('/admin/assignments', { schedule_id, per_page: 100 });
}
