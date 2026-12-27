const PRIORITY_LABELS: Record<string, string> = {
  low: 'Rendah',
  medium: 'Sedang',
  high: 'Tinggi',
  urgent: 'Mendesak',
};

const ACTION_TYPE_LABELS: Record<string, string> = {
  note: 'Catatan',
  dispatched: 'Satpam dikirim ke lokasi',
  on_site: 'Satpam tiba di lokasi',
  contained: 'Situasi ditangani',
  resolved: 'Insiden diselesaikan',
  escalated: 'Eskalasi ke atasan',
  evidence_collected: 'Bukti dikumpulkan',
  authority_notified: 'Pihak berwenang dihubungi',
};

export function displayName(value: string | null | undefined, fallback: string): string {
  const name = value?.trim();
  return name || fallback;
}

export function formatPriorityLabel(code: string | null | undefined, name?: string | null): string {
  const suppliedName = name?.trim();
  if (suppliedName) return suppliedName;
  return PRIORITY_LABELS[String(code ?? '').toLowerCase()] ?? 'Prioritas tidak dikenal';
}

export function formatActionTypeLabel(type: string | null | undefined): string {
  return ACTION_TYPE_LABELS[String(type ?? '').toLowerCase()] ?? 'Tindakan lain';
}
