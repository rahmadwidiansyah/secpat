import { api } from './client';

export interface OverviewOnDuty {
  id: string; guard_user_id: string; guard_name: string | null; status: string;
  check_in_server_at: string | null; assignment_id: string; route_id: string | null;
}
export interface OverviewPatrolSession {
  id: string; guard_name: string | null; route_name: string | null; status: string;
  started_at_server: string | null; completed_at_server: string | null;
}
export interface OverviewUrgentIncident {
  id: string; report_number: string | null; title: string; priority: string | null;
  received_at_server: string; recipients_total: number; recipients_acknowledged: number;
}
export interface Overview {
  generated_at: string;
  on_duty: OverviewOnDuty[];
  patrol_today: {
    total: number; in_progress: number; completed: number; incomplete: number;
    review_required: number; sessions: OverviewPatrolSession[];
  };
  urgent: { active_count: number; unacknowledged_count: number; incidents: OverviewUrgentIncident[] };
  review_queue_count: number;
  device_alerts: { pending: number; revoked: number; stale: number };
}

export async function getOverview(): Promise<Overview> {
  const { data } = await api.get('/admin/overview');
  return data.data;
}
