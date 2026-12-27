import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import summary from '../fixtures/operations-summary.json';
import { executionStatusLabel } from '../../src/lib/assignmentStatus';

const read = (path: string) => readFileSync(resolve(process.cwd(), path), 'utf8');
const overview = read('src/pages/OverviewPage.vue');
const schedule = read('src/pages/admin/ScheduleAdmin.vue');
const reports = read('src/pages/admin/ReportsPage.vue');

describe('cross-page operational consistency', () => {
  it('uses human fallback labels instead of overview guard ids', () => {
    expect(overview).toContain("displayName(duty.guard_name, 'Nama tidak tersedia')");
    expect(overview).not.toContain('{{ duty.guard_name ?? duty.guard_user_id }}');
  });

  it('uses one label for every fixture execution status', () => {
    for (const status of Object.keys(summary.by_execution_status)) {
      expect(executionStatusLabel(status)).not.toBe('-');
    }
  });

  it('keeps the assignment summary contract on every page', () => {
    expect(overview).toContain('assignment_summary');
    expect(overview).toContain('by_execution_status');
    expect(overview).toContain('online_count');
    expect(schedule).toContain('executionFilter');
    expect(schedule).toContain('assignmentStatus');
    expect(schedule).toContain('matchingAssignmentCount');
    expect(reports).toContain('assignment_execution');
    expect(reports).toContain('execution_status');
    expect(reports).toContain('row.assignment_id');
  });
});
