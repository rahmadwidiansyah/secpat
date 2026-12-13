import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/DeviceAdmin.vue'), 'utf8');

describe('DeviceAdmin contract', () => {
  it('shows app version and status-specific rows', () => {
    expect(page).toContain('app_version');
    expect(page).toContain('Versi aplikasi');
    expect(page).toContain("device.status !== 'revoked'");
  });

  it('requires a trimmed reason before sending revoke', () => {
    expect(page).toContain('!reason.value.trim()');
    expect(page).toContain('confirm-disabled="!reason.trim() || submitting"');
    expect(page).toContain('reason.value.trim()');
    expect(page).toContain('revokeDevice');
  });
});
