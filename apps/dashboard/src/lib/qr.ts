import QRCode from 'qrcode';
import JSZip from 'jszip';
import { jsPDF } from 'jspdf';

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
