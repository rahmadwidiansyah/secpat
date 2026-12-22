import '../entities/checkpoint.dart';
import '../entities/checklist_item.dart';
import '../entities/patrol_event.dart';
import '../entities/patrol_finding.dart';
import '../entities/patrol_session.dart';
import '../entities/route.dart';
import '../entities/route_checkpoint.dart';

abstract class PatrolRepository {
  // Patrol Session
  Future<PatrolSession?> getActivePatrolSession(String guardUserId);
  Future<PatrolSession> startPatrolSession({
    required String dutySessionId,
    required String guardUserId,
    required String assignmentId,
    required String routeId,
    required int routeVersion,
    required String sequenceMode,
  });
  Future<PatrolSession> completePatrolSession(String patrolSessionId);
  Future<void> savePatrolSession(PatrolSession session);
  Stream<PatrolSession?> watchActivePatrolSession(String guardUserId);

  // Patrol Events
  Future<PatrolEvent> recordPatrolEvent({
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
    List<CapturedPhoto> extraPhotos,
  });
  Future<List<PatrolEvent>> getPatrolEvents(String patrolSessionId);
  Future<void> recordChecklistResults({
    required String patrolSessionId,
    required String checkpointId,
    required List<ChecklistResult> results,
    required DateTime checkedAt,
  });
  Future<void> savePatrolEvent(PatrolEvent event);

  // Patrol Findings
  Future<PatrolFinding> recordFinding({
    required String patrolSessionId,
    String? checkpointId,
    required String note,
    required String urgency,
    required String handlingStatus,
    String? resolutionNote,
    required DateTime occurredAt,
    List<CapturedPhoto> photos,
    List<CapturedPhoto> resolutionPhotos,
  });
  Future<List<PatrolFinding>> getFindings(String patrolSessionId);

  // Checkpoints
  Future<Checkpoint?> getCheckpoint(String id);
  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId);
  Future<void> saveCheckpoint(Checkpoint checkpoint);

  // Routes
  Future<Route?> getRoute(String id);
  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId);
  Future<List<ChecklistItem>> getChecklistItems(String checkpointId);
  Future<void> saveRoute(Route route);
  Future<void> saveRouteCheckpoints(List<RouteCheckpoint> checkpoints);

  // QR Validation
  Future<bool> validateQrSignature({
    required String checkpointId,
    required String payload,
    required String signature,
    required String publicKey,
  });
}