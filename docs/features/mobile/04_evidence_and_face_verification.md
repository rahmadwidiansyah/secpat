# Mobile 04 — Evidence Capture & Local Face Verification

**Platform:** Android App (`apps/mobile/` — `camera` + `geolocator` + LiteRT + Android Keystore)  
**Modul Terkait:** `features/evidence/`, `features/face_verification/`, `core/camera/`, `core/file_storage/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [01 — Fondasi Database](../../database/01_DATABASE_FOUNDATION_PLAN.md) | [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)

---

## 1. Ringkasan & Tujuan
Mengatur pengambilan foto dokumentasi lokasi (`checkpoint_photo`), **selfie acak (`random_selfie`)**, foto kejadian (`incident_photo`), serta verifikasi identitas wajah secara lokal (*on-device*) menggunakan **LiteRT** tanpa mengirimkan *face embedding* ke server.

---

## 2. Keputusan Operasional Terkonfirmasi
1. **Foto Lokasi Mengikuti Setting Checkpoint:** Kewajiban foto ditentukan oleh `photo_required` pada snapshot checkpoint (`patrol_session_checkpoints.photo_required`). Jika bernilai `false`, pengambilan foto bersifat opsional.
2. **Foto Random Selfie Ikut Diunggah:** Saat *random selfie* dipicu, selain menjalankan *face matching* + *liveness check* secara lokal, **foto hasil selfie ikut disimpan dan diunggah ke server (`media_role = 'random_selfie'`)** sebagai bukti audit visual bagi supervisor.
3. **Template Wajah Tetap Lokal:** *Face template/embedding* dari proses *enrollment* dan *verification* tidak pernah dikirim ke server; hanya metadata hasil (`passed/failed/inconclusive`, `model_version`, `threshold_version`, `performed_at_device`) dan file foto `random_selfie` yang dikirim.

---

## 3. Alur Pengguna
### A. Pengambilan Foto Lokasi (`checkpoint_photo`)
1. Aplikasi membuka kamera internal aplikasi (`camera` package) — **tidak menyediakan pemilih galeri** untuk patroli rutin.
2. Setelah gambar ditangkap dan dikompresi sesuai standar, aplikasi menghitung `sha256`, ukuran (`size_bytes`), menyematkan koordinat GPS + akurasi + `captured_at_device`.
3. File disimpan di direktori privat aplikasi (`app-private/evidence/patrol/{patrol_session_id}/{media_id}.jpg`).
4. Metadata dicatat ke `local_media_assets` dan event `evidence.captured` masuk ke transaksi atomik Drift + `outbox_operations`.

### B. Enrollment Wajah Lokal (Dengan Pendampingan Supervisor)
1. Dilakukan pada perangkat Android terdaftar sebelum penugasan lapangan.
2. Kamera mengambil beberapa frame wajah, memverifikasi *liveness*, dan mengekstrak *embedding* via model LiteRT.
3. *Template* wajah dienkripsi menggunakan kunci dari **Android Keystore** dan disimpan ke penyimpanan lokal terpisah (`biometric/encrypted-template.bin`, bukan kolom Drift biasa).

### C. Tantangan Random Selfie (`face.verification_requested` → `random_selfie`)
1. Pada titik acak sesuai parameter `selfie_min`/`selfie_max` rute yang diturunkan saat `patrol-sessions` dimulai online, aplikasi memicu layar *selfie challenge*.
2. Kamera depan *in-app* menangkap wajah satpam → menjalankan *face detection* + *liveness check* → membandingkan *embedding* LiteRT terhadap *template* terenkripsi lokal.
3. Foto selfie tersebut langsung disimpan sebagai `local_media_assets` (`media_role = 'random_selfie'`, lengkap dengan SHA-256, GPS, dan `captured_at_device`) untuk diunggah ke server.
4. Aplikasi mencatat event `face.verification_completed` atau `face.verification_failed` (tanpa menyertakan *embedding* maupun `similarity_score` mentah di payload sync).

---

## 4. Aturan Bisnis & Penanganan Gagal Deteksi
- **Tidak Langsung Menuduh Pelanggaran:** Jika wajah gagal dikenali akibat pencahayaan buruk atau gangguan kamera (`failed`/`inconclusive`), aplikasi mengizinkan **verifikasi ulang (maks. 2–3 kali percobaan)**; jika tetap gagal, status dicatat `manual_review` / `inconclusive` beserta foto `random_selfie` yang terunggah agar dapat diperiksa langsung oleh supervisor.
- **Anti-Modifikasi Media:** Hash `sha256` dihitung dari file final setelah kompresi dan tidak boleh diubah sebelum upload selesai.
- **Retensi File Lokal:** File foto di direktori privat tidak boleh dihapus sebelum server mengembalikan konfirmasi `POST /api/v1/media/{upload_id}/complete`.

---

## 5. Komponen Kode, Tabel & Endpoint
- **Flutter Layer:** `features/evidence/`, `features/face_verification/`, `core/camera/`, `core/file_storage/`, `assets/ml/`.
- **Tabel Lokal:** `local_media_assets`, `outbox_uploads`, `local_face_templates` (terenkripsi terpisah).
- **Endpoint API:** `POST /api/v1/media/upload-sessions`, `POST /api/v1/media/{upload_id}/complete`.
- **Event Catalogue:** `evidence.captured`, `evidence.upload_requested`, `evidence.upload_confirmed`, `evidence.upload_rejected`, `face.verification_requested`, `face.verification_completed`, `face.verification_failed`.

---

## 6. Acceptance Criteria
- [ ] Galeri perangkat tidak dapat dipilih sebagai sumber `checkpoint_photo` maupun `random_selfie`.
- [ ] Foto lokasi wajib hanya diminta pada checkpoint dengan `photo_required = true`.
- [ ] Foto `random_selfie` tersimpan di `local_media_assets` (`media_role: random_selfie`), terhitung SHA-256, dan masuk antrean upload ke server.
- [ ] Payload sync `face.*` tidak pernah berisi *face embedding*, landmark vector, atau template terenkripsi.
- [ ] Kegagalan verifikasi wajah menyediakan mekanisme coba ulang dan jalur `manual_review` oleh supervisor.
