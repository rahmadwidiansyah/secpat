import { afterEach, describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { api } from '../../src/api/client';
import { evidenceUrl } from '../../src/api/incidents';

const page = readFileSync(resolve(process.cwd(), 'src/pages/IncidentDetailPage.vue'), 'utf8');

describe('IncidentDetailPage contract', () => {
  it('shows urgent recipients with acknowledgement state and an empty state', () => {
    expect(page).toContain('Penerima broadcast');
    expect(page).toContain('acknowledged_at');
    expect(page).toContain('Belum');
    expect(page).toContain('inc.recipients?.length');
  });

  it('renders attachment and action media through the evidence download path', () => {
    expect(page).toContain('attachments');
    expect(page).toContain('download_path');
    expect(page).toContain('evidenceUrl');
    expect(page).toContain('media');
  });

  it('assigns an incident through an active-guard dropdown', () => {
    expect(page).toContain("listAdmin('/admin/guards'");
    expect(page).toContain("status: 'active'");
    expect(page).toContain('Pilih satpam');
    expect(page).toContain('availableGuards');
    expect(page).toContain('v-model="assigned"');
    expect(page).not.toContain('User ID satpam');
  });
});

describe('evidenceUrl', () => {
  const original = api.defaults.baseURL;
  afterEach(() => {
    api.defaults.baseURL = original;
  });

  it('resolves the path against an absolute API base origin', () => {
    api.defaults.baseURL = 'http://localhost:8000/api/v1';
    expect(evidenceUrl('/api/v1/evidences/abc/download')).toBe('http://localhost:8000/api/v1/evidences/abc/download');
  });

  it('keeps the path when the API base is relative instead of throwing', () => {
    api.defaults.baseURL = '/api/v1';
    expect(evidenceUrl('/api/v1/evidences/abc/download')).toBe('/api/v1/evidences/abc/download');
  });
});
