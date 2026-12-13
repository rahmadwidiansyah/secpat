# Mobile Android App (`apps/mobile`)

**Status:** Phase 2 offline-first core implemented and covered by `flutter test` (182 tests) with `flutter analyze` clean. Phase 3 incident flows and Phase 4 biometric integration are partially present; face enrollment and matching stay disabled until a validated LiteRT model exists.

**Dependencies** (`pubspec.yaml`): Flutter; `mobile_scanner`; `camera`; `geolocator`; `drift` + `sqflite_sqlcipher`/`sqlcipher_flutter_libs`; `path_provider`; `path`; `flutter_secure_storage`; `flutter_image_compress`; `image`; `permission_handler`; `crypto`; `cryptography`; `dio`; `shared_preferences`; `url_launcher`; `flutter_bloc`; `equatable`; `uuid`; `workmanager`; `connectivity_plus`; `intl`.

**Not present / blocked:** FCM/firebase_messaging (Phase 3), `tflite_flutter` plus a validated LiteRT model (Phase 4), and physical-device validation for QR, GPS, camera, and WorkManager (Phase 0/5). `riverpod`/`go_router` are intentionally not used; the app uses `flutter_bloc` and imperative navigation.

## Batas Tanggung Jawab (target vs current)
- Implemented: QR scanner; GPS; camera + compression + EXIF GPS + SHA-256; SQLCipher database (Drift); offline login ticket; duty check-in/check-out; local schedule list; patrol session with fixed/flexible rules; outbox + idempotent sync + WorkManager; incident report/inbox/urgent acknowledge; media upload; face verification record/sync; `LocalFaceTemplateVault`; `FaceVerificationSetupScreen`.
- Backend API exists separately in `apps/server`.
- **Face verification local on-device LiteRT:** schema/feature + encrypted vault exist; **enrollment and matching are disabled** until a validated `.tflite` model asset is supplied; no embeddings are sent to the server.

## Bukti
- `cd apps/mobile && flutter test` (182 lulus)
- `cd apps/mobile && flutter analyze` (bersih)
- Acceptance matrix: `docs/implementation/PHASE2_ACCEPTANCE_MATRIX.md`
