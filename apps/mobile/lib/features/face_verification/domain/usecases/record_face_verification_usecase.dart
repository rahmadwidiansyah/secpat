import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';
import 'package:secpat_mobile/features/face_verification/domain/repositories/face_verification_repository.dart';

/// Mencatat hasil verifikasi wajah secara offline-first.
///
/// Menulis ke outbox lokal; pengiriman ke `POST /api/v1/face-verifications`
/// ditangani dispatcher sinkron. Tak ada pemanggilan remote di use case ini.
/// Mengembalikan id outbox.
class RecordFaceVerificationUseCase {
  final FaceVerificationRepository _repository;

  RecordFaceVerificationUseCase(this._repository);

  Future<String> call(FaceVerificationParams params) {
    return _repository.record(params);
  }
}
