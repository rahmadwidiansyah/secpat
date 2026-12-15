import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/ScheduleAdmin.vue'), 'utf8');
const api = readFileSync(resolve(process.cwd(), 'src/api/admin.ts'), 'utf8');

describe('ScheduleAdmin contract', () => {
  it('offers the full schedule workflow', () => {
    for (const token of ['Tambah jadwal', 'createSchedule', 'updateSchedule', 'cancelSchedule', 'publishSchedule', 'Atur penugasan', 'Batalkan']) {
      expect(page).toContain(token);
    }
  });

  it('chooses a shift instead of typing an id', () => {
    expect(page).toContain('v-model="form.shift_id"');
    expect(page).toContain('<DateTimeField');
    expect(page).toContain(':with-time="false"');
    expect(page).toContain(':default-time="shiftStart"');
    expect(page).toContain(':default-time="shiftEnd"');
    expect(page).not.toContain('type="date"');
    expect(page).not.toContain('type="datetime-local"');
    expect(page).not.toContain('Schedule ID');
  });

  it('shows relation labels, counts, and status chips', () => {
    expect(page).toContain('s.shift?.name');
    expect(page).toContain('assignments_count');
    expect(page).toContain('status-chip');
  });

  it('links a schedule to the assignment page', () => {
    expect(page).toContain('query: { schedule_id');
    expect(api).toContain("update('/admin/schedules', id, { status: 'cancelled' })");
  });

  it('bases empty time fields on the schedule date', () => {
    expect(page).toContain(':base-date="form.duty_date"');
  });

  it('offers permanent delete only for cancelled schedules', () => {
    for (const token of ['purgeSchedule', 'confirmPurge', 'Hapus permanen', "sc.status === 'cancelled'"]) {
      expect(page).toContain(token);
    }
  });

  it('shows server conflicts in an error notice', () => {
    expect(page).toContain('messageError');
    expect(page).toContain("['notice', messageError ? 'error' : '']");
  });
});
