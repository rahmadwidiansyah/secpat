import 'package:equatable/equatable.dart';

class PatrolEvent extends Equatable {
  final String id;
  final String patrolSessionId;
  final String checkpointId;
  final String guardUserId;
  final int sequenceNumber;
  final DateTime scannedAtDevice;
  final DateTime? scannedAtServer;
  final bool photoRequired;
  final String? photoMediaAssetId;
  final String? photoPath;
  final String? photoSha256;
  final String? selfiePath;
  final String? selfieSha256;
  final String? qrSignature;
  final String? qrPublicKeyUsed;
  final double? gpsLatitude;
  final double? gpsLongitude;
  final double? gpsAccuracyM;
  final String status;
  final String idempotencyKey;

  const PatrolEvent({
    required this.id,
    required this.patrolSessionId,
    required this.checkpointId,
    required this.guardUserId,
    required this.sequenceNumber,
    required this.scannedAtDevice,
    this.scannedAtServer,
    required this.photoRequired,
    this.photoMediaAssetId,
    this.photoPath,
    this.photoSha256,
    this.selfiePath,
    this.selfieSha256,
    this.qrSignature,
    this.qrPublicKeyUsed,
    this.gpsLatitude,
    this.gpsLongitude,
    this.gpsAccuracyM,
    required this.status,
    required this.idempotencyKey,
  });

  @override
  List<Object?> get props => [
        id,
        patrolSessionId,
        checkpointId,
        guardUserId,
        sequenceNumber,
        scannedAtDevice,
        scannedAtServer,
        photoRequired,
        photoMediaAssetId,
        photoPath,
        photoSha256,
        selfiePath,
        selfieSha256,
        qrSignature,
        qrPublicKeyUsed,
        gpsLatitude,
        gpsLongitude,
        gpsAccuracyM,
        status,
        idempotencyKey,
      ];

  PatrolEvent copyWith({
    String? id,
    String? patrolSessionId,
    String? checkpointId,
    String? guardUserId,
    int? sequenceNumber,
    DateTime? scannedAtDevice,
    DateTime? scannedAtServer,
    bool? photoRequired,
    String? photoMediaAssetId,
    String? photoPath,
    String? photoSha256,
    String? selfiePath,
    String? selfieSha256,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
    String? status,
    String? idempotencyKey,
  }) {
    return PatrolEvent(
      id: id ?? this.id,
      patrolSessionId: patrolSessionId ?? this.patrolSessionId,
      checkpointId: checkpointId ?? this.checkpointId,
      guardUserId: guardUserId ?? this.guardUserId,
      sequenceNumber: sequenceNumber ?? this.sequenceNumber,
      scannedAtDevice: scannedAtDevice ?? this.scannedAtDevice,
      scannedAtServer: scannedAtServer ?? this.scannedAtServer,
      photoRequired: photoRequired ?? this.photoRequired,
      photoMediaAssetId: photoMediaAssetId ?? this.photoMediaAssetId,
      photoPath: photoPath ?? this.photoPath,
      photoSha256: photoSha256 ?? this.photoSha256,
      selfiePath: selfiePath ?? this.selfiePath,
      selfieSha256: selfieSha256 ?? this.selfieSha256,
      qrSignature: qrSignature ?? this.qrSignature,
      qrPublicKeyUsed: qrPublicKeyUsed ?? this.qrPublicKeyUsed,
      gpsLatitude: gpsLatitude ?? this.gpsLatitude,
      gpsLongitude: gpsLongitude ?? this.gpsLongitude,
      gpsAccuracyM: gpsAccuracyM ?? this.gpsAccuracyM,
      status: status ?? this.status,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    );
  }
}
