import { describe, expect, it } from 'vitest';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { defaultReportRange } from '../../src/api/reports';

const read = (path: string) => existsSync(resolve(process.cwd(), path)) ? readFileSync(resolve(process.cwd(), path), 'utf8') : '';
const page = read('src/pages/admin/ReportsPage.vue');
const apiModule = read('src/api/reports.ts');
const router = read('src/router/index.ts');
const shell = read('src/layouts/AppShell.vue');

describe('ReportsPage contract', () => {
  it('renders summary and breakdown tables with filters', () => {
    for (const token of ['Ekspor CSV', 'completion_rate', 'by_period', 'by_guard', 'by_route', 'incidents_by_category', 'group_by', 'appliedFilters', 'Eksekusi penugasan', 'assignment_execution', 'target_rounds', 'completed_rounds', 'force_complete_reason']) {
      expect(page).toContain(token);
    }
  });

  it('defaults the report range to the local month start and today', () => {
    expect(defaultReportRange(new Date(2026, 11, 9, 0, 30))).toEqual({ from: '2026-12-01', to: '2026-12-09' });
  });

  it('downloads the filtered CSV as a blob', () => {
    expect(apiModule).toContain('/admin/reports/operations');
    expect(apiModule).toContain('responseType');
    expect(apiModule).toContain('blob');
    expect(page).toContain('downloadOperationsCsv');
  });

  it('is routed and linked from the sidebar', () => {
    expect(router).toContain('admin/reports');
    expect(shell).toContain('to="/admin/reports"');
  });

  it('uses relational dropdowns instead of UUID text inputs', () => {
    expect(page).toContain("admin.list('/admin/buildings'");
    expect(page).toContain("admin.list('/admin/routes'");
    expect(page).toContain("admin.list('/admin/guards'");
    expect(page).toContain('v-model="filters.building_id"');
    expect(page).toContain('v-model="filters.route_id"');
    expect(page).toContain('v-model="filters.guard_user_id"');
    expect(page).not.toContain('placeholder="UUID gedung"');
    expect(page).not.toContain('placeholder="UUID rute"');
    expect(page).not.toContain('placeholder="UUID satpam"');
  });
});
