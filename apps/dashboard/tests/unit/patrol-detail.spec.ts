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

  it('uses one exclusive tab panel at a time and keeps the active tab in the URL query', () => {
    for (const token of [
      'useRouter',
      'route.query.tab',
      'router.push',
      'DETAIL_TABS',
      'activeTab',
      'role="tablist"',
      'role="tab"',
      'role="tabpanel"',
      'aria-selected',
      'aria-controls',
      'aria-labelledby',
      'onTabKeydown',
      'ArrowRight',
      'Home',
      'End',
      'v-if="activeTab === \'checkpoint\'"',
      'v-else-if="activeTab === \'findings\'"',
      'v-else-if="activeTab === \'evidence\'"',
      'v-else-if="activeTab === \'activity\'"',
    ]) {
      expect(page).toContain(token);
    }
    expect(page.match(/role="tabpanel"/g)).toHaveLength(4);
    expect(page).not.toMatch(/detail-panel[^>]*v-show/);
  });

  it('summarises metrics, filters each section, and jumps between sections from attention links', () => {
    for (const token of [
      'Checkpoint dikunjungi',
      'Verifikasi wajah',
      'window.print',
      'Cetak ringkasan',
      'durationLabel',
      'checkpointQuery',
      'checkpointStatusFilter',
      'findingQuery',
      'findingStatusFilter',
      'evidenceQuery',
      'eventQuery',
      'eventStatusFilter',
      'Ringkasan aktivitas',
      'Jenis aktivitas',
      'Validasi event',
      'Event terakhir',
      'Menampilkan',
      'Tidak ada checkpoint cocok',
      'Tidak ada temuan cocok',
      'Tidak ada bukti cocok',
      'Tidak ada event cocok',
      'SECTION_TABS',
      'target.focus({ preventScroll: true })',
      'scrollIntoView',
    ]) {
      expect(page).toContain(token);
    }
  });

  it('shows checkpoint media in detail, named evidence, and named timeline checkpoints', () => {
    for (const token of [
      'selectedCheckpointEvidence',
      'AuthorizedImage',
      'evidenceTitle',
      'evidenceSubtitle',
      'formatEventCheckpointTitle',
      'resolveEventCheckpoint',
      'eventMediaLabel',
      'Foto checkpoint',
    ]) {
      expect(page).toContain(token);
    }
  });

  it('renders attention counts as tab badges instead of the attention strip', () => {
    expect(page).not.toContain('attention-strip');
    expect(page).not.toContain('Perlu perhatian');
    expect(page).not.toContain('attentionItems');
    for (const token of ['detail-tab-alert', 'tabAlertCount', 'alertCountForTab', 'perlu perhatian']) {
      expect(page).toContain(token);
    }
  });

  it('defines print styling that hides navigation chrome and keep content readable', () => {
    for (const token of ['@media print', ':global(.sidebar)', ':global(.topbar)', '.detail-tabs', 'break-inside: avoid']) {
      expect(page).toContain(token);
    }
  });

  it('is routed from the monitor list', () => {
    expect(router).toContain('admin/patrol/:id');
    expect(monitor).toContain('admin/patrol/');
  });
});
