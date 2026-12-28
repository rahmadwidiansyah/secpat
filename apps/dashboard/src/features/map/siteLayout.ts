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
  style: 'studio_iconic' | 'office' | 'hall' | 'court' | 'guard' | 'parking' | 'mushola' | 'pavilion';
  rotation?: number;
  parts?: SitePart[];
};

export type SitePoint = { x: number; y: number };

/**
 * Compound data taken verbatim from the desktop design
 * (`secpat-dekstop-2.html`, `TVRI_BUILDINGS` / `TVRI_TOWER` / ...). The design is
 * the source of truth for names and geometry; only the rendering is ours.
 */
export const TVRI_BUILDINGS: SiteBuilding[] = [
  { id: 'STUDIO', name: 'Gedung Studio Utama', sub: 'Studio Siaran, Berita, Teknik & Master Control', x: -27.6, y: 40.7, w: 103.2, d: 129.2, h: 48, style: 'studio_iconic' },
  { id: 'GPO', name: 'Gedung GPO', sub: 'Kantor TU, Keuangan, Kepsta, SDM, Sekre & Ruang Rapat', x: -107.1, y: 157.1, w: 50.2, d: 87.1, h: 32, style: 'office' },
  { id: 'MUSEUM', name: 'Museum TVRI', sub: 'Galeri & Arsip Penyiaran (Belakang Studio)', x: 8.0, y: -61.6, w: 70.4, d: 37.9, h: 24, style: 'office' },
  { id: 'BADMINTON', name: 'Lapangan Badminton Indoor', sub: 'GOR Indoor Kompleks Timur Laut', x: 78.4, y: -87.7, w: 52.9, d: 62.2, h: 30, style: 'studio_iconic' },
  { id: 'TENIS', name: 'Lapangan Tenis', sub: 'Lapangan Olahraga Outdoor (Sebelah Studio)', x: 49.5, y: 41.8, w: 49.3, d: 87.7, h: 3, style: 'court' },
  { id: 'GUDANG_1', name: 'Bangunan Utara 1', sub: 'Area Utilitas & Gudang Utara', x: 52.5, y: -179.0, w: 33.6, d: 47.6, h: 20, style: 'office' },
  { id: 'GUDANG_2', name: 'Bangunan Utara 2', sub: 'Area Pendukung Utara', x: 48.6, y: -231.0, w: 24.8, d: 37.3, h: 18, style: 'office' },
  { id: 'KANTIN', name: 'Kantin TVRI', sub: 'Kantin Pegawai (Sisi Barat Luar Jalan)', x: -141.1, y: 64.9, w: 21.5, d: 27.7, h: 16, style: 'office' },
  { id: 'POS_SATPAM', name: 'Pos Satpam Gerbang', sub: 'Dua Pos Kiri-Kanan Jalan Gerbang Masuk Selatan', x: -14.0, y: 247.0, w: 23.8, d: 27.4, h: 16, style: 'guard', parts: [{ x: 16.8, y: 230.5, w: 23.8, d: 27.4, h: 16 }] },
  { id: 'PARKIR_GERBANG', name: 'Parkir Kecil Gerbang', sub: 'Area Parkir Kecil Sisi Kiri Pos Satpam', x: -38.5, y: 226.1, w: 16.9, d: 30.7, h: 2, style: 'parking' },
  { id: 'MUSHOLA', name: 'Mushola', sub: 'Mushola Kompleks (Sebelah Kiri Parkir Kecil)', x: -68.1, y: 226.8, w: 34.0, d: 34.0, h: 24, style: 'mushola' },
  { id: 'PARKIR_SELATAN', name: 'Parkir Selatan Mushola', sub: 'Area Parkir Sebelah Kiri Mushola', x: -103.9, y: 211.8, w: 32.6, d: 14.5, h: 2, style: 'parking' },
  { id: 'PARKIR_BARAT', name: 'Parkir Samping Studio', sub: 'Area Parkir Barat Studio (Dekat Tower Pemancar)', x: -96.3, y: 69.3, w: 29.8, d: 17.4, h: 2, style: 'parking' },
  { id: 'PARKIR_BELAKANG_GPO', name: 'Parkir Belakang GPO', sub: 'Area Parkir Sisi Barat Luar Jalan GPO', x: -156.6, y: 151.7, w: 15.2, d: 66.6, h: 2, style: 'parking' },
  { id: 'GEDUNG_3', name: 'Gedung 3', sub: 'Gedung Tambahan Barat Studio', x: -41.4, y: -67.6, w: 25.3, d: 24.6, h: 16, style: 'office' },
  { id: 'PONDOK_INSPIRASI', name: 'Pondok Inspirasi', sub: 'Gazebo Taman Sisi Selatan', x: -120.6, y: 224.7, w: 18.5, d: 16.3, h: 16, style: 'pavilion' },
  { id: 'PANGGUNG', name: 'Panggung Acara', sub: 'Panggung Terbuka Kompleks', x: 38.6, y: 110, w: 32.6, d: 33, h: 14, style: 'pavilion', rotation: 30 },
  { id: 'PARKIR_GPO_SELATAN', name: 'Parkir Selatan GPO', sub: 'Area Parkir di Depan GPO', x: -111.9, y: 107.2, w: 36.8, d: 13, h: 2, style: 'parking' },
  { id: 'PARKIR_STUDIO_TIMUR', name: 'Parkir Timur Studio', sub: 'Area Parkir Sisi Timur Studio', x: 2.2, y: 96.8, w: 31.8, d: 9.5, h: 2, style: 'parking' },
  { id: 'PARKIR_STUDIO_UTARA', name: 'Parkir Utara Studio', sub: 'Area Parkir Sisi Utara Studio', x: -62.2, y: 93.3, w: 33.9, d: 8.8, h: 2, style: 'parking' },
  { id: 'PARKIR_MUSEUM', name: 'Parkir Museum', sub: 'Area Parkir Museum TVRI', x: -12.8, y: -25, w: 31, d: 4.3, h: 2, style: 'parking' },
  { id: 'PARKIR_KANTIN', name: 'Parkir Kantin', sub: 'Area Parkir Depan Kantin', x: -145, y: 85.3, w: 20.2, d: 21.3, h: 2, style: 'parking' },
];

export const TVRI_TOWER = {
  id: 'TOWER_PEMANCAR',
  name: 'Tower Pemancar TVRI',
  sub: 'Menara Pemancar Utama · Bersebelahan dengan Parkir Samping Studio',
  x: -94.1,
  y: 51,
  h: 96,
};

export const TVRI_PLAZAS: SitePoint[][] = [
  [
    { x: -66, y: 116 },
    { x: 23, y: 116 },
    { x: 23, y: 183 },
    { x: -66, y: 183 },
  ],
];

export const TVRI_ROADS: SitePoint[][] = [
  [
    { x: 14.2, y: 260.7 },
    { x: -20.3, y: 196.2 },
    { x: 4.1, y: 171.4 },
    { x: 31.1, y: 153.1 },
    { x: 62.9, y: 128.5 },
    { x: 88.5, y: 98.6 },
    { x: 97.9, y: 67.1 },
    { x: 107.0, y: 15.3 },
    { x: 108.7, y: -30.5 },
    { x: 113.5, y: -44.3 },
    { x: 120.5, y: -69.5 },
    { x: 122.5, y: -101.3 },
    { x: 108.3, y: -136.0 },
    { x: 98.6, y: -198.5 },
    { x: 89.5, y: -221.6 },
    { x: 85.3, y: -256.0 },
  ],
  [
    { x: -30.2, y: 192.2 },
    { x: -75.5, y: 193.9 },
    { x: -74.4, y: 137.7 },
    { x: -79.4, y: 104.3 },
    { x: -4.8, y: 108.9 },
    { x: 14.4, y: 107.7 },
    { x: 21.6, y: 120.0 },
    { x: 30.3, y: 135.2 },
    { x: 36.1, y: 143.2 },
  ],
  [
    { x: 106.5, y: -30.7 },
    { x: -75.1, y: -34.8 },
    { x: -92.0, y: -18.3 },
    { x: -88.5, y: -2.0 },
    { x: -113.1, y: 30.5 },
    { x: -125.7, y: 64.7 },
    { x: -122.3, y: 73.6 },
    { x: -118.8, y: 85.8 },
    { x: -82.2, y: 103.0 },
  ],
  [
    { x: -77.5, y: 188.4 },
    { x: -89.2, y: 199.6 },
    { x: -139.3, y: 203.7 },
  ],
  [
    { x: -128.2, y: 74.1 },
    { x: -135.7, y: 102.3 },
    { x: -144.2, y: 149.5 },
    { x: -142.7, y: 199.6 },
  ],
];

export const TVRI_FLAG: SitePoint = { x: -34.8, y: 157.4 };

export const TVRI_BOUNDS = { minX: -240, minY: -330, maxX: 240, maxY: 330 };

export type SiteCheckpoint = {
  code: string;
  name: string;
  x: number;
  y: number;
};

export const TVRI_CHECKPOINTS: SiteCheckpoint[] = [
  { code: 'CP-POS-UTAMA', name: 'Pos Satpam & Gerbang', x: -14.0, y: 247.0 },
  { code: 'CP-MUSHOLA', name: 'Area Mushola & Parkir', x: -68.1, y: 226.8 },
  { code: 'CP-GPO-LOBBY', name: 'Gedung GPO (TU & Kepsta)', x: -107.1, y: 157.1 },
  { code: 'CP-KANTIN', name: 'Kantin & Parkir Barat', x: -141.1, y: 64.9 },
  { code: 'CP-STD-LOBBY', name: 'Lobby Studio Utama', x: -27.6, y: 40.7 },
  { code: 'CP-MUSEUM', name: 'Museum TVRI', x: 8.0, y: -61.6 },
  { code: 'CP-GOR-INDOOR', name: 'Badminton Indoor', x: 78.4, y: -87.7 },
  { code: 'CP-TENIS', name: 'Lapangan Tenis Timur', x: 49.5, y: 41.8 },
];

export function buildingName(
  building: SiteBuilding,
  overrides: Record<string, string>,
): string {
  const override = overrides[building.id]?.trim();
  return override ? override : building.name;
}
