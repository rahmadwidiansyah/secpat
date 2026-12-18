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
  const attempts = await Promise.all(
    guard_user_ids.map(async (guard_user_id) => {
      try {
        const assignment = await createAssignment({ schedule_id, guard_user_id, routes });
        return {
          guard_user_id,
          outcome: 'created' as const,
          assignment_id: assignment?.id,
        };
      } catch (err: any) {
        return {
          guard_user_id,
          outcome: 'uncertain' as const,
          message: err?.response?.data?.message ?? err?.message ?? 'Gagal.',
        };
      }
    }),
  );

  const uncertain = attempts.filter((item) => item.outcome === 'uncertain');
  if (!uncertain.length) {
    return attempts.map((item) => ({
      guard_user_id: item.guard_user_id,
      outcome: 'created' as const,
      assignment_id: item.assignment_id,
    }));
  }

  try {
    const rows = await list('/admin/assignments', { schedule_id, per_page: 200 });
    return attempts.map((item) => {
      if (item.outcome !== 'uncertain') return item;
      const existing = rows.find((row: any) => row.guard_user_id === item.guard_user_id);
      return existing
        ? { guard_user_id: item.guard_user_id, outcome: 'exists' as const, assignment_id: existing.id }
        : { guard_user_id: item.guard_user_id, outcome: 'failed' as const, message: item.message };
    });
  } catch {
    return attempts.map((item) =>
      item.outcome === 'uncertain'
        ? { guard_user_id: item.guard_user_id, outcome: 'failed' as const, message: item.message }
        : item,
    );
  }
}

/** Ambil daftar penugasan untuk satu jadwal, dipakai oleh expand row ScheduleAdmin. */
export async function listScheduleAssignments(schedule_id: string): Promise<any[]> {
  return list('/admin/assignments', { schedule_id, per_page: 100 });
}
