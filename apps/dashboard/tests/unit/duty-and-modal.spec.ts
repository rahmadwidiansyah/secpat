import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const dutyPage = readFileSync(resolve(process.cwd(), 'src/pages/admin/DutyMonitorPage.vue'), 'utf8');
const patrolPage = readFileSync(resolve(process.cwd(), 'src/pages/admin/PatrolMonitorPage.vue'), 'utf8');
const modal = readFileSync(resolve(process.cwd(), 'src/components/ui/ModalDialog.vue'), 'utf8');

describe('duty & patrol monitor and modal contracts', () => {
  it('displays guard name, route, device, and formatted timestamps in DutyMonitorPage', () => {
    expect(dutyPage).toContain('d.guard_user?.name');
    expect(dutyPage).toContain('formatDateTime(d.check_in_server_at)');
    expect(dutyPage).toContain('formatDateTime(d.check_out_server_at)');
    expect(dutyPage).toContain('statusBadgeClass');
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
