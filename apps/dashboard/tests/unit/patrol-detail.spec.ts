import { describe, expect, it } from 'vitest';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const pagePath = resolve(process.cwd(), 'src/pages/admin/PatrolDetailPage.vue');
const page = existsSync(pagePath) ? readFileSync(pagePath, 'utf8') : '';
const router = readFileSync(resolve(process.cwd(), 'src/router/index.ts'), 'utf8');
const monitor = readFileSync(resolve(process.cwd(), 'src/pages/admin/PatrolMonitorPage.vue'), 'utf8');

describe('PatrolDetailPage contract', () => {
  it('shows checkpoints, checklist, timeline, media, and face review state', () => {
    for (const token of ['checkpoints', 'checklist_results', 'occurred_at_device', 'received_at_server', 'download_path', 'face_verification', 'review_status', 'Perlu review']) {
      expect(page).toContain(token);
    }
    expect(page).not.toContain('similarity_score');
  });

  it('provides an evidence gallery with metadata and review marking', () => {
    for (const token of ['Galeri bukti', 'captured_at_device', 'sha256', 'data-testid', 'needs-review', 'evidenceFilter']) {
      expect(page).toContain(token);
    }
  });

  it('surfaces unlinked evidence and per-checkpoint requirements', () => {
    for (const token of ['Bukti belum tertaut', 'unlinked_media', 'selfie_challenges', 'Foto wajib', 'Selfie acak']) {
      expect(page).toContain(token);
    }
  });

  it('keeps the monitor list fresh while the tab is visible', () => {
    for (const token of ['setInterval', 'visibilityState', 'OPERATIONAL_MONITOR_REFRESH_MS', 'clearInterval']) {
      expect(monitor).toContain(token);
    }
  });

  it('lets a supervisor force-complete only a running patrol and shows the reason', () => {
    for (const token of [
      'forceCompletePatrolSession',
      "status === 'in_progress'",
      'Tandai selesai',
      'Alasan wajib diisi',
      'audit log',
      'force_completed',
      'forceCompleted',
    ]) {
      expect(page).toContain(token);
    }
  });

  it('groups findings and promotes only open unpromoted ones', () => {
    for (const token of [
      'Temuan',
      'findings',
      'promotePatrolFinding',
      'can_promote',
      'photo_count',
      'resolution_note',
      'report_number',
      'Rendah',
      'Sedang',
      'Tinggi',
      'Darurat',
      'Belum ditangani',
      'Sudah ditangani',
      'Promosikan ke insiden',
    ]) {
      expect(page).toContain(token);
    }
  });

  it('is routed from the monitor list', () => {
    expect(router).toContain('admin/patrol/:id');
    expect(monitor).toContain('admin/patrol/');
  });
});
