import { describe, expect, it } from 'vitest';
import { errorMessage } from '../../src/api/errors';

describe('errorMessage', () => {
  it('joins Laravel validation errors', () => {
    const cause = { response: { data: { errors: { code: ['Kode sudah dipakai.'], name: ['Nama wajib diisi.'] } } } };
    expect(errorMessage(cause, 'Gagal.')).toBe('Kode sudah dipakai. Nama wajib diisi.');
  });

  it('maps known conflict codes to Indonesian copy', () => {
    const cause = { response: { data: { code: 'GUARD_SCHEDULE_OVERLAP', message: 'overlap' } } };
    expect(errorMessage(cause, 'Gagal.')).toBe('Satpam sudah punya penugasan pada jam tersebut.');
  });

  it('maps follow-up assignment codes', () => {
    expect(errorMessage({ response: { data: { code: 'INVALID_ASSIGNEE' } } }, 'Gagal.'))
      .toBe('Pilih satpam aktif.');
    expect(errorMessage({ response: { data: { code: 'ASSIGNMENT_ALREADY_EXISTS' } } }, 'Gagal.'))
      .toBe('Satpam sudah ditugaskan pada insiden ini.');
  });

  it('maps assignment lock codes to Indonesian copy', () => {
    expect(errorMessage({ response: { data: { code: 'ASSIGNMENT_ROUTES_LOCKED' } } }, 'Gagal.'))
      .toBe('Rute dan target terkunci karena tugas sudah dimulai.');
    expect(errorMessage({ response: { data: { code: 'ASSIGNMENT_HAS_ACTIVE_WORK' } } }, 'Gagal.'))
      .toBe('Penugasan tidak bisa dibatalkan karena masih ada tugas atau patroli berjalan.');
    expect(errorMessage({ response: { data: { code: 'PATROL_SESSION_IN_PROGRESS' } } }, 'Gagal.'))
      .toBe('Masih ada patroli berjalan. Selesaikan patroli terlebih dahulu.');
  });

  it('falls back to the server message and then the fallback', () => {
    expect(errorMessage({ response: { data: { message: 'Server menolak.' } } }, 'Gagal.')).toBe('Server menolak.');
    expect(errorMessage(new Error('network'), 'Gagal.')).toBe('Gagal.');
  });

  it('maps schedule-in-use to actionable copy', () => {
    expect(errorMessage({ response: { data: { code: 'SCHEDULE_IN_USE' } } }, 'Gagal.'))
      .toBe('Jadwal punya riwayat tugas atau patroli sehingga tidak bisa dihapus permanen. Batalkan jadwal saja.');
  });
});
