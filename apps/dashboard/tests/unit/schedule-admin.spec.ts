import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/ScheduleAdmin.vue'), 'utf8');
const api = readFileSync(resolve(process.cwd(), 'src/api/admin.ts'), 'utf8');
const styles = readFileSync(resolve(process.cwd(), 'src/styles.css'), 'utf8');

describe('ScheduleAdmin contract', () => {
  it('offers the full schedule workflow with inline assignments', () => {
    for (const token of [
      'Tambah jadwal',
      'createSchedule',
      'updateSchedule',
      'cancelSchedule',
      'publishSchedule',
      'Tambah petugas',
      'Edit rute',
      'Lihat patroli',
      'Batalkan',
      'executionStatusBadgeClass',
      'routeProgressLabel',
      '/admin/patrol/',
    ]) {
      expect(page).toContain(token);
    }
    expect(page).not.toContain('Atur penugasan');
    expect(page).not.toContain("path: '/admin/assignments'");
  });

  it('renders guard choices as labelled cards and groups modal sections with guidance', () => {
    for (const token of [
      'choice-card',
      'choice-card-copy',
      'choice-card-title',
      'choice-card-help',
      'form-section-head',
      'form-section-help',
      'form-empty',
      'guard-check-item',
      'Shift belum punya rute default',
      "input:not([type='checkbox'])",
    ]) {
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
    expect(page).toContain('shiftName(sc)');
    expect(page).toContain('assignments_count');
    expect(page).toContain('status-chip');
  });

  it('manages assignments inline from the shift template', () => {
    expect(page).toContain('templateRows');
    expect(page).toContain('openAddAssignment');
    expect(page).toContain('bulkCreateAssignments');
    expect(page).toContain('updateAssignment');
    expect(page).toContain('cancelAssignment');
    expect(page).toContain('assignmentEditLocked');
    expect(page).toContain('Terkunci');
    expect(page).toContain('Rute dan target dikunci karena tugas sudah dimulai.');
    expect(page).toContain('errorMessage(cause');
    expect(api).toContain("update('/admin/schedules', id, { status: 'cancelled' })");
  });

  it('lets a schedule choose active guards on creation', () => {
    expect(page).toContain('guard_user_ids');
    expect(page).toContain('Satpam (opsional)');
    expect(page).toContain('Rute default shift disalin ke tiap penugasan');
  });

  it('bases empty time fields on the schedule date', () => {
    expect(page).toContain(':base-date="form.duty_date"');
  });

  it('keeps shift wall-clock times and offers a follow-shift shortcut', () => {
    for (const token of ['followShift', 'Ikuti jam shift', 'wallClockToIso', 'isoToWallClock']) {
      expect(page).toContain(token);
    }
    expect(page).not.toContain('toDateTimeLocal');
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

  it('reports individual batch outcomes and becomes a full sheet on narrow screens', () => {
    for (const token of ['outcome', 'exists', 'Gagal menambah petugas']) {
      expect(page).toContain(token);
    }
    expect(api).toContain('assignment_id');
    expect(styles).toContain('@media (max-width: 768px)');
  });

  it('syncs derived filters, lock state, and publish confirmation with the URL', () => {    for (const token of [
      'useRoute',
      'useRouter',
      'executionFilter',
      'router.replace',
      'Terlewat',
      'Rute dan target dikunci karena tugas sudah dimulai',
      'confirmPublish',
      'Terbitkan jadwal ini?',
      'ValidationSummary',
    ]) {
      expect(page).toContain(token);
    }
  });
});
