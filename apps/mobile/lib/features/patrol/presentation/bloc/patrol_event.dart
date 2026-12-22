import 'package:equatable/equatable.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';

sealed class PatrolEvent extends Equatable {
  const PatrolEvent();

  @override
  List<Object?> get props => [];
}

class RecordFindingRequested extends PatrolEvent {
  final String patrolSessionId;
  final String? checkpointId;
  final String note;
  final String urgency;
  final String handlingStatus;
  final String? resolutionNote;
  final DateTime occurredAt;
  final List<CapturedPhoto> photos;
  final List<CapturedPhoto> resolutionPhotos;

  const RecordFindingRequested({
    required this.patrolSessionId,
    this.checkpointId,
    required this.note,
    required this.urgency,
    required this.handlingStatus,
    this.resolutionNote,
    required this.occurredAt,
    this.photos = const [],
    this.resolutionPhotos = const [],
  });

  @override
  List<Object?> get props => [
        patrolSessionId,
        checkpointId,
        note,
        urgency,
        handlingStatus,
        resolutionNote,
        occurredAt,
        photos,
        resolutionPhotos,
      ];
}

class StartPatrolRequested extends PatrolEvent {
  final String dutySessionId;
  final String guardUserId;
  final String assignmentId;
  final String routeId;
  final int routeVersion;
  final String sequenceMode;

  const StartPatrolRequested({
    required this.dutySessionId,
    required this.guardUserId,
    required this.assignmentId,
    required this.routeId,
    required this.routeVersion,
    required this.sequenceMode,
  });

  @override
  List<Object?> get props => [
        dutySessionId,
        guardUserId,
        assignmentId,
        routeId,
        routeVersion,
        sequenceMode,
      ];
}

class CompletePatrolRequested extends PatrolEvent {
  final String patrolSessionId;

  const CompletePatrolRequested(this.patrolSessionId);

  @override
  List<Object?> get props => [patrolSessionId];
}

class RecordPatrolEventRequested extends PatrolEvent {
  final String patrolSessionId;
  final String checkpointId;
  final String guardUserId;
  final int sequenceNumber;
  final DateTime scannedAt;
  final bool photoRequired;
  final String? photoMediaAssetId;
  final String? photoPath;
  final String? photoSha256;
  final int? photoFileSize;
  final String? photoUnavailableReason;
  final String? selfiePath;
  final String? selfieSha256;
  final int? selfieFileSize;
  final String? selfieUnavailableReason;
  final String? qrSignature;
  final String? qrPublicKeyUsed;
  final double? gpsLatitude;
  final double? gpsLongitude;
  final double? gpsAccuracyM;
  final int dwellSeconds;
  final List<CapturedPhoto> extraPhotos;

  const RecordPatrolEventRequested({
    required this.patrolSessionId,
    required this.checkpointId,
    required this.guardUserId,
    required this.sequenceNumber,
    required this.scannedAt,
    required this.photoRequired,
    this.photoMediaAssetId,
    this.photoPath,
    this.photoSha256,
    this.photoFileSize,
    this.photoUnavailableReason,
    this.selfiePath,
    this.selfieSha256,
    this.selfieFileSize,
    this.selfieUnavailableReason,
    this.qrSignature,
    this.qrPublicKeyUsed,
    this.gpsLatitude,
    this.gpsLongitude,
    this.gpsAccuracyM,
    this.dwellSeconds = 0,
    this.extraPhotos = const [],
  });

  @override
  List<Object?> get props => [
        patrolSessionId,
        checkpointId,
        guardUserId,
        sequenceNumber,
        scannedAt,
        photoRequired,
        photoMediaAssetId,
        photoPath,
        photoSha256,
        photoFileSize,
        photoUnavailableReason,
        selfiePath,
        selfieSha256,
        selfieFileSize,
        selfieUnavailableReason,
        qrSignature,
        qrPublicKeyUsed,
        gpsLatitude,
        gpsLongitude,
        gpsAccuracyM,
        dwellSeconds,
        extraPhotos,
      ];
}

class ScanQrRequested extends PatrolEvent {
  final PatrolSession session;
  final String qrPayload;

  const ScanQrRequested({
    required this.session,
    required this.qrPayload,
  });

  @override
  List<Object?> get props => [session, qrPayload];
}

class CaptureCheckpointMediaRequested extends PatrolEvent {
  final PatrolSession session;
  final ScanValid scan;
  final List<int>? photoBytes;
  final List<int>? selfieBytes;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final String qrSignature;
  final String qrPublicKeyUsed;

  const CaptureCheckpointMediaRequested({
    required this.session,
    required this.scan,
    required this.qrSignature,
    required this.qrPublicKeyUsed,
    this.photoBytes,
    this.selfieBytes,
    this.latitude,
    this.longitude,
    this.accuracy,
  });

  @override
  List<Object?> get props => [
        session,
        scan,
        photoBytes,
        selfieBytes,
        latitude,
        longitude,
        accuracy,
        qrSignature,
        qrPublicKeyUsed,
      ];
}

class ActivePatrolSessionLoaded extends PatrolEvent {
  final String guardUserId;

  const ActivePatrolSessionLoaded(this.guardUserId);

  @override
  List<Object?> get props => [guardUserId];
}

class ActivePatrolSessionSubscriptionRequested extends PatrolEvent {
  final String guardUserId;

  const ActivePatrolSessionSubscriptionRequested(this.guardUserId);

  @override
  List<Object?> get props => [guardUserId];
}

class RouteCheckpointsLoaded extends PatrolEvent {
  final String routeId;

  const RouteCheckpointsLoaded(this.routeId);

  @override
  List<Object?> get props => [routeId];
}
class RecordChecklistRequested extends PatrolEvent {
  final String patrolSessionId;
  final String checkpointId;
  final List<ChecklistResult> results;
  final DateTime checkedAt;

  const RecordChecklistRequested({
    required this.patrolSessionId,
    required this.checkpointId,
    required this.results,
    required this.checkedAt,
  });

  @override
  List<Object?> get props =>
      [patrolSessionId, checkpointId, results, checkedAt];
}
