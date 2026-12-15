import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

describe('AppShell nested route rendering contract', () => {
  const source = readFileSync(resolve(process.cwd(), 'src/layouts/AppShell.vue'), 'utf8');

  it('renders child routes through RouterView instead of an empty slot', () => {
    expect(source).toMatch(/import \{[^}]*RouterView[^}]*\} from 'vue-router'/);
    expect(source).toContain('<RouterView />');
    expect(source).not.toContain('<slot />');
  });

  it('links every configuration page, including directory, zones, and checkpoints', () => {
    for (const path of ['/admin/buildings', '/admin/directory', '/admin/zones', '/admin/routes', '/admin/checkpoints', '/admin/qr-codes']) {
      expect(source).toContain(`to="${path}"`);
    }
  });

  it('opens the configuration group by default so its pages stay discoverable', () => {
    expect(source).toContain('const configOpen = ref(true)');
  });

  it('exposes and supports the mobile navigation drawer with the keyboard', () => {
    expect(source).toContain('id="primary-sidebar"');
    expect(source).toContain("event.key === 'Escape'");
    expect(source).toContain("event.key !== 'Tab'");
  });
});
