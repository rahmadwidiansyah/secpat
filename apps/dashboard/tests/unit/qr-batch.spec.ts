import { describe, expect, it, vi } from 'vitest';
import {
  activeQrFileName,
  drawQrCard,
  saveBlob,
  zipQrCards,
  type ActiveQrEntry,
  type ZipEntry,
} from '../../src/lib/qr';

const entry = (code: string, version = 1): ActiveQrEntry => ({
  checkpoint_code: code,
  checkpoint_name: `Nama ${code}`,
  version,
  activated_at: '2026-12-20T14:39:00Z',
  qr: `payload-${code}`,
});

describe('nama file QR aktif', () => {
  it('memakai kode checkpoint dan versi', () => {
    expect(activeQrFileName('GPO-SEKRE', 3)).toBe('GPO-SEKRE-v3.png');
  });

  it('membersihkan karakter yang tidak aman', () => {
    expect(activeQrFileName('GPO / Sekre', 1)).toBe('GPO-Sekre-v1.png');
  });
});

describe('penyusunan ZIP QR', () => {
  it('merender semua QR dan menyerahkan daftar file ke zip', async () => {
    const rendered: string[] = [];
    const received: ZipEntry[] = [];
    const zip = vi.fn(async (files: ZipEntry[]) => {
      received.push(...files);
      return new Blob(['zip-result']);
    });

    const result = await zipQrCards([entry('CP-A'), entry('CP-B')], {
      render: async (item) => {
        rendered.push(item.checkpoint_code);
        return new Blob([item.qr]);
      },
      zip,
    });

    expect(rendered).toEqual(['CP-A', 'CP-B']);
    expect(zip).toHaveBeenCalledTimes(1);
    expect(received.map((file) => file.name)).toEqual(['CP-A-v1.png', 'CP-B-v1.png']);
    expect(await result.text()).toBe('zip-result');
  });

  it('tidak menimpa file saat nama bentrok', async () => {
    const received: ZipEntry[] = [];
    await zipQrCards([entry('CP-A'), entry('CP-A')], {
      render: async () => new Blob(['x']),
      zip: async (files) => {
        received.push(...files);
        return new Blob(['zip']);
      },
    });

    expect(received.map((file) => file.name)).toEqual(['CP-A-v1.png', 'CP-A-v1-2.png']);
  });
});

describe('kartu QR', () => {
  function fakeContext() {
    const texts: string[] = [];
    const ctx = {
      fillStyle: '',
      font: '',
      textAlign: '',
      textBaseline: '',
      fillRect: () => {},
      beginPath: () => {},
      roundRect: () => {},
      fill: () => {},
      drawImage: () => {},
      fillText: (text: string) => texts.push(text),
    };
    return { ctx, texts };
  }

  it('menggambar kode, nama, dan footer versi pada kartu', () => {
    const { ctx, texts } = fakeContext();
    drawQrCard(
      ctx as unknown as CanvasRenderingContext2D,
      { code: 'GPO-SEKRE', name: 'Ruang Sekretariat', version: 1, issuedAt: '2026-12-20T14:39:00Z' },
      {} as CanvasImageSource,
    );

    expect(texts).toContain('GPO-SEKRE');
    expect(texts).toContain('Ruang Sekretariat');
    expect(texts.some((text) => text.startsWith('Versi 1 · Diterbitkan '))).toBe(true);
  });
});

describe('unduhan blob', () => {
  it('memicu unduhan lalu membersihkan object url', () => {
    const anchor = { href: '', download: '', click: vi.fn() };
    const createObjectURL = vi.fn(() => 'blob:qr');
    const revokeObjectURL = vi.fn();
    vi.stubGlobal('URL', { createObjectURL, revokeObjectURL } as unknown as typeof URL);
    vi.stubGlobal('document', { createElement: () => anchor });

    saveBlob(new Blob(['x']), 'qr-aktif.zip');

    expect(anchor.href).toBe('blob:qr');
    expect(anchor.download).toBe('qr-aktif.zip');
    expect(anchor.click).toHaveBeenCalledOnce();
    expect(revokeObjectURL).toHaveBeenCalledWith('blob:qr');
    vi.unstubAllGlobals();
  });
});
