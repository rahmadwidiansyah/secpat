import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { createSSRApp } from 'vue';
import { renderToString } from '@vue/server-renderer';
import LoadingState from '../../src/components/state/LoadingState.vue';

const source = readFileSync(resolve(process.cwd(), 'src/components/state/LoadingState.vue'), 'utf8');
const styles = readFileSync(resolve(process.cwd(), 'src/styles.css'), 'utf8');

describe('LoadingState', () => {
  it('waits briefly before showing so fast responses do not flash a loader', () => {
    expect(source).toContain('delay: 180');
    expect(source).toContain('setTimeout');
    expect(source).toContain('clearTimeout');
  });

  it('stays hidden on first render until the delay elapses', async () => {
    const html = await renderToString(createSSRApp(LoadingState));
    expect(html).not.toContain('loading-state');
  });

  it('renders an accessible skeleton when the delay is zero', async () => {
    const html = await renderToString(
      createSSRApp(LoadingState, { delay: 0, label: 'Memuat sesi', rows: 2 }),
    );
    expect(html).toContain('role="status"');
    expect(html).toContain('aria-busy="true"');
    expect(html).toContain('Memuat sesi');
    expect(html).toContain('sr-only');
    expect(html).toContain('loading-skeleton');
    expect(html.match(/class="loading-row"/g)).toHaveLength(2);
  });

  it('styles the skeleton without reusing the dashed empty-state surface', () => {
    for (const token of ['.loading-skeleton', '.loading-row', '.loading-bar', '@keyframes loadingPulse', '.sr-only']) {
      expect(styles).toContain(token);
    }
    expect(styles).toMatch(/\.state\.loading-state\s*\{[^}]*border: 1px solid var\(--glass-border-color\)/s);
  });
});
