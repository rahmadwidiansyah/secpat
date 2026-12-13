import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/IncidentDetailPage.vue'), 'utf8');
const admin = readFileSync(resolve(process.cwd(), 'src/api/admin.ts'), 'utf8');
const incidents = readFileSync(resolve(process.cwd(), 'src/api/incidents.ts'), 'utf8');

describe('incident action media contract', () => {
  it('uploads a resolution photo before sending the action', () => {
    for (const token of ['resolutionFile', 'resolutionInput', 'uploadMedia']) {
      expect(page).toContain(token);
    }
    expect(admin).toContain('/admin/media');
    expect(admin).toContain('FormData');
    expect(incidents).toContain('media_ids');
  });
});
