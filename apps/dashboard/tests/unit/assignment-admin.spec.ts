import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/AssignmentAdmin.vue'), 'utf8');

describe('AssignmentAdmin contract', () => {
  it('uses dropdowns for all relations', () => {
    for (const model of ['form.schedule_id', 'form.guard_user_id', 'form.route_id']) {
      expect(page).toContain(`v-model="${model}"`);
    }
    expect(page).toContain('admin.list(\'/admin/schedules\'');
    expect(page).toContain('admin.list(\'/admin/guards\'');
    expect(page).toContain('admin.list(\'/admin/routes\'');
    expect(page).not.toContain('Guard user ID');
    expect(page).not.toContain('Route ID');
  });

  it('prefills the schedule from the query string', () => {
    expect(page).toContain('route.query.schedule_id');
  });

  it('shows human-readable relations and supports edit/cancel', () => {
    for (const token of ['a.guard_user?.name', 'a.route?.code', 'a.schedule?.shift?.name', 'updateAssignment', 'cancelAssignment', 'Batalkan']) {
      expect(page).toContain(token);
    }
  });

  it('shows the schedule window read-only instead of manual times', () => {
    expect(page).toContain('window_start_at');
    expect(page).toContain('window_end_at');
    expect(page).not.toContain('v-model="form.window_start_at"');
  });

  it('opens the create form from the Tambah button even when the form is empty', () => {
    expect(page).toContain('creating.value = true');
    expect(page).toContain('v-if="creating || editing"');
  });

  it('shows save errors in an error notice', () => {
    expect(page).toContain('messageError');
    expect(page).toContain("['notice', messageError ? 'error' : '']");
  });

  it('opens the prefilled form when arriving from a schedule link', () => {
    expect(page).toMatch(/prefill[\s\S]{0,240}creating\.value = true/);
  });

  it('only offers active guards for a new assignment', () => {
    expect(page).toContain("status === 'active'");
  });

  it('offers permanent delete only for cancelled assignments', () => {
    for (const token of ['purgeAssignment', 'confirmPurge', 'Hapus permanen', "a.status === 'cancelled'"]) {
      expect(page).toContain(token);
    }
  });
});
