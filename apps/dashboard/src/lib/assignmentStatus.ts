import type { BadgeVariant } from './status';

const EXECUTION_LABELS: Record<string, string> = {
  cancelled: 'Dibatalkan',
  not_started: 'Belum mulai',
  missed: 'Terlewat',
  on_duty: 'Sedang bertugas',
  patrolling: 'Sedang patroli',
  completed: 'Selesai',
  incomplete: 'Tidak lengkap',
  not_patrolled: 'Tidak dikerjakan',
};

export function executionStatusLabel(status: string | null | undefined): string {
  if (!status) return '-';
  const key = String(status).toLowerCase();
  return EXECUTION_LABELS[key] ?? key.replace(/_/g, ' ');
}

export function executionStatusBadgeClass(status: string | null | undefined): BadgeVariant {
  const key = String(status ?? '').toLowerCase();
  if (key === 'completed') return 'badge-green';
  if (key === 'on_duty') return 'badge-blue';
  if (key === 'patrolling' || key === 'incomplete') return 'badge-amber';
  if (key === 'missed' || key === 'cancelled' || key === 'not_patrolled') return 'badge-red';
  return 'badge-neutral';
}

export function routeProgressLabel(completed: number, target: number): string {
  return `${Number(completed) || 0}/${Number(target) || 0} putaran`;
}
