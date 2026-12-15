# Verifikasi dan Rencana Integrasi GPS untuk Peta Kompleks TVRI

**Tanggal:** 2026-12-13  
**Lokasi:** TVRI Stasiun Jawa Tengah, Jl. Pucang Gading, Batursari, Semarang  
**Koordinat GPS Pusat:** `-7.03873, 110.48749`

---

## 1. Status Peta Saat Ini

### A. Sistem Koordinat
- **Jenis:** Koordinat relatif skematik (bukan GPS)
- **Rentang:** x: -240 hingga 240, y: -330 hingga 330
- **Unit:** Unit desain arbitrer (tidak ada konversi ke meter atau derajat)
- **Proyeksi:** Ortografik dengan opsi isometrik 3D

### B. Komponen Peta
1. **14 Bangunan** dengan nama, dimensi, dan posisi relatif
2. **8 Checkpoint** patroli dengan kode dan nama
3. **6 Segmen jalan** utama yang menghubungkan area kompleks
4. **1 Plaza** (area terbuka depan studio)
5. **Tower pemancar** dan tiang bendera

### C. Sumber Data
- File: `apps/dashboard/src/features/map/siteLayout.ts`
- Dicatat sebagai: "taken verbatim from the desktop design"
- Tidak ada referensi ke denah arsitektur resmi atau survey GPS

---

## 2. Langkah Verifikasi Manual

### Cara Verifikasi Layout dengan Google Maps/Earth

1. **Buka Google Maps atau Google Earth Pro**
   - Koordinat: `-7.03873, 110.48749`
   - Aktifkan tampilan satelit
   - Zoom hingga terlihat detail bangunan

2. **Identifikasi Landmark Utama**
   
   Cek keberadaan dan posisi relatif bangunan berikut:
   
   | Nama di Peta | Deskripsi | Ciri Visual |
   |---|---|---|
   | Gedung Studio Utama | Bangunan terbesar, 124×104 unit | Bangunan utama di tengah kompleks |
   | Museum TVRI | Di belakang studio (arah utara) | Bangunan medium, terpisah dari studio |
   | Gedung GPO | Kantor TU/Kepegawaian, 28×94 unit | Bangunan memanjang di barat studio |
   | Pos Satpam Utama | Di gerbang masuk selatan | Bangunan kecil di pintu masuk |
   | Mushola | Di kiri pos satpam | Bangunan kecil dengan kubah (mungkin) |
   | Tower Pemancar | Di samping parkir barat | Struktur vertikal tinggi |
   | Lapangan Tenis | Sebelah timur studio | Area outdoor dengan marking lapangan |
   | GOR Badminton | Timur laut kompleks | Bangunan hall tertutup |

3. **Verifikasi Jalan Internal**
   
   Periksa apakah ada **jalan beraspal/paving** yang menghubungkan:
   - Gerbang utama (selatan) → Studio
   - Studio → Museum (utara)
   - Studio → GPO (barat)
   - Studio → Lapangan Tenis (timur)
   - Jalan lingkar internal kompleks

4. **Orientasi Kardinal**
   
   Peta skematik menggunakan koordinat +Y = Utara. Verifikasi:
   - Gerbang masuk ada di **selatan** (y positif besar)
   - Museum ada di **utara** studio (y negatif)
   - GPO ada di **barat** studio (x negatif)
   - Lapangan tenis ada di **timur** studio (x positif)

5. **Checklist Verifikasi**

   ```
   [ ] Gedung Studio teridentifikasi di foto satelit
   [ ] Museum ada di sisi utara/belakang studio
   [ ] GPO ada di sisi barat studio
   [ ] Pos satpam ada di gerbang selatan
   [ ] Tower pemancar terlihat sebagai struktur vertikal
   [ ] Ada jalan internal yang menghubungkan bangunan-bangunan utama
   [ ] Orientasi keseluruhan sesuai (utara-selatan-timur-barat)
   [ ] Parkir dan area terbuka sesuai posisi
   ```

---

## 3. Perbedaan yang Wajar

Peta skematik **tidak harus** persis sama dengan realitas. Yang penting:

### A. Topologi Benar
- Hubungan antar-bangunan benar (A di sebelah B, C ada di belakang D)
- Jalur patroli bisa dilalui (tidak ada jalan menembus gedung)
- Checkpoint ada di lokasi yang masuk akal

### B. Skala Relatif Wajar
- Gedung besar digambar lebih besar
- Jarak proporsional (tidak ada gedung sangat jauh di peta tapi nyatanya bersebelahan)

### C. Orientasi Konsisten
- Utara di peta = utara di realitas
- Jalan tidak terbalik kiri-kanan

---

## 4. Rencana Integrasi GPS (Jika Diperlukan)

### A. Prasyarat Data

Butuh **minimal 3 titik ground control** dengan koordinat GPS nyata:

| ID | Lokasi | Koordinat Skematik | Koordinat GPS (lat, lon) | Status |
|---|---|---|---|---|
| GCP-1 | Pos Satpam Utama (pintu gerbang) | x: -4, y: 250 | **PERLU SURVEY** | ❌ |
| GCP-2 | Sudut gedung Studio (barat daya) | x: -15, y: 126 | **PERLU SURVEY** | ❌ |
| GCP-3 | Tower Pemancar (base) | x: -88, y: 34 | **PERLU SURVEY** | ❌ |
| GCP-4 | Museum (entrance) | x: 14, y: -102 | **PERLU SURVEY** | ❌ |

**Cara mendapat data:**
1. Survey GPS di lapangan dengan GPS handset (akurasi ±3m sudah cukup)
2. Ambil koordinat dari Google Maps desktop (klik kanan → "What's here?")
3. Gunakan Google Earth Pro untuk measure distance dan orientasi

### B. Transformasi Koordinat

Implementasi fungsi affine transform:

```typescript
// apps/dashboard/src/features/map/gpsTransform.ts

export type LatLng = { lat: number; lng: number };
export type SchematicPoint = { x: number; y: number };

// Ground control points (akan diisi setelah survey)
const GCP_SCHEMATIC: SchematicPoint[] = [
  { x: -4, y: 250 },   // Pos satpam
  { x: -15, y: 126 },  // Studio SW
  { x: -88, y: 34 },   // Tower
];

const GCP_GPS: LatLng[] = [
  { lat: -7.038XX, lng: 110.487XX }, // PERLU DATA NYATA
  { lat: -7.038XX, lng: 110.487XX },
  { lat: -7.038XX, lng: 110.487XX },
];

// 2D affine transform: [lat, lng] = [a, b, c] * [x, y, 1]
let transformMatrix: number[][] | null = null;

export function computeTransform() {
  // Least squares solution untuk affine transform
  // Butuh minimal 3 GCP, lebih banyak lebih baik
  // ... implementasi matrix math
}

export function schematicToGPS(point: SchematicPoint): LatLng {
  if (!transformMatrix) computeTransform();
  // Apply affine transform
  // ... return { lat, lng }
}

export function gpsToSchematic(point: LatLng): SchematicPoint {
  // Inverse transform
  // ... return { x, y }
}
```

### C. Integrasi OSM/MapBox Tiles

Tambahkan layer peta dasar di bawah layer skematik:

```typescript
// apps/dashboard/src/features/map/useSiteMapCanvas.ts

// 1. Tambah tile loader
const tileCache = new Map<string, HTMLImageElement>();

function loadTile(z: number, x: number, y: number): Promise<HTMLImageElement> {
  const key = `${z}/${x}/${y}`;
  if (tileCache.has(key)) return Promise.resolve(tileCache.get(key)!);
  
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.crossOrigin = 'anonymous';
    img.src = `https://tile.openstreetmap.org/${z}/${x}/${y}.png`;
    img.onload = () => {
      tileCache.set(key, img);
      resolve(img);
    };
    img.onerror = reject;
  });
}

// 2. Render tiles di background
function drawMapTiles(ctx: CanvasRenderingContext2D) {
  if (!camera.showBasemap) return;
  
  // Hitung tile coverage dari visible bounds
  const bounds = getVisibleBounds();
  const zoom = calculateOptimalZoom(camera.scale);
  
  for (let tx = bounds.minTileX; tx <= bounds.maxTileX; tx++) {
    for (let ty = bounds.minTileY; ty <= bounds.maxTileY; ty++) {
      loadTile(zoom, tx, ty).then(img => {
        const screenPos = tileToScreen(tx, ty, zoom);
        ctx.drawImage(img, screenPos.x, screenPos.y, 256, 256);
      });
    }
  }
}

// 3. Render order: tiles → roads → buildings → labels
function render() {
  ctx.clearRect(0, 0, width, height);
  drawMapTiles(ctx);       // OSM background
  drawRoads();             // Jalan skematik
  drawBuildings();         // Bangunan 3D
  drawCheckpoints();
  drawLabels();
}
```

### D. UI Toggle

Tambahkan opsi untuk menyalakan/matikan layer GPS:

```vue
<!-- MapPage.vue -->
<button
  type="button"
  class="icon-button"
  :class="{ active: showBasemap }"
  title="Tampilkan peta dasar OSM"
  @click="showBasemap = !showBasemap"
>
  <Globe class="icon-sm" />
</button>
```

---

## 5. Estimasi Effort

| Tahap | Waktu | Prioritas | Blocker |
|---|---|---|---|
| Verifikasi manual layout (checklist di atas) | 30 menit | 🔴 Tinggi | Butuh akses Google Maps/Earth |
| Survey GPS 4 ground control points | 2-4 jam | 🟡 Sedang | Butuh akses fisik ke kompleks |
| Implementasi transformasi GPS | 4-6 jam | 🟡 Sedang | Butuh data GCP |
| Integrasi OSM tiles | 6-8 jam | 🟢 Rendah | Optional, bisa pakai basemap statis |
| Testing & kalibrasi akurasi | 2-3 jam | 🟡 Sedang | Setelah GCP tersedia |

**Total:** 14-21 jam kerja, dengan **bottleneck utama** adalah survey GPS di lapangan.

---

## 6. Rekomendasi

### Jika Layout Skematik Sudah Divalidasi Oleh TVRI
- **Tidak perlu** integrasi GPS penuh
- Cukup tambahkan koordinat GPS pusat kompleks di metadata
- Fokus ke akurasi **topologi** (hubungan antar-tempat) bukan geometri absolut

### Jika Butuh Navigasi GPS Nyata
- Lakukan survey GCP (bisa pakai smartphone GPS, akurasi ±3m cukup)
- Implementasi transformasi affine
- Tambahkan OSM tiles untuk konteks geografis

### Prioritas Sekarang
1. ✅ **Validasi manual** layout dengan foto satelit (checklist di atas)
2. ⏳ **Dokumentasi** asumsi layout (file ini)
3. ⏳ **Konfirmasi** dengan stakeholder TVRI: apakah layout sudah benar?

---

## 7. Output untuk Tim

### File yang Perlu Dibuat (Jika Lanjut GPS Integration)

```
apps/dashboard/src/features/map/
├── gpsTransform.ts          # Affine transform schematic ↔ GPS
├── gpsTransform.test.ts     # Unit test transformasi
├── tileLoader.ts            # OSM tile loading & caching
└── groundControlPoints.ts   # Data GCP (setelah survey)

apps/dashboard/src/features/map/useSiteMapCanvas.ts
└── [UPDATE] Tambah drawMapTiles() dan GPS layer toggle
```

### Dokumentasi Ground Control Points (Template)

```markdown
# Ground Control Points - TVRI Jawa Tengah

Survey Date: YYYY-MM-DD
Surveyor: [Nama]
Equipment: [GPS device/smartphone model]
Accuracy: ±X meters

| ID | Lokasi | Lat | Lon | Schematic X | Schematic Y | Foto |
|---|---|---|---|---|---|---|
| GCP-1 | Pos Satpam (pintu gerbang) | -7.0XXXX | 110.4XXXX | -4 | 250 | [link] |
| GCP-2 | Studio SW corner | -7.0XXXX | 110.4XXXX | -15 | 126 | [link] |
| GCP-3 | Tower base | -7.0XXXX | 110.4XXXX | -88 | 34 | [link] |
| GCP-4 | Museum entrance | -7.0XXXX | 110.4XXXX | 14 | -102 | [link] |
```

---

## 8. Kontak & Referensi

- **Lokasi TVRI:** https://goo.gl/maps/[link ke -7.03873,110.48749]
- **OpenStreetMap:** https://www.openstreetmap.org/#map=18/-7.03873/110.48749
- **Kode peta saat ini:** `apps/dashboard/src/features/map/siteLayout.ts`
- **Rendering engine:** `apps/dashboard/src/features/map/useSiteMapCanvas.ts`

---

**Status:** 🟡 Menunggu verifikasi layout dengan foto satelit + keputusan apakah perlu integrasi GPS penuh.
