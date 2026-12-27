import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

describe('AppShell nested route rendering contract', () => {
  const source = readFileSync(resolve(process.cwd(), 'src/layouts/AppShell.vue'), 'utf8');
  const styles = readFileSync(resolve(process.cwd(), 'src/styles.css'), 'utf8');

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
    expect(source).toContain('const configOpen = ref(false)');
  });

  it('exposes and supports the mobile navigation drawer with the keyboard', () => {
    expect(source).toContain('id="primary-sidebar"');
    expect(source).toContain("event.key === 'Escape'");
    expect(source).toContain("event.key !== 'Tab'");
    expect(source).toContain('tabindex="-1"');
    expect(source).not.toContain(':aria-modal="mobileOpen ? \'true\' : undefined"');
  });

  it('makes the skip-link target a focusable semantic main element', () => {
    expect(source).toMatch(/<main\s+id="main-content"\s+class="content main-area"\s+tabindex="-1">/);
  });

  it('describes the theme control as the action it will perform', () => {
    expect(source).toContain(':aria-label="isDark ? \'Aktifkan mode terang\' : \'Aktifkan mode gelap\'"');
  });

  it('groups configuration links under one aligned hierarchy with an accessible toggle', () => {
    expect(source).toContain('aria-controls="config-nav"');
    expect(source).toContain('id="config-nav"');
    expect(source).toContain('class="nav-subgroup"');
    expect(source).toContain('class="nav-sublist"');
    expect(source).not.toContain('nav-item-sub');
    expect(source).not.toContain("transition: 'transform 0.2s'");
  });

  it('uses the unified sidebar styles for active items and the theme switch', () => {
    expect(styles).toContain('--nav-active-bg');
    expect(styles).toContain('--nav-active-border');
    expect(styles).toContain('.nav-label-toggle.is-active');
    expect(styles).not.toContain('inset 2px 0 0 var(--text-primary)');
    expect(styles).toContain('[data-theme="dark"] .switch-dot');
  });
});
