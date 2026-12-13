import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

describe('ConfirmDialog accessibility contract', () => {
  const source = readFileSync(resolve(process.cwd(), 'src/components/state/ConfirmDialog.vue'), 'utf8');

  it('declares a modal dialog and keyboard escape behavior', () => {
    expect(source).toContain('role="dialog"');
    expect(source).toContain('aria-modal="true"');
    expect(source).toContain("e.key==='Escape'");
  });

  it('contains focus trap and focus restoration behavior', () => {
    expect(source).toContain("e.key!=='Tab'");
    expect(source).toContain('previouslyFocused?.focus?.()');
    expect(source).toContain('confirmRef.value?.focus()');
  });

  it('supports custom dialog content and a disabled confirm action', () => {
    expect(source).toContain('<slot />');
    expect(source).toContain('confirmDisabled');
    expect(source).toContain(':disabled="confirmDisabled"');
  });
});
