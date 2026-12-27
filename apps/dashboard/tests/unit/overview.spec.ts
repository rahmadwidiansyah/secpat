import { describe, expect, it } from 'vitest';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const read = (path: string) => existsSync(resolve(process.cwd(), path)) ? readFileSync(resolve(process.cwd(), path), 'utf8') : '';
const page = read('src/pages/OverviewPage.vue');
const apiModule = read('src/api/overview.ts');
const router = read('src/router/index.ts');
const shell = read('src/layouts/AppShell.vue');
const login = read('src/pages/LoginPage.vue');

describe('OverviewPage contract', () => {
  it('polls the overview query with cleanup-friendly options', () => {
    for (const token of ['useQuery', 'refetchInterval: OVERVIEW_REFRESH_MS', 'refetchIntervalInBackground: false', 'staleTime: 10000', 'on_duty', 'patrol_today', 'urgent', 'device_alerts', 'review_queue_count', 'Segarkan', 'assignment_summary', 'Petugas online', 'Petugas bertugas', 'Terlewat', 'Ringkasan penugasan belum tersedia', '/admin/schedules']) {
      expect(page).toContain(token);
    }
  });

  it('calls the admin overview endpoint', () => {
    expect(apiModule).toContain('/admin/overview');
  });

  it('labels major overview sections and avoids a duplicate urgent header badge', () => {
    expect(page).toContain('aria-labelledby="overview-kpi-title"');
    expect(page).toContain('id="overview-kpi-title"');
    expect(page).not.toContain('Urgent aktif</span>');
  });

  it('becomes the landing page', () => {
    expect(router).toContain("redirect: '/overview'");
    expect(router).toContain("path: 'overview'");
    expect(shell).toContain('to="/overview"');
    expect(login).toContain("router.push('/overview')");
  });
});
