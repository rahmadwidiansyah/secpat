import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const dutyPage = readFileSync(resolve(process.cwd(), 'src/pages/admin/DutyMonitorPage.vue'), 'utf8');
const patrolPage = readFileSync(resolve(process.cwd(), 'src/pages/admin/PatrolMonitorPage.vue'), 'utf8');
const modal = readFileSync(resolve(process.cwd(), 'src/components/ui/ModalDialog.vue'), 'utf8');

describe('duty & patrol monitor and modal contracts', () => {
  it('shows presence and duty context together in DutyMonitorPage', () => {
    expect(dutyPage).toContain("admin.list('/admin/presences')");
    expect(dutyPage).toContain("admin.list('/admin/duty-sessions'");
    expect(dutyPage).toContain("admin.list('/admin/patrol-sessions'");
    expect(dutyPage).toContain('row.name');
    expect(dutyPage).toContain('row.username');
    expect(dutyPage).toContain('row.device_name');
    expect(dutyPage).toContain('Aktivitas terakhir');
    expect(dutyPage).toContain('formatDateTime(row.lastActivityAt)');
    expect(dutyPage).toContain('Online, belum mulai tugas');
    expect(dutyPage).toContain('Sedang bertugas · presence tidak segar');
    expect(dutyPage).toContain('Konteks tugas belum tersedia');
    expect(dutyPage).toContain('Personel & Tugas');
    expect(dutyPage).toContain('Sedang patroli');
    expect(dutyPage).toContain('Perlu perhatian');
    expect(dutyPage).toContain('lastActivityAt');
    expect(dutyPage).toContain('Aktivitas terakhir');
    expect(dutyPage).toContain('PageTopbar');
  });

  it('uses dropdowns instead of raw UUID text inputs in PatrolMonitorPage', () => {
    expect(patrolPage).toContain("admin.list('/admin/guards'");
    expect(patrolPage).toContain("admin.list('/admin/routes'");
    expect(patrolPage).not.toContain('placeholder="UUID satpam"');
    expect(patrolPage).not.toContain('placeholder="UUID rute"');
  });

  it('provides Escape close and focus management in ModalDialog', () => {
    expect(modal).toContain('role="dialog"');
    expect(modal).toContain('aria-modal="true"');
    expect(modal).toContain("e.key === 'Escape'");
    expect(modal).toContain("e.key !== 'Tab'");
  });
});
