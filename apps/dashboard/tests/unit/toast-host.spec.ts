import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const app = readFileSync(resolve(process.cwd(), 'src/App.vue'), 'utf8');
const host = readFileSync(resolve(process.cwd(), 'src/components/state/ToastHost.vue'), 'utf8');

describe('ToastHost contract', () => {
  it('mounts the toast stack globally', () => {
    expect(app).toContain('<ToastHost');
  });

  it('renders dismissible notices above every overlay', () => {
    for (const token of ['toast-stack', 'aria-live', 'dismissToast', 'toast-error', 'toast-success', "toast.kind === 'error' ? 'alert' : 'status'"]) {
      expect(host).toContain(token);
    }
    expect(host).toContain('z-index: 200');
  });
});
