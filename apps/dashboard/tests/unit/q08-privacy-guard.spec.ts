import { describe, expect, it } from 'vitest';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, resolve } from 'node:path';

function sourceFiles(dir: string): string[] {
  return readdirSync(dir).flatMap((entry) => {
    const path = join(dir, entry);
    if (statSync(path).isDirectory()) return sourceFiles(path);
    return /\.(ts|vue)$/.test(entry) ? [path] : [];
  });
}

describe('Q-08 outbox privacy guard', () => {
  it('dashboard does not reference guard outbox internals or device-sensitive data', () => {
    const source = sourceFiles(resolve(process.cwd(), 'src'))
      .map((path) => readFileSync(path, 'utf8'))
      .join('\n');

    for (const forbidden of [
      'outbox_last_error',
      'device_payload',
      'biometric',
      '/sync/outbox',
      'rejected_outbox',
    ]) {
      expect(source).not.toContain(forbidden);
    }
  });
});
