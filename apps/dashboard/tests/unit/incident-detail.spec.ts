import { afterEach, describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { api } from '../../src/api/client';
import { evidenceUrl } from '../../src/api/incidents';

const page = readFileSync(resolve(process.cwd(), 'src/pages/IncidentDetailPage.vue'), 'utf8');
const errors = readFileSync(resolve(process.cwd(), 'src/api/errors.ts'), 'utf8');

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

  it('uses the validated follow-up update route', () => {
    expect(page).toContain('updateIncidentAssignment');
    expect(page).toContain('doMarkAssignment');
    expect(page).not.toContain('Pembaruan status tindak lanjut belum tersedia');
  });

  it('uses distinct follow-up state labels', () => {
    expect(page).toContain('incidentAssignmentStatusLabel');
  });

  it('assigns an incident through an active-guard dropdown', () => {
    expect(page).toContain("listAdmin('/admin/guards'");
    expect(page).toContain("status: 'active'");
    expect(page).toContain('Pilih satpam');
    expect(page).toContain('availableGuards');
    expect(page).toContain('v-model="assigned"');
    expect(page).not.toContain('User ID satpam');
  });

  it('status-only save does not require a priority reason', () => {
    const start = page.indexOf('async function saveStatus');
    const end = page.indexOf('async function savePriority');
    expect(start).toBeGreaterThan(-1);
    expect(end).toBeGreaterThan(start);
    const saveStatus = page.slice(start, end);
    expect(saveStatus).toContain('changeStatus');
    expect(saveStatus).not.toContain('changePriority');
    expect(saveStatus).not.toContain('reason.value');
  });

  it('priority-only save requires a reason and does not call status', () => {
    const start = page.indexOf('async function savePriority');
    const end = page.indexOf('async function doReject');
    expect(start).toBeGreaterThan(-1);
    expect(end).toBeGreaterThan(start);
    const savePriority = page.slice(start, end);
    expect(savePriority).toContain('changePriority');
    expect(savePriority).not.toContain('changeStatus');
    expect(savePriority).toContain('reason.value');
  });

  it('initializes the status selector from the current incident status', () => {
    expect(page).toContain('status.value = i.status;');
    expect(page).not.toContain('status.value = i.allowed_status_transitions?.[0] ?? i.status;');
  });

  it('offers only server-allowed status transitions', () => {
    for (const token of [
      'allowed_status_transitions',
      'allowedStatusOptions',
      'needsStatusReason',
    ]) {
      expect(page).toContain(token);
    }
    expect(errors).toContain('STATUS_REASON_REQUIRED');
    expect(errors).toContain('INVALID_STATUS_TRANSITION');
  });

  it('requires a completion note for follow-up', () => {
    expect(errors).toContain('ASSIGNMENT_NOTE_REQUIRED');
    expect(page).toContain('Catatan penyelesaian wajib diisi.');
    expect(page).toContain('pendingAssignment.note');
  });

  it('does not keep the combined triage action', () => {
    expect(page).not.toContain('saveTriage');
    expect(page).not.toContain('Ubah triage');
    expect(page).toContain('Ubah status');
    expect(page).toContain('Ubah prioritas');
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
