import { describe, expect, it } from 'vitest';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const reportPath = resolve(process.cwd(), '../../docs/dashboard-ui-ux-audit.md');

const routes = [
  '/login',
  '/setup',
  '/overview',
  '/map',
  '/incidents',
  '/incidents/:id',
  '/admin/guards',
  '/admin/devices',
  '/admin/settings',
  '/admin/buildings',
  '/admin/directory',
  '/admin/directory/:floorId',
  '/admin/zones',
  '/admin/checkpoints',
  '/admin/qr-codes',
  '/admin/routes',
  '/admin/shifts',
  '/admin/schedules',
  '/admin/assignments',
  '/admin/face-verifications',
  '/admin/reports',
  '/admin/audit-logs',
  '/admin/duty',
  '/admin/patrol',
  '/admin/patrol/:id',
  'not-found',
];

describe('dashboard UI/UX audit report', () => {
  it('documents every dashboard route and audit section', () => {
    expect(existsSync(reportPath)).toBe(true);
    const report = readFileSync(reportPath, 'utf8');

    for (const route of routes) expect(report).toContain(route);
    for (const section of ['Temuan', 'Perubahan', 'Verifikasi', 'Ditunda']) {
      expect(report).toContain(`## ${section}`);
    }
  });
});
