import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/AuditLogPage.vue'), 'utf8');

describe('AuditLogPage contract', () => {
  it('shows structured before/after values plus device and IP', () => {
    for (const token of ['before_values', 'after_values', 'ip_address', 'device_id', 'actor?.name', 'Sebelum', 'Sesudah']) {
      expect(page).toContain(token);
    }
  });

  it('offers quick filters for anomaly-prone actions', () => {
    for (const action of ['device.revoked', 'guard.deactivated', 'patrol.checkpoint_skipped', 'qr.revoked']) {
      expect(page).toContain(action);
    }
    expect(page).toContain('activeFilters');
  });
});
