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

  it('falls back to the server message and then the fallback', () => {
    expect(errorMessage({ response: { data: { message: 'Server menolak.' } } }, 'Gagal.')).toBe('Server menolak.');
    expect(errorMessage(new Error('network'), 'Gagal.')).toBe('Gagal.');
  });
});
