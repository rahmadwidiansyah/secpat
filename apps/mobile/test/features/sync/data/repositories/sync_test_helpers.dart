import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';

/// Shared fake remote for sync repository tests. Gates let a test hold push or
/// pull open to prove they run independently.
class FakeSyncRemote implements SyncRemoteDataSource {
  final List<List<Map<String, dynamic>>> pushCalls = [];
  int pushCount = 0;
  int pullCalls = 0;

  Completer<void>? pushGate;
  Completer<void>? pullGate;
  final Completer<void> pullStarted = Completer<void>();

  bool failPull = false;
  String patrolStartError = '';

  @override
  Future<SyncPushResponse> pushEvents(
    List<Map<String, dynamic>> events, {
    required String syncBatchId,
    required String deviceId,
  }) async {
    final gate = pushGate;
    if (gate != null) await gate.future;
    pushCalls.add(events);
    pushCount++;
    return SyncPushResponse(
      results: [
        for (final event in events)
          {
            'event_id': event['event_id'],
            'status': 'accepted',
            'server_event_id': 'server-${event['event_id']}',
            'retryable': false,
          },
      ],
    );
  }

  @override
  Future<SyncPullResponse> pull({required int cursor, int limit = 200}) async {
    pullCalls++;
    if (!pullStarted.isCompleted) pullStarted.complete();
    final gate = pullGate;
    if (gate != null) await gate.future;
    if (failPull) throw Exception('offline');
    return SyncPullResponse(nextCursor: cursor);
  }

  @override
  Future<String> startPatrolSession({
    required String dutySessionId,
    String? routeId,
    List<String>? selfieChallenges,
    DateTime? startedAtDevice,
  }) async {
    if (patrolStartError.isNotEmpty) {
      throw Exception(patrolStartError);
    }
    return 'server-ps-1';
  }

  @override
  Future<String> startDutySession({
    required String assignmentId,
    DateTime? checkInDeviceAt,
  }) => throw UnimplementedError();

  @override
  Future<void> endDutySession({
    required String dutySessionId,
    DateTime? checkOutDeviceAt,
  }) => throw UnimplementedError();

  @override
  Future<void> completePatrolSession({
    required String patrolSessionId,
    DateTime? completedAtDevice,
  }) => throw UnimplementedError();

  @override
  Future<MediaUploadResult> createMediaUpload({
    required String mediaId,
    required String mediaRole,
    required String mimeType,
    required int sizeBytes,
    required String sha256,
    String? ownerEventId,
    Map<String, dynamic>? gps,
    DateTime? capturedAt,
  }) => throw UnimplementedError();

  @override
  Future<void> putMediaContent({
    required String mediaId,
    required String mediaRole,
    required List<int> bytes,
    String? patrolEventId,
    required String sha256,
  }) => throw UnimplementedError();

  @override
  Future<MediaCompleteResult> completeMediaUpload({required String mediaId}) =>
      throw UnimplementedError();

  @override
  Future<String> createIncident(
    Map<String, dynamic> payload,
    List<String> mediaIds,
  ) => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  }) async =>
      {'id': 'server-finding-${payload['finding_id']}'};

  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) =>
      throw UnimplementedError();

  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) =>
      throw UnimplementedError();

  @override
  Future<BootstrapResponse> bootstrap() => throw UnimplementedError();
}

Future<void> seedCheckpointOutbox(
  AppDatabase db,
  String id, {
  String patrolSessionId = 'ps-1',
  String checkpointId = 'cp-1',
}) async {
  await db.outboxDao.insertOutbox(OutboxCompanion.insert(
    id: id,
    eventType: 'patrol.checkpoint',
    payloadJson: jsonEncode({
      'patrol_session_id': patrolSessionId,
      'checkpoint_id': checkpointId,
      'patrol_event_id': 'local-$id',
      'scanned_at': DateTime.utc(2026, 12, 11, 10).toIso8601String(),
    }),
    idempotencyKey: 'idem-$id',
    status: const Value('pending'),
    attempts: const Value(0),
    createdAt: DateTime.now().toUtc(),
  ));
}
