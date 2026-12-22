import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_coordinator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';

class _PagedPullRemote implements SyncRemoteDataSource {
  final List<int> requestedCursors = [];
  bool expireFirst = false;
  Map<String, dynamic> bootstrapRaw = const {};

  @override
  Future<SyncPullResponse> pull({
    required int cursor,
    int limit = 200,
  }) async {
    requestedCursors.add(cursor);

    if (expireFirst && requestedCursors.length == 1) {
      throw const SyncCursorExpiredException();
    }

    if (requestedCursors.length == 1 || (expireFirst && requestedCursors.length == 2)) {
      // For expired recovery, requested[0] failed; requested[1] is cursor 0.
    }

    if (cursor == 0) {
      return const SyncPullResponse(
        changes: [],
        nextCursor: 1,
        hasMore: true,
      );
    }
    return SyncPullResponse(changes: const [], nextCursor: cursor);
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
  Future<String> startPatrolSession({
    required String dutySessionId,
    String? routeId,
    List<String>? selfieChallenges,
    DateTime? startedAtDevice,
  }) => throw UnimplementedError();

  @override
  Future<void> completePatrolSession({
    required String patrolSessionId,
    DateTime? completedAtDevice,
  }) => throw UnimplementedError();

  @override
  Future<SyncPushResponse> pushEvents(
    List<Map<String, dynamic>> events, {
    required String syncBatchId,
    required String deviceId,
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
  }) => throw UnimplementedError();

  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) =>
      throw UnimplementedError();

  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) =>
      throw UnimplementedError();

  @override
  Future<BootstrapResponse> bootstrap() async {
    return BootstrapResponse(
      cursor: (bootstrapRaw['initial_change_cursor'] as num?)?.toInt() ?? 0,
      syncToken: 'test-token',
      raw: bootstrapRaw,
    );
  }
}

void main() {
  late AppDatabase database;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    database = AppDatabase.forTesting();
  });

  tearDown(() async {
    await database.close();
  });

  SyncPullCoordinator coordinator(_PagedPullRemote remote) {
    return SyncPullCoordinator(
      remoteDataSource: remote,
      syncStateDao: database.syncStateDao,
      processor: SyncPullProcessor(database),
    );
  }

  test('pages until hasMore=false, advancing cursor only after apply',
      () async {
    final remote = _PagedPullRemote();

    final cursor = await coordinator(remote).syncPull(limit: 50);

    expect(remote.requestedCursors, [0, 1]);
    expect(cursor, 1);
    expect(await database.syncStateDao.getSyncState('last_pull_cursor'), '1');
  });

  test('CURSOR_EXPIRED triggers recovery hook + restart from bootstrap',
      () async {
    final remote = _PagedPullRemote()..expireFirst = true;
    var recoveryCalls = 0;

    final cursor = await coordinator(remote).syncPull(
      recoverFromExpiredCursor: () async {
        recoveryCalls++;
      },
    );

    expect(recoveryCalls, 1);
    expect(remote.requestedCursors.first, 0);
    expect(remote.requestedCursors[1], 0);
    expect(cursor, 1);
  });

  test('CURSOR_EXPIRED without recovery hook throws SyncCursorExpiredException',
      () async {
    final remote = _PagedPullRemote()..expireFirst = true;

    await expectLater(
      coordinator(remote).syncPull(),
      throwsA(isA<SyncCursorExpiredException>()),
    );
  });

  test('recovery applies bootstrap entities and advances the cursor',
      () async {
    final remote = _PagedPullRemote()
      ..bootstrapRaw = {
        'initial_change_cursor': 9,
        'checkpoints': [
          {
            'id': 'cp-bootstrap',
            'code': 'CP-B',
            'name': 'Checkpoint Bootstrap',
            'zone': {
              'id': 'zone-1',
              'building_id': 'building-1',
              'code': 'Z1',
              'name': 'Zone 1',
            },
          },
        ],
      };

    final cursor = await coordinator(remote).recoverFromExpiredCursor();

    expect(cursor, 9);
    final checkpoint =
        await database.checkpointsDao.getCheckpoint('cp-bootstrap');
    expect(checkpoint?.name, 'Checkpoint Bootstrap');
    expect(await database.syncStateDao.getSyncState('last_pull_cursor'), '9');
  });
}
