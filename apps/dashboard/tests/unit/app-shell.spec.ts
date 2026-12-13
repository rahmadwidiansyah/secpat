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
});
