import '../entities/patrol_event.dart';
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
    String? selfiePath,
    String? selfieSha256,
    int? selfieFileSize,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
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
      selfiePath: selfiePath,
      selfieSha256: selfieSha256,
      selfieFileSize: selfieFileSize,
      qrSignature: qrSignature,
      qrPublicKeyUsed: qrPublicKeyUsed,
      gpsLatitude: gpsLatitude,
      gpsLongitude: gpsLongitude,
      gpsAccuracyM: gpsAccuracyM,
    );
  }
}