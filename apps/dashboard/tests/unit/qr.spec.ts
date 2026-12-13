import { describe, expect, it, vi } from 'vitest';
import { downloadPdf, qrFilename, toPngDataUrl, type PdfFactory } from '../../src/lib/qr';

describe('QR exports', () => {
  it('names downloads after the checkpoint and QR version', () => {
    expect(qrFilename('Pintu Utama', 3)).toBe('Pintu-Utama-v3');
    expect(qrFilename('  ', 2)).toBe('checkpoint-qr-v2');
  });

  it('renders signed payload as a PNG data URL', async () => {
    const result = await toPngDataUrl('{"signed":"payload"}', 256);
    expect(result).toMatch(/^data:image\/png;base64,/);
  });

  it('passes signed payload image and print metadata into PDF generation', async () => {
    const pdf = { setFontSize: vi.fn(), text: vi.fn(), addImage: vi.fn(), save: vi.fn() };
    const factory = vi.fn(() => pdf) as unknown as PdfFactory;
    await downloadPdf('{"signed":"payload"}', { code: 'CP-1', name: 'Pintu Utama', version: 3, issuedAt: '2026-12-09T08:00:00Z' }, factory);
    expect(factory).toHaveBeenCalledWith({ unit: 'mm', format: 'a6', orientation: 'portrait' });
    expect(pdf.addImage).toHaveBeenCalledWith(expect.stringMatching(/^data:image\/png;base64,/), 'PNG', 13, 28, 80, 80);
    expect(pdf.text).toHaveBeenCalledWith('CP-1', 10, 14);
    expect(pdf.text).toHaveBeenCalledWith('Pintu Utama', 10, 22);
    expect(pdf.save).toHaveBeenCalledWith('Pintu-Utama-v3.pdf');
  });
});
