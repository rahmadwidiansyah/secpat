export type BadgeVariant = 'badge-green' | 'badge-red' | 'badge-amber' | 'badge-blue' | 'badge-neutral';

const STATUS_TEXT: Record<string, string> = {
  active: 'Aktif',
  inactive: 'Nonaktif',
  suspended: 'Ditangguhkan',
  pending: 'Menunggu',
  revoked: 'Dicabut',
  draft: 'Draf',
  published: 'Terbit',
  cancelled: 'Dibatalkan',
  completed: 'Selesai',
  incomplete: 'Tidak lengkap',
  in_progress: 'Dalam proses',
  assigned: 'Ditugaskan',
  acknowledged: 'Diterima',
  accepted: 'Diterima',
  submitted: 'Terkirim',
  verified: 'Diterima',
  resolved: 'Selesai',
  closed: 'Ditutup',
  rejected: 'Ditolak',
  passed: 'Lulus',
  failed: 'Gagal',
  manual_review: 'Tinjau manual',
  reviewed: 'Ditinjau',
  not_required: 'Tidak diperlukan',
  visited: 'Dikunjungi',
  skipped: 'Dilewati',
  exception: 'Eksepsi',
  unavailable: 'Tidak tersedia',
  manual: 'Manual',
  fixed: 'Berurutan',
  flexible: 'Fleksibel',
  valid: 'Valid',
  invalid: 'Tidak valid',
  warning: 'Peringatan',
  pending_server_validation: 'Menunggu validasi server',
  inconclusive: 'Tidak konklusif',
  not_checked: 'Tidak diperiksa',
};

export function statusBadgeClass(status: string | null | undefined): BadgeVariant {
  const key = String(status ?? '').toLowerCase();
  if (['active', 'completed', 'resolved', 'passed', 'reviewed', 'visited', 'valid'].includes(key)) {
    return 'badge-green';
  }
  if (['published', 'assigned', 'accepted', 'acknowledged', 'verified'].includes(key)) {
    return 'badge-blue';
  }
  if (['in_progress', 'pending', 'manual_review', 'incomplete', 'suspended', 'unavailable', 'warning', 'pending_server_validation'].includes(key)) {
    return 'badge-amber';
  }
  if (['submitted', 'closed'].includes(key)) {
    return 'badge-neutral';
  }
  if (['revoked', 'rejected', 'cancelled', 'failed', 'urgent', 'exception', 'invalid'].includes(key)) {
    return 'badge-red';
  }
  return 'badge-neutral';
}

const ASSIGNMENT_STATUS_TEXT: Record<string, string> = {
  assigned: 'Ditugaskan',
  accepted: 'Diterima',
  in_progress: 'Dikerjakan',
  completed: 'Selesai',
  cancelled: 'Dibatalkan',
};

export function incidentAssignmentStatusLabel(status: string | null | undefined): string {
  if (!status) return '-';
  const key = String(status).toLowerCase();
  return ASSIGNMENT_STATUS_TEXT[key] ?? String(status).replace(/_/g, ' ');
}

export function formatStatusLabel(status: string | null | undefined): string {
  if (!status) return '-';
  const key = String(status).toLowerCase();
  return STATUS_TEXT[key] ?? String(status).replace(/_/g, ' ');
}
