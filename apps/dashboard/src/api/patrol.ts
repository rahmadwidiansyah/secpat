import { api } from './client';

export interface PatrolMedia {
  id: string; media_role: string; caption?: string | null;
  media_id?: string | null; mime_type?: string | null; sha256?: string | null;
  captured_at_device?: string | null; latitude?: number | null; longitude?: number | null;
  gps_accuracy_m?: number | null; download_path?: string | null;
}
export interface PatrolChecklistResult {
  item_key: string; label: string; result: string; note?: string | null; checked_at_device?: string | null;
}
export interface PatrolCheckpointDetail {
  id: string; checkpoint_id: string; code: string; name: string;
  zone_name?: string | null; building_name?: string | null;
  planned_order?: number | null; is_required: boolean; photo_required: boolean;
  minimum_dwell_seconds: number; status: string; visited_at_device?: string | null;
  visit_count: number; checklist_results: PatrolChecklistResult[];
}
export interface PatrolFaceVerification {
  id: string; result: string; liveness_result?: string | null; model_version?: string | null;
  review_status: string; review_note?: string | null; performed_at_device?: string | null;
  patrol_event_id?: string | null;
}
export interface PatrolEventDetail {
  id: string; event_type: string; validation_status: string; validation_reason?: string | null;
  local_sequence?: number | null; occurred_at_device?: string | null; received_at_server: string;
  checkpoint_id?: string | null; session_checkpoint_id?: string | null;
  latitude?: number | null; longitude?: number | null; gps_accuracy_m?: number | null;
  payload?: unknown; media: PatrolMedia[]; face_verification?: PatrolFaceVerification | null;
}
export interface PatrolFindingPhoto extends PatrolMedia {
  id: string;
  media_role: string;
}
export interface PatrolFindingIncident {
  id: string; report_number?: string | null; title: string; status: string;
}
export interface PatrolFinding {
  id: string;
  client_finding_uuid?: string | null;
  patrol_session_id: string;
  duty_session_id?: string | null;
  source: string;
  checklist_item_key?: string | null;
  checkpoint_id?: string | null;
  session_checkpoint_id?: string | null;
  checkpoint_name?: string | null;
  zone_name?: string | null;
  building_name?: string | null;
  checkpoint?: {
    id: string; session_checkpoint_id?: string | null; code: string; name: string;
    zone_name?: string | null; building_name?: string | null;
  } | null;
  note: string;
  urgency: string;
  handling_status: string;
  resolution_note?: string | null;
  resolved_at?: string | null;
  occurred_at_device?: string | null;
  latitude?: number | null;
  longitude?: number | null;
  gps_accuracy_m?: number | null;
  photo_count: number;
  photos: PatrolFindingPhoto[];
  can_promote: boolean;
  incident: PatrolFindingIncident | null;
}
export interface PatrolSessionDetail {
  id: string; status: string; guard_user_id: string; run_number?: number | null;
  guard?: { id: string; name: string; username: string } | null;
  route?: { id: string; code: string; name: string } | null;
  started_at_device?: string | null; started_at_server?: string | null;
  completed_at_device?: string | null; completed_at_server?: string | null;
  sequence_mode_snapshot: string; completion_summary?: Record<string, unknown> | null;
  route_snapshot?: { selfie_challenges?: string[] | null } | null;
  checkpoints: PatrolCheckpointDetail[]; events: PatrolEventDetail[];
  unlinked_media?: PatrolMedia[];
  face_verifications: PatrolFaceVerification[];
  findings?: PatrolFinding[];
}
export interface PatrolSessionRow {
  id: string; guard_user_id: string; route_id: string; status: string; run_number: number;
  started_at_server?: string | null; completed_at_server?: string | null;
  guard?: { id: string; name: string; username: string } | null;
  route?: { id: string; code: string; name: string } | null;
}
export interface PatrolFilters {
  from?: string; to?: string; status?: string; guard_user_id?: string; route_id?: string;
}

export async function listPatrolSessions(params?: PatrolFilters): Promise<PatrolSessionRow[]> {
  const { data } = await api.get('/admin/patrol-sessions', { params });
  return data.data ?? [];
}

export async function getPatrolSession(id: string): Promise<PatrolSessionDetail> {
  const { data } = await api.get(`/admin/patrol-sessions/${id}`);
  return data.data;
}

/** Promotes an open finding into a linked incident. Admin/supervisor only. */
export async function promotePatrolFinding(
  sessionId: string,
  findingId: string,
): Promise<PatrolFinding> {
  const { data } = await api.post(
    `/admin/patrol-sessions/${sessionId}/findings/${findingId}/promote`,
  );
  return data.data;
}

/** Supervisor safety valve when the guard's device cannot finish a round. */
export async function forceCompletePatrolSession(id: string, reason: string): Promise<void> {
  await api.post(`/admin/patrol-sessions/${id}/force-complete`, { reason });
}
