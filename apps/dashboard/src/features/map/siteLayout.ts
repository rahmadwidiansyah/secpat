export type SitePart = {
  x: number;
  y: number;
  w: number;
  d: number;
  h: number;
  role?: 'wing';
};

export type SiteBuilding = {
  id: string;
  name: string;
  sub: string;
  x: number;
  y: number;
  w: number;
  d: number;
  h: number;
  style: 'studio_iconic' | 'office' | 'hall' | 'court' | 'guard' | 'parking' | 'mushola';
  parts?: SitePart[];
};

export type SitePoint = { x: number; y: number };

/**
 * Compound data taken verbatim from the desktop design
 * (`secpat-dekstop-2.html`, `TVRI_BUILDINGS` / `TVRI_TOWER` / ...). The design is
 * the source of truth for names and geometry; only the rendering is ours.
 */
export const TVRI_BUILDINGS: SiteBuilding[] = [
  { id: 'STUDIO', name: 'Gedung Studio Utama', sub: 'Studio Siaran, Berita, Teknik & Master Control', x: -15, y: 22, w: 124, d: 104, h: 48, style: 'studio_iconic', parts: [{ x: -15, y: 82, w: 36, d: 18, h: 20, role: 'wing' }] },
  { id: 'GPO', name: 'Gedung GPO', sub: 'Kantor TU, Keuangan, Kepsta, SDM, Sekre & Ruang Rapat', x: -126, y: 160, w: 28, d: 94, h: 32, style: 'office', parts: [{ x: -106.5, y: 166, w: 11, d: 20, h: 20, role: 'wing' }] },
  { id: 'MUSEUM', name: 'Museum TVRI', sub: 'Galeri & Arsip Penyiaran (Belakang Studio)', x: 14, y: -102, w: 92, d: 44, h: 24, style: 'office' },
  { id: 'BADMINTON', name: 'Lapangan Badminton Indoor', sub: 'GOR Indoor Kompleks Timur Laut', x: 96, y: -110, w: 62, d: 56, h: 30, style: 'hall', parts: [{ x: 92, y: -70, w: 40, d: 24, h: 10, role: 'wing' }] },
  { id: 'TENIS', name: 'Lapangan Tenis', sub: 'Lapangan Olahraga Outdoor (Sebelah Studio)', x: 92, y: 20, w: 52, d: 94, h: 3, style: 'court' },
  { id: 'GUDANG_1', name: 'Bangunan Utara 1', sub: 'Area Utilitas & Gudang Utara', x: 88, y: -215, w: 38, d: 48, h: 20, style: 'office' },
  { id: 'GUDANG_2', name: 'Bangunan Utara 2', sub: 'Area Pendukung Utara', x: 88, y: -275, w: 36, d: 42, h: 18, style: 'office' },
  { id: 'KANTIN', name: 'Kantin TVRI', sub: 'Kantin Pegawai (Sisi Barat Luar Jalan)', x: -182, y: 44, w: 24, d: 58, h: 16, style: 'office' },
  { id: 'POS_SATPAM', name: 'Pos Satpam Utama', sub: 'Pos Penjagaan di Sisi Kiri Gerbang Masuk Selatan', x: -4, y: 250, w: 22, d: 22, h: 16, style: 'guard' },
  { id: 'PARKIR_GERBANG', name: 'Parkir Kecil Gerbang', sub: 'Area Parkir Kecil Sisi Kiri Pos Satpam', x: -32, y: 248, w: 20, d: 28, h: 2, style: 'parking' },
  { id: 'MUSHOLA', name: 'Mushola', sub: 'Mushola Kompleks (Sebelah Kiri Parkir Kecil)', x: -74, y: 246, w: 44, d: 42, h: 24, style: 'mushola' },
  { id: 'PARKIR_SELATAN', name: 'Parkir Selatan GPO', sub: 'Area Parkir Sebelah Kiri Mushola', x: -132, y: 246, w: 46, d: 38, h: 2, style: 'parking' },
  { id: 'PARKIR_BARAT', name: 'Parkir Samping Studio', sub: 'Area Parkir Barat Studio (Dekat Tower Pemancar)', x: -114, y: 44, w: 36, d: 24, h: 2, style: 'parking' },
  { id: 'PARKIR_BELAKANG_GPO', name: 'Parkir Belakang GPO', sub: 'Area Parkir Sisi Barat Luar Jalan GPO', x: -182, y: 142, w: 24, d: 88, h: 2, style: 'parking' },
];

export const TVRI_TOWER = {
  id: 'TOWER_PEMANCAR',
  name: 'Tower Pemancar TVRI',
  sub: 'Menara Pemancar Utama — Bersebelahan dengan Parkir Samping Studio',
  x: -88,
  y: 34,
  h: 96,
};

export const TVRI_PLAZAS: SitePoint[][] = [
  [
    { x: -82, y: 84 },
    { x: 45, y: 84 },
    { x: 45, y: 192 },
    { x: -82, y: 192 },
  ],
];

export const TVRI_ROADS: SitePoint[][] = [
  [
    { x: 131, y: -42 },
    { x: 33, y: -48 },
    { x: -34, y: -52 },
    { x: -44, y: -50 },
    { x: -55, y: -46 },
    { x: -65, y: -38 },
    { x: -80, y: -18 },
    { x: -102, y: 20 },
    { x: -107, y: 37 },
    { x: -111, y: 56 },
    { x: -112, y: 81 },
    { x: -129, y: 97 },
    { x: -136, y: 113 },
    { x: -139, y: 173 },
    { x: -136, y: 182 },
    { x: -131, y: 186 },
    { x: -124, y: 189 },
    { x: -79, y: 190 },
    { x: -75, y: 189 },
    { x: -72, y: 187 },
    { x: -62, y: 178 },
  ],
  [
    { x: -112, y: 81 },
    { x: -63, y: 96 },
    { x: -14, y: 96 },
    { x: 21, y: 96 },
    { x: 34, y: 93 },
    { x: 42, y: 104 },
    { x: 58, y: 129 },
  ],
  [
    { x: -63, y: 158 },
    { x: -10, y: 158 },
    { x: -5, y: 156 },
    { x: -2, y: 151 },
    { x: -1, y: 118 },
    { x: -15, y: 118 },
    { x: -63, y: 118 },
  ],
  [
    { x: -63, y: 96 },
    { x: -63, y: 118 },
    { x: -63, y: 158 },
    { x: -64, y: 172 },
    { x: -62, y: 178 },
    { x: -59, y: 181 },
    { x: -53, y: 182 },
    { x: -20, y: 183 },
    { x: -9, y: 185 },
    { x: 5, y: 187 },
  ],
  [
    { x: -4, y: 250 },
    { x: -3, y: 228 },
    { x: -1, y: 205 },
    { x: 5, y: 187 },
  ],
  [
    { x: 131, y: -42 },
    { x: 136, y: -70 },
    { x: 138, y: -100 },
    { x: 132, y: -130 },
    { x: 128, y: -160 },
    { x: 122, y: -190 },
    { x: 114, y: -220 },
    { x: 108, y: -250 },
  ],
  [
    { x: -44, y: -50 },
    { x: -44, y: -75 },
    { x: -42, y: -100 },
    { x: -30, y: -120 },
    { x: -10, y: -135 },
    { x: 20, y: -145 },
    { x: 45, y: -150 },
    { x: 60, y: -140 },
    { x: 65, y: -120 },
  ],
];

export const TVRI_FLAG: SitePoint = { x: -35, y: 138 };

export const TVRI_BOUNDS = { minX: -240, minY: -330, maxX: 240, maxY: 330 };

export type SiteCheckpoint = {
  code: string;
  name: string;
  x: number;
  y: number;
};

export const TVRI_CHECKPOINTS: SiteCheckpoint[] = [
  { code: 'CP-POS-UTAMA', name: 'Pos Satpam & Gerbang', x: -4, y: 250 },
  { code: 'CP-MUSHOLA', name: 'Area Mushola & Parkir', x: -74, y: 246 },
  { code: 'CP-GPO-LOBBY', name: 'Gedung GPO (TU & Kepsta)', x: -106.5, y: 166 },
  { code: 'CP-KANTIN', name: 'Kantin & Parkir Barat', x: -182, y: 44 },
  { code: 'CP-STD-LOBBY', name: 'Lobby Studio Utama', x: -15, y: 82 },
  { code: 'CP-MUSEUM', name: 'Museum TVRI', x: 14, y: -102 },
  { code: 'CP-GOR-INDOOR', name: 'Badminton Indoor', x: 96, y: -110 },
  { code: 'CP-TENIS', name: 'Lapangan Tenis Timur', x: 92, y: 20 },
];

export function buildingName(
  building: SiteBuilding,
  overrides: Record<string, string>,
): string {
  const override = overrides[building.id]?.trim();
  return override ? override : building.name;
}
