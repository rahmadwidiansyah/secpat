import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/FaceVerificationReviewPage.vue'), 'utf8');

describe('FaceVerificationReviewPage contract', () => {
  it('shows captured media and GPS without raw scores', () => {
    for (const token of ['gps', 'media', 'download_path', 'apiUrl', 'Perlu review', 'sha256']) {
      expect(page).toContain(token);
    }
    expect(page).not.toContain('r.similarity_score');
  });
});
