import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const styles = readFileSync(resolve(process.cwd(), 'src/styles.css'), 'utf8');
const shell = readFileSync(resolve(process.cwd(), 'src/layouts/AppShell.vue'), 'utf8');
const qrPage = readFileSync(resolve(process.cwd(), 'src/pages/admin/QrCodeAdmin.vue'), 'utf8');

describe('dashboard UI contracts', () => {
  it('uses a visible active router state and 44px control targets', () => {
    expect(styles).toContain('.nav-item.router-link-active');
    expect(styles).toContain('min-height: 44px');
  });

  it('contains tables responsively instead of leaking width', () => {
    expect(styles).toContain('.table-wrap');
    expect(styles).toContain('overflow-x: auto');
  });

  it('does not advertise an unsupported QR note field', () => {
    expect(qrPage).not.toContain('v-model="note"');
  });

  it('does not keep a document navigation item mapped to incidents', () => {
    expect(shell).not.toContain('to="/admin/documents"');
  });

  it('styles warning chips, evidence thumbnails and filter rows', () => {
    expect(styles).toContain('.status-chip.warn');
    expect(styles).toContain('.evidence-thumb');
    expect(styles).toContain('.filters');
  });

  it('styles relational forms, row actions, and schedule status chips', () => {
    for (const token of ['.row-actions', '.inline-form', '.field-help', '.st-published', '.st-cancelled']) {
      expect(styles).toContain(token);
    }
  });
});
