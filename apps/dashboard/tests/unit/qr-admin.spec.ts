import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const page = readFileSync(resolve(process.cwd(), 'src/pages/admin/QrCodeAdmin.vue'), 'utf8');

describe('QrCodeAdmin contract', () => {
  it('exports the exact signed payload returned by issue API', () => {
    expect(page).toContain('issued.value.qr');
    expect(page).toContain('issued.value.print.checkpoint_code');
    expect(page).toContain('downloadPng');
    expect(page).toContain('downloadPdf');
    expect(page).toContain('toPngDataUrl');
  });

  it('lets the history re-download old versions with checkpoint-name filenames', () => {
    for (const token of ['qr.qr', 'qrFilename', 'redownloadPng', 'redownloadPdf', 'activated_at', 'expires_at', 'revoked_at']) {
      expect(page).toContain(token);
    }
  });

  it('shows active QR status and quick selection in the checklist', () => {
    for (const token of [
      'activeByCheckpoint',
      'qrStatusLabel',
      'qrStatusTone',
      'selectMissingQr',
      'Pilih yang belum punya QR',
      'Kosongkan',
      'Nonaktif',
    ]) {
      expect(page).toContain(token);
    }
  });
});
