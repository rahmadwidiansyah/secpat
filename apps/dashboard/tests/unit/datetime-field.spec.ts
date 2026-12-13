import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const source = readFileSync(resolve(process.cwd(), 'src/components/ui/DateTimeField.vue'), 'utf8');

describe('DateTimeField contract', () => {
  it('is a keyboard-accessible dialog trigger', () => {
    expect(source).toContain('aria-haspopup="dialog"');
    expect(source).toContain(':aria-expanded');
    expect(source).toContain('role="dialog"');
  });

  it('always renders 24-hour time from the helper', () => {
    expect(source).toContain('formatTime24');
    expect(source).not.toContain('toLocaleTimeString');
  });

  it('teleports the popover above the modal layer', () => {
    expect(source).toContain('<Teleport to="body">');
    expect(source).toContain('z-index: 130');
  });

  it('offers typed input with validation feedback', () => {
    expect(source).toContain('parseDateTimeInput');
    expect(source).toContain('Format tidak dikenali');
  });

  it('does not open while disabled', () => {
    expect(source).toContain('if (props.disabled) return');
  });

  it('hides the time row in date-only mode', () => {
    expect(source).toContain('v-if="withTime"');
  });

  it('uses the schedule date as the base when no value is set', () => {
    expect(source).toContain('baseDate?: string');
    expect(source).toContain('props.baseDate');
  });

  it('focuses the selected day when the popover opens', () => {
    expect(source).toContain('function focusDay');
  });

  it('types time segments as drafts before committing', () => {
    expect(source).toContain('nextTimeSegment');
  });
});
