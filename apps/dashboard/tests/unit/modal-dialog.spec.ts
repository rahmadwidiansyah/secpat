import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

describe('ModalDialog accessibility contract', () => {
  const source = readFileSync(resolve(process.cwd(), 'src/components/ui/ModalDialog.vue'), 'utf8');
  const styles = readFileSync(resolve(process.cwd(), 'src/styles.css'), 'utf8');

  it('associates the visible title and subtitle with the dialog', () => {
    expect(source).toContain('aria-labelledby="modal-dialog-title"');
    expect(source).toContain('aria-describedby="modal-dialog-subtitle"');
    expect(source).toContain('id="modal-dialog-title"');
    expect(source).toContain('id="modal-dialog-subtitle"');
    expect(source).toContain('aria-label="Tutup"');
  });

  it('locks body scroll while open and restores it when closed', () => {
    expect(source).toContain("document.body.style.overflow = 'hidden'");
    expect(source).toContain("typeof document === 'undefined'");
    expect(source).toContain('previousBodyOverflow');
  });

  it('uses dynamic viewport height for mobile dialogs', () => {
    expect(styles).toContain('height: 100dvh');
    expect(styles).toContain('height: 100dvh');
  });
});
