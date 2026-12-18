const CONFLICT_MESSAGES: Record<string, string> = {
  GUARD_SCHEDULE_OVERLAP: 'Satpam sudah punya penugasan pada jam tersebut.',
  GUARD_ALREADY_ASSIGNED: 'Satpam sudah ditugaskan pada jadwal ini.',
  INVALID_ASSIGNEE: 'Pilih satpam aktif.',
  ASSIGNMENT_ALREADY_EXISTS: 'Satpam sudah ditugaskan pada insiden ini.',
  INVALID_ASSIGNMENT_TRANSITION: 'Status tindak lanjut tidak dapat diubah dari state saat ini.',
  ASSIGNMENT_NOTE_REQUIRED: 'Catatan penyelesaian wajib diisi.',
  PATROL_SESSION_NOT_IN_PROGRESS: 'Sesi patroli tidak sedang berjalan.',
  ASSIGNMENT_ROUTES_LOCKED: 'Rute dan target terkunci karena tugas sudah dimulai.',
  ASSIGNMENT_HAS_ACTIVE_WORK: 'Penugasan tidak bisa dibatalkan karena masih ada tugas atau patroli berjalan.',
  PATROL_SESSION_IN_PROGRESS: 'Masih ada patroli berjalan. Selesaikan patroli terlebih dahulu.',
  INVALID_STATUS: 'Status insiden tidak valid.',
  INVALID_STATUS_TRANSITION: 'Perubahan status tidak diizinkan.',
  STATUS_REASON_REQUIRED: 'Alasan perubahan status wajib diisi.',
  PRIORITY_REASON_REQUIRED: 'Alasan perubahan prioritas wajib diisi.',
  INVALID_GUARD: 'Pilih satpam yang aktif.',
  ROUTE_INACTIVE: 'Rute tersebut tidak aktif.',
  SCHEDULE_CANCELLED: 'Jadwal tersebut sudah dibatalkan.',
  SCHEDULE_IN_USE: 'Jadwal punya riwayat tugas atau patroli sehingga tidak bisa dihapus permanen. Batalkan jadwal saja.',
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
