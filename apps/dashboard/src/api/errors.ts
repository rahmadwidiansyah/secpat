const CONFLICT_MESSAGES: Record<string, string> = {
  GUARD_SCHEDULE_OVERLAP: 'Satpam sudah punya penugasan pada jam tersebut.',
  INVALID_GUARD: 'Pilih satpam yang aktif.',
  ROUTE_INACTIVE: 'Rute tersebut tidak aktif.',
  SCHEDULE_CANCELLED: 'Jadwal tersebut sudah dibatalkan.',
  SCHEDULE_EMPTY: 'Tambahkan minimal satu penugasan sebelum publish.',
  RESOURCE_IN_USE: 'Data masih dipakai. Nonaktifkan saja daripada menghapus.',
};

export function errorMessage(cause: unknown, fallback: string): string {
  const data = (cause as { response?: { data?: Record<string, unknown> } })?.response?.data;
  const errors = data?.errors;
  if (errors && typeof errors === 'object') {
    const text = Object.values(errors as Record<string, unknown>).flat().filter(Boolean).join(' ');
    if (text) return text;
  }
  const code = data?.code;
  if (typeof code === 'string' && CONFLICT_MESSAGES[code]) return CONFLICT_MESSAGES[code];
  const message = data?.message;
  return typeof message === 'string' && message ? message : fallback;
}
