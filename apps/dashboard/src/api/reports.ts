import { api } from './client';

export interface ReportMetrics {
  schedules: number; assignments: number; patrol_sessions: number; completed_sessions: number;
  completion_rate: number; checkpoints_expected: number; checkpoints_visited: number;
  checkpoints_skipped: number; checkpoints_exception: number; checkpoint_visit_rate: number;
  sequence_violations: number; incidents: number; resolved_incidents: number; avg_resolution_minutes: number;
}
export interface AssignmentExecutionRow {
  assignment_id: string; guard_user_id: string; guard: string; route_ids: string; route: string;
  execution_status: string; target_rounds: number; completed_rounds: number;
  patrol_sessions: number; patrol_sessions_detail: string; force_complete_reason: string;
}
export interface AssignmentExecutionGroup {
  guard_user_id?: string; guard?: string; route_id?: string; route?: string;
  assignments: number; execution_status: string; target_rounds: number; completed_rounds: number;
}
export interface AssignmentExecution {
  rows: AssignmentExecutionRow[];
  by_guard: AssignmentExecutionGroup[];
  by_route: AssignmentExecutionGroup[];
}
export interface OperationsReport {
  range: { from: string; to: string; group_by: string };
  summary: ReportMetrics;
  by_period: Array<ReportMetrics & { period: string }>;
  by_guard: Array<ReportMetrics & { guard_user_id: string; name: string | null }>;
  by_route: Array<ReportMetrics & { route_id: string; code: string | null; name: string | null }>;
  assignment_execution: AssignmentExecution;
  incidents_by_category: Array<{ category: string; count: number }>;
  incidents_by_priority: Array<{ priority: string; count: number }>;
}
export interface ReportFilters {
  from: string; to: string; group_by?: string;
  building_id?: string; route_id?: string; guard_user_id?: string;
}

export function localDate(date: Date): string {
  return [date.getFullYear(), String(date.getMonth() + 1).padStart(2, '0'), String(date.getDate()).padStart(2, '0')].join('-');
}

export function defaultReportRange(today = new Date()): { from: string; to: string } {
  return {
    from: localDate(new Date(today.getFullYear(), today.getMonth(), 1)),
    to: localDate(today),
  };
}

export async function getOperationsReport(params: ReportFilters): Promise<OperationsReport> {
  const { data } = await api.get('/admin/reports/operations', { params });
  return data.data;
}

export async function downloadOperationsCsv(params: ReportFilters): Promise<Blob> {
  const { data } = await api.get('/admin/reports/operations', {
    params: { ...params, format: 'csv' },
    responseType: 'blob',
  });
  return data;
}
