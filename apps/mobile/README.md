# Mobile Android App (`apps/mobile`)

**Status:** **Phase-0 PoC**, not full Phase 2–4. `flutter test` passes.

**Actual dependencies** (`pubspec.yaml`): Flutter; `mobile_scanner`; `camera`; `geolocator`; `sqflite_sqlcipher`; `path_provider`; `path`; `flutter_secure_storage`; `flutter_image_compress`; `permission_handler`; `crypto`; `dio`; `shared_preferences`; `url_launcher`; `cryptography`. 

**Not present yet:** `riverpod`, `go_router`, `drift`, WorkManager, FCM/firebase_messaging, `tflite_flutter`, LiteRT model assets, full offline-first outbox, full on-device biometric matching. The earlier stack line overstated target, not current code.

## Batas Tanggung Jawab (target vs current)
- PoC: QR scanner; GPS logger; camera + compression; SQLCipher; incident report/inbox; `LocalFaceTemplateVault`; `FaceVerificationSetupScreen`.
- Backend API exists separately in `apps/server`. Mobile duty/patrol full offline-first flow not wired end-to-end here.
- **Face verification local on-device LiteRT:** schema/feature + encrypted vault exist; **enrollment disabled** until validated `.tflite` model asset is supplied; not sending embeddings to server.
