import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';
import 'package:secpat_mobile/features/face_verification/domain/repositories/face_verification_repository.dart';

/// Mencatat hasil verifikasi wajah secara offline-first.
///
/// Menulis ke outbox lokal; pengiriman ke `POST /api/v1/face-verifications`
/// ditangani dispatcher sinkron. Tak ada pemanggilan remote di use case ini.
/// Mengembalikan id outbox.
class RecordFaceVerificationUseCase {
  final FaceVerificationRepository _repository;
  final void Function()? _onRecorded;

  RecordFaceVerificationUseCase(
    this._repository, {
    void Function()? onRecorded,
  }) : _onRecorded = onRecorded;

  Future<String> call(FaceVerificationParams params) async {
    final id = await _repository.record(params);
    _onRecorded?.call();
    return id;
  }
}
