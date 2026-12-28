import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/GuardAdmin.vue'), 'utf8');

describe('GuardAdmin contract', () => {
  it('provides create and edit fields without password on edit', () => {
    expect(page).toContain('Tambah Akun');
    expect(page).toContain('employee_number');
    expect(page).toContain('hired_at');
    expect(page).toContain('!editor');
    expect(page).toContain('createGuard');
    expect(page).toContain('updateGuard');
    expect(page).toContain('if (isCreate)');
  });

  it('groups account fields under clear sections with guidance', () => {
    for (const token of [
      'form-section-head',
      'form-section-help',
      'Identitas akun',
      'Password awal',
      'Kepegawaian &amp; akses',
      'Security menjalankan patroli; Admin mengelola data dan jadwal.',
      "input:not([type='checkbox'])",
    ]) {
      expect(page).toContain(token);
    }
  });

  it('deactivates guards through the status update flow', () => {
    expect(page).toContain('Nonaktifkan');
    expect(page).toContain("status: 'inactive'");
    expect(page).toContain('deactivateTarget');
  });
});
