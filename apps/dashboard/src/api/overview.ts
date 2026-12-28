import { api } from './client';

export interface OverviewOnDuty {
  id: string; guard_user_id: string; guard_name: string | null;
  username: string | null; device_name: string | null; online: boolean;
  last_seen_at: string | null;
}
export interface OverviewPatrolSession {
  id: string; guard_name: string | null; route_name: string | null; status: string;
  started_at_server: string | null; completed_at_server: string | null;
  total_checkpoints?: number; visited_checkpoints?: number; last_activity_at?: string | null;
}
export interface OverviewUrgentIncident {
  id: string; report_number: string | null; title: string; priority: string | null;
  received_at_server: string; recipients_total: number; recipients_acknowledged: number;
  reporter_name?: string | null; reporter_user_id?: string | null;
  group_active_count?: number;
}
export interface OverviewAssignmentSummary {
  total: number;
  completed: number;
  in_progress: number;
  not_started: number;
  incomplete: number;
  cancelled: number;
  by_execution_status: {
    not_started: number;
    on_duty: number;
    patrolling: number;
    completed: number;
    incomplete: number;
    not_patrolled: number;
    missed: number;
    cancelled: number;
  };
}
export interface Overview {
  generated_at: string;
  on_duty: OverviewOnDuty[];
  online_count: number;
  duty_active_count: number;
  assignment_summary: OverviewAssignmentSummary;
  patrol_today: {
    total: number; in_progress: number; completed: number; incomplete: number;
    review_required: number; sessions: OverviewPatrolSession[];
  };
  urgent: { active_count: number; unacknowledged_count: number; incidents: OverviewUrgentIncident[] };
  review_queue_count: number;
  device_alerts: { pending: number; revoked: number; stale: number };
  patrol_alert_minutes?: number;
}

export async function getOverview(date?: string): Promise<Overview> {
  const { data } = await api.get('/admin/overview', { params: date ? { date } : undefined });
  return data.data;
}
