import QRCode from 'qrcode';
import JSZip from 'jszip';
import { jsPDF } from 'jspdf';
import { formatDateTime, formatDateTimeField } from './datetime';

export type QrPrintMetadata = { code: string; name: string; version: number; issuedAt: string };
export type PdfFactory = (options: { unit: 'mm'; format: string; orientation: 'portrait' }) => Pick<InstanceType<typeof jsPDF>, 'setFontSize' | 'text' | 'addImage' | 'save'>;

export function toPngDataUrl(payload: string, size = 320): Promise<string> {
  return QRCode.toDataURL(payload, { width: size, margin: 2, errorCorrectionLevel: 'H' });
}

export async function downloadPng(payload: string, filename: string): Promise<void> {
  const dataUrl = await toPngDataUrl(payload);
  const anchor = document.createElement('a');
  anchor.href = dataUrl;
  anchor.download = `${safeFilename(filename)}.png`;
  anchor.click();
}

/** Base filename for a checkpoint QR: `<checkpoint name>-v<version>`. */
export function qrFilename(checkpointName: string, version: number): string {
  return `${safeFilename(checkpointName)}-v${version}`;
}

export async function downloadPdf(payload: string, meta: QrPrintMetadata, createPdf: PdfFactory = options => new jsPDF(options)): Promise<void> {
  const qrData = await toPngDataUrl(payload, 420);
  const pdf = createPdf({ unit: 'mm', format: 'a6', orientation: 'portrait' });
  pdf.setFontSize(16);
  pdf.text(meta.code, 10, 14);
  pdf.setFontSize(12);
  pdf.text(meta.name.slice(0, 40), 10, 22);
  pdf.addImage(qrData, 'PNG', 13, 28, 80, 80);
  pdf.setFontSize(9);
  pdf.text(`Versi ${meta.version}`, 10, 115);
  pdf.text(`Diterbitkan: ${new Date(meta.issuedAt).toLocaleString()}`, 10, 121);
  pdf.save(`${qrFilename(meta.name, meta.version)}.pdf`);
}

function safeFilename(value: string): string {
  return value.trim().replace(/[^a-zA-Z0-9_-]+/g, '-').replace(/^-+|-+$/g, '') || 'checkpoint-qr';
}

export type ActiveQrEntry = {
  checkpoint_code: string;
  checkpoint_name: string;
  version: number;
  activated_at: string | null;
  qr: string;
};
export type ZipEntry = { name: string; data: Blob };

export function activeQrFileName(code: string, version: number): string {
  return `${safeFilename(code)}-v${version}.png`;
}

export async function zipQrCards(
  entries: ActiveQrEntry[],
  deps: {
    render: (entry: ActiveQrEntry) => Promise<Blob>;
    zip: (files: ZipEntry[]) => Promise<Blob>;
  },
): Promise<Blob> {
  const used = new Set<string>();
  const files: ZipEntry[] = [];
  for (const entry of entries) {
    const base = activeQrFileName(entry.checkpoint_code, entry.version);
    let name = base;
    let counter = 2;
    while (used.has(name)) name = base.replace(/\.png$/, `-${counter++}.png`);
    used.add(name);
    files.push({ name, data: await deps.render(entry) });
  }
  return deps.zip(files);
}

export async function zipBlobs(files: ZipEntry[]): Promise<Blob> {
  const zip = new JSZip();
  for (const file of files) zip.file(file.name, file.data);
  return zip.generateAsync({ type: 'blob' });
}

/** Metadata kartu cetak; QR tanpa activated_at memakai waktu sekarang. */
export function cardMeta(entry: ActiveQrEntry, now = new Date()): QrPrintMetadata {
  return {
    code: entry.checkpoint_code,
    name: entry.checkpoint_name,
    version: entry.version,
    issuedAt: entry.activated_at ?? now.toISOString(),
  };
}

/**
 * Ambil ulang daftar aktif setiap kali diunduh agar QR yang baru dicabut atau
 * diterbitkan tidak ikut terbawa dari cache halaman.
 */
export async function buildActiveQrZip(
  fetchEntries: () => Promise<ActiveQrEntry[]>,
  render: (entry: ActiveQrEntry) => Promise<Blob>,
  zip: (files: ZipEntry[]) => Promise<Blob>,
): Promise<{ count: number; blob: Blob }> {
  const entries = await fetchEntries();
  if (!entries.length) throw new Error('Tidak ada QR aktif untuk diunduh.');
  return { count: entries.length, blob: await zipQrCards(entries, { render, zip }) };
}

export type QrCardLayout = { width: number; qrSize: number };

/** Kartu cetak putih: kode checkpoint, nama, QR, lalu versi dan tanggal terbit. */
export function drawQrCard(
  ctx: CanvasRenderingContext2D,
  meta: QrPrintMetadata,
  qr: CanvasImageSource,
  layout: QrCardLayout = { width: 1024, qrSize: 760 },
): void {
  const { width, qrSize } = layout;
  const height = width + 180;

  ctx.fillStyle = '#ffffff';
  ctx.beginPath();
  ctx.roundRect(0, 0, width, height, 32);
  ctx.fill();

  ctx.textAlign = 'center';
  ctx.fillStyle = '#475569';
  ctx.font = '700 34px ui-monospace, SFMono-Regular, Menlo, monospace';
  ctx.fillText(meta.code, width / 2, 96);

  ctx.fillStyle = '#111827';
  ctx.font = '700 52px Inter, system-ui, sans-serif';
  ctx.fillText(meta.name, width / 2, 172);

  ctx.drawImage(qr, (width - qrSize) / 2, 220, qrSize, qrSize);

  ctx.fillStyle = '#64748b';
  ctx.font = '400 28px Inter, system-ui, sans-serif';
  ctx.fillText(
    `Versi ${meta.version} · Diterbitkan ${formatDateTime(meta.issuedAt)}`,
    width / 2,
    height - 64,
  );
}

function loadImage(src: string): Promise<HTMLImageElement> {
  return new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => resolve(image);
    image.onerror = () => reject(new Error('QR_IMAGE_FAILED'));
    image.src = src;
  });
}

export async function qrCardPng(meta: QrPrintMetadata, qrDataUrl: string): Promise<Blob> {
  const layout: QrCardLayout = { width: 1024, qrSize: 760 };
  const canvas = document.createElement('canvas');
  canvas.width = layout.width;
  canvas.height = layout.width + 180;
  const ctx = canvas.getContext('2d');
  if (!ctx) throw new Error('CANVAS_UNAVAILABLE');
  const qr = await loadImage(qrDataUrl);
  drawQrCard(ctx, meta, qr, layout);
  return new Promise((resolve, reject) => {
    canvas.toBlob(
      (blob) => (blob ? resolve(blob) : reject(new Error('PNG_EXPORT_FAILED'))),
      'image/png',
    );
  });
}

export function saveBlob(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement('a');
  anchor.href = url;
  anchor.download = filename;
  anchor.click();
  URL.revokeObjectURL(url);
}

export type ActiveQrStatus = { version: number; expires_at?: string | null } | null | undefined;
export type QrStatusTone = 'muted' | 'ok' | 'warn' | 'danger';

function expiryTime(active: ActiveQrStatus): number | null {
  if (!active?.expires_at) return null;
  const time = new Date(active.expires_at).getTime();
  return Number.isNaN(time) ? null : time;
}

export function qrStatusLabel(active: ActiveQrStatus, now = new Date()): string {
  if (!active) return 'Belum ada QR';
  const expires = expiryTime(active);
  const formatted = active.expires_at ? formatDateTimeField(active.expires_at, false) : '';
  if (expires === null || !formatted) return `v${active.version} · tanpa kedaluwarsa`;
  return expires <= now.getTime()
    ? `v${active.version} · kedaluwarsa ${formatted}`
    : `v${active.version} · exp ${formatted}`;
}

export function qrStatusTone(active: ActiveQrStatus, now = new Date()): QrStatusTone {
  if (!active) return 'muted';
  const expires = expiryTime(active);
  if (expires === null) return 'ok';
  const remaining = expires - now.getTime();
  if (remaining <= 0) return 'danger';
  if (remaining <= 7 * 24 * 60 * 60 * 1000) return 'warn';
  return 'ok';
}