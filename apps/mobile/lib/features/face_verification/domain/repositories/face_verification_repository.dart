import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';

/// Kontrak pelaporan hasil verifikasi wajah (offline-first).
///
/// `record` menulis hasil ke outbox lokal; pengiriman ke server
/// (`POST /api/v1/face-verifications`) dilakukan dispatcher sinkron, bukan
/// dari repository ini. Mengembalikan id outbox.
abstract class FaceVerificationRepository {
  Future<String> record(FaceVerificationParams params);
}
