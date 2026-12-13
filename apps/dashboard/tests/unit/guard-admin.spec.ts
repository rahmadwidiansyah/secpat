import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/GuardAdmin.vue'), 'utf8');

describe('GuardAdmin contract', () => {
  it('provides create and edit fields without password on edit', () => {
    expect(page).toContain('Tambah Satpam');
    expect(page).toContain('employee_number');
    expect(page).toContain('hired_at');
    expect(page).toContain('!editor');
    expect(page).toContain('createGuard');
    expect(page).toContain('updateGuard');
    expect(page).toContain('if (isCreate)');
  });

  it('deactivates guards through the status update flow', () => {
    expect(page).toContain('Nonaktifkan');
    expect(page).toContain("status: 'inactive'");
    expect(page).toContain('deactivateTarget');
  });
});
