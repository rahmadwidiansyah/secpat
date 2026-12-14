import '../entities/patrol_event.dart';
import '../entities/checklist_item.dart';
import '../repositories/patrol_repository.dart';

class RecordPatrolEventUseCase {
  final PatrolRepository _repository;

  RecordPatrolEventUseCase(this._repository);

  Future<PatrolEvent> call({
    required String patrolSessionId,
    required String checkpointId,
    required String guardUserId,
    required int sequenceNumber,
    required DateTime scannedAt,
    required bool photoRequired,
    String? photoMediaAssetId,
    String? photoPath,
    String? photoSha256,
    int? photoFileSize,
    String? photoUnavailableReason,
    String? selfiePath,
    String? selfieSha256,
    int? selfieFileSize,
    String? selfieUnavailableReason,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
    int dwellSeconds = 0,
    List<CapturedPhoto> extraPhotos = const [],
  }) async {
    return _repository.recordPatrolEvent(
      patrolSessionId: patrolSessionId,
      checkpointId: checkpointId,
      guardUserId: guardUserId,
      sequenceNumber: sequenceNumber,
      scannedAt: scannedAt,
      photoRequired: photoRequired,
      photoMediaAssetId: photoMediaAssetId,
      photoPath: photoPath,
      photoSha256: photoSha256,
      photoFileSize: photoFileSize,
      photoUnavailableReason: photoUnavailableReason,
      selfiePath: selfiePath,
      selfieSha256: selfieSha256,
      selfieFileSize: selfieFileSize,
      selfieUnavailableReason: selfieUnavailableReason,
      qrSignature: qrSignature,
      qrPublicKeyUsed: qrPublicKeyUsed,
      gpsLatitude: gpsLatitude,
      gpsLongitude: gpsLongitude,
      gpsAccuracyM: gpsAccuracyM,
      dwellSeconds: dwellSeconds,
      extraPhotos: extraPhotos,
    );
  }
}