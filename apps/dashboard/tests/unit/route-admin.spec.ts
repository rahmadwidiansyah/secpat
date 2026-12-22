import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/RouteAdmin.vue'), 'utf8');

describe('RouteAdmin contract', () => {
  it('supports route settings and ordered checkpoint requirements', () => {
    for (const field of ['sequence_mode', 'estimated_duration_minutes', 'selfie_min', 'selfie_max', 'is_active', 'checkpoint_id', 'sequence_order', 'is_required', 'photo_required', 'minimum_dwell_seconds', 'notes']) {
      expect(page).toContain(field);
    }
    expect(page).toContain('Rute versi baru berlaku untuk sesi patroli baru');
  });

  it('hydrates saved route details and keeps order contiguous', () => {
    expect(page).toContain("admin.get('/admin/routes'");
    expect(page).toContain('resequence');
    expect(page).toContain('sequence_order: index + 1');
  });

  it('lets a supervisor delete a route with confirmation and in-use feedback', () => {
    for (const token of [
      'removeRoute',
      "admin.remove('/admin/routes'",
      'window.confirm',
      'RESOURCE_IN_USE',
      'Nonaktifkan saja',
      'Hapus rute',
      'Menghapus',
    ]) {
      expect(page).toContain(token);
    }
  });

  it('auto-generates route codes with a regenerate button and keeps manual edits', () => {
    for (const token of ['routeCode', 'regenerateCode', 'codeTouched', 'code-input-row', 'Buat ulang kode']) {
      expect(page).toContain(token);
    }
  });
});
