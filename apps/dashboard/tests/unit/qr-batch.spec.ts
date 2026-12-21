import { describe, expect, it, vi } from 'vitest';
import {
  activeQrFileName,
  buildActiveQrZip,
  cardMeta,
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
    expect(texts.some((text) => text.includes('Des 2026'))).toBe(true);
  });
});

describe('metadata kartu dan unduhan aktif', () => {
  it('memakai waktu sekarang bila activated_at kosong', () => {
    const now = new Date('2026-12-21T08:00:00Z');
    expect(cardMeta({ ...entry('CP-A'), activated_at: null }, now).issuedAt).toBe(
      '2026-12-21T08:00:00.000Z',
    );
    expect(cardMeta(entry('CP-B'), now).issuedAt).toBe('2026-12-20T14:39:00Z');
  });

  it('mengambil daftar QR aktif terbaru saat mengunduh', async () => {
    const fetchEntries = vi.fn(async () => [entry('CP-C')]);
    const zip = vi.fn(async () => new Blob(['zip']));

    const result = await buildActiveQrZip(fetchEntries, async () => new Blob(['png']), zip);

    expect(fetchEntries).toHaveBeenCalledTimes(1);
    expect(zip).toHaveBeenCalledTimes(1);
    expect(result.count).toBe(1);
  });

  it('menolak membuat zip saat tidak ada QR aktif', async () => {
    await expect(
      buildActiveQrZip(
        async () => [],
        async () => new Blob(['png']),
        async () => new Blob(['zip']),
      ),
    ).rejects.toThrow('Tidak ada QR aktif untuk diunduh.');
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
