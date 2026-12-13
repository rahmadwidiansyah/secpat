import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';

abstract class PatrolRemoteDataSource {
  Future<PatrolSession> startPatrolSession({
    required String dutySessionId,
    required String guardUserId,
    required String assignmentId,
    required String routeId,
    required int routeVersion,
    required String sequenceMode,
    required DateTime startedAt,
  });
  Future<PatrolSession> completePatrolSession({
    required String patrolSessionId,
    required DateTime completedAt,
  });
  Future<PatrolEvent> recordPatrolEvent({
    required String patrolSessionId,
    required String checkpointId,
    required String guardUserId,
    required int sequenceNumber,
    required DateTime scannedAt,
    required bool photoRequired,
    String? photoMediaAssetId,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
  });
  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId);
  Future<Route?> getRoute(String id);
  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId);
  Future<bool> validateQrSignature({
    required String checkpointId,
    required String payload,
    required String signature,
    required String publicKey,
  });
}

class PatrolRemoteDataSourceImpl implements PatrolRemoteDataSource {
  final ApiClient _apiClient;
  final QrSignatureVerifier _qrVerifier;

  PatrolRemoteDataSourceImpl(
    this._apiClient, {
    QrSignatureVerifier? qrVerifier,
  }) : _qrVerifier = qrVerifier ?? QrSignatureVerifier();

  @override
  Future<PatrolSession> startPatrolSession({
    required String dutySessionId,
    required String guardUserId,
    required String assignmentId,
    required String routeId,
    required int routeVersion,
    required String sequenceMode,
    required DateTime startedAt,
  }) async {
    final response = await _apiClient.post('/api/v1/patrol/start', data: {
      'duty_session_id': dutySessionId,
      'guard_user_id': guardUserId,
      'assignment_id': assignmentId,
      'route_id': routeId,
      'route_version': routeVersion,
      'sequence_mode': sequenceMode,
      'started_at': startedAt.toIso8601String(),
    });

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data as Map<String, dynamic>;
      return PatrolSession(
        id: data['id'] as String,
        dutySessionId: data['duty_session_id'] as String,
        guardUserId: data['guard_user_id'] as String,
        assignmentId: data['assignment_id'] as String,
        routeId: data['route_id'] as String,
        routeVersionSnapshot: data['route_version_snapshot'] as int,
        runNumber: data['run_number'] as int,
        sequenceModeSnapshot: data['sequence_mode_snapshot'] as String,
        status: data['status'] as String,
        startedAtServer: DateTime.parse(data['started_at_server'] as String),
        startedAtDevice: DateTime.parse(data['started_at_device'] as String),
      );
    }
    throw Exception('Start patrol failed: ${response.statusCode}');
  }

  @override
  Future<PatrolSession> completePatrolSession({
    required String patrolSessionId,
    required DateTime completedAt,
  }) async {
    final response = await _apiClient.post('/api/v1/patrol/complete', data: {
      'patrol_session_id': patrolSessionId,
      'completed_at': completedAt.toIso8601String(),
    });

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      return PatrolSession(
        id: data['id'] as String,
        dutySessionId: data['duty_session_id'] as String,
        guardUserId: data['guard_user_id'] as String,
        assignmentId: data['assignment_id'] as String,
        routeId: data['route_id'] as String,
        routeVersionSnapshot: data['route_version_snapshot'] as int,
        runNumber: data['run_number'] as int,
        sequenceModeSnapshot: data['sequence_mode_snapshot'] as String,
        status: data['status'] as String,
        completedAtServer: DateTime.parse(data['completed_at_server'] as String),
        completedAtDevice: DateTime.parse(data['completed_at_device'] as String),
      );
    }
    throw Exception('Complete patrol failed: ${response.statusCode}');
  }

  @override
  Future<PatrolEvent> recordPatrolEvent({
    required String patrolSessionId,
    required String checkpointId,
    required String guardUserId,
    required int sequenceNumber,
    required DateTime scannedAt,
    required bool photoRequired,
    String? photoMediaAssetId,
    String? qrSignature,
    String? qrPublicKeyUsed,
    double? gpsLatitude,
    double? gpsLongitude,
    double? gpsAccuracyM,
  }) async {
    final response = await _apiClient.post('/api/v1/patrol/event', data: {
      'patrol_session_id': patrolSessionId,
      'checkpoint_id': checkpointId,
      'guard_user_id': guardUserId,
      'sequence_number': sequenceNumber,
      'scanned_at': scannedAt.toIso8601String(),
      'photo_required': photoRequired,
      'photo_media_asset_id': photoMediaAssetId,
      'qr_signature': qrSignature,
      'qr_public_key_used': qrPublicKeyUsed,
      'gps_latitude': gpsLatitude,
      'gps_longitude': gpsLongitude,
      'gps_accuracy_m': gpsAccuracyM,
    });

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data as Map<String, dynamic>;
      return PatrolEvent(
        id: data['id'] as String,
        patrolSessionId: data['patrol_session_id'] as String,
        checkpointId: data['checkpoint_id'] as String,
        guardUserId: data['guard_user_id'] as String,
        sequenceNumber: data['sequence_number'] as int,
        scannedAtDevice: DateTime.parse(data['scanned_at_device'] as String),
        scannedAtServer: data['scanned_at_server'] != null
            ? DateTime.parse(data['scanned_at_server'] as String)
            : null,
        photoRequired: data['photo_required'] as bool,
        photoMediaAssetId: data['photo_media_asset_id'] as String?,
        qrSignature: data['qr_signature'] as String?,
        qrPublicKeyUsed: data['qr_public_key_used'] as String?,
        gpsLatitude: data['gps_latitude'] as double?,
        gpsLongitude: data['gps_longitude'] as double?,
        gpsAccuracyM: data['gps_accuracy_m'] as double?,
        status: data['status'] as String,
        idempotencyKey: data['idempotency_key'] as String,
      );
    }
    throw Exception('Record patrol event failed: ${response.statusCode}');
  }

  @override
  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId) async {
    final response = await _apiClient.get('/api/v1/routes/$routeId/checkpoints');
    if (response.statusCode == 200) {
      final List<dynamic> data = response.data as List<dynamic>;
      return data.map((e) => Checkpoint(
        id: e['id'] as String,
        zoneId: e['zone_id'] as String,
        code: e['code'] as String,
        name: e['name'] as String,
        requiresPhoto: e['requires_photo'] as bool,
        latitude: (e['latitude'] as num?)?.toDouble(),
        longitude: (e['longitude'] as num?)?.toDouble(),
        gpsRadiusM: (e['gps_radius_m'] as num?)?.toDouble(),
        isActive: e['is_active'] as bool,
        qrPublicKey: e['qr_public_key'] as String?,
        qrKeyVersion: e['qr_key_version'] as int?,
        qrValidityDays: e['qr_validity_days'] as int?,
        qrGraceDays: e['qr_grace_days'] as int?,
      )).toList();
    }
    throw Exception('Get checkpoints failed: ${response.statusCode}');
  }

  @override
  Future<Route?> getRoute(String id) async {
    final response = await _apiClient.get('/api/v1/routes/$id');
    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      return Route(
        id: data['id'] as String,
        code: data['code'] as String,
        name: data['name'] as String,
        sequenceMode: data['sequence_mode'] as String,
        selfieMin: data['selfie_min'] as int,
        selfieMax: data['selfie_max'] as int,
        selfieChallengeCheckpointIds:
            ((data['selfie_challenges'] as List<dynamic>?) ?? const [])
                .map((e) => e as String)
                .toList(),
        version: data['version'] as int,
        createdByUserId: data['created_by_user_id'] as String,
      );
    }
    return null;
  }

  @override
  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId) async {
    final response = await _apiClient.get('/api/v1/routes/$routeId/checkpoints/sequence');
    if (response.statusCode == 200) {
      final List<dynamic> data = response.data as List<dynamic>;
      return data.map((e) => RouteCheckpoint(
        id: e['id'] as String,
        routeId: e['route_id'] as String,
        checkpointId: e['checkpoint_id'] as String,
        sequenceOrder: e['sequence_order'] as int,
        isRequired: e['is_required'] as bool,
        photoRequired: e['photo_required'] as bool,
      )).toList();
    }
    throw Exception('Get route checkpoints failed: ${response.statusCode}');
  }

  @override
  Future<bool> validateQrSignature({
    required String checkpointId,
    required String payload,
    required String signature,
    required String publicKey,
  }) async {
    return _qrVerifier.verify(
      payload: payload,
      signature: signature,
      publicKey: publicKey,
    );
  }
}