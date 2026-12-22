import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';
import 'package:secpat_mobile/features/sync/data/repositories/media_upload_coordinator.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_repository_impl.dart';

class _FakeSyncRemote implements SyncRemoteDataSource {
  bool rejectCreateWith422 = false;
  bool duplicateResponse = false;
  bool mediaNetworkFail = false;
  final List<List<Map<String, dynamic>>> pushCalls = [];
  int findingCreateCalls = 0;
  String? lastPatrolSessionId;
  Map<String, dynamic>? lastPayload;

  DioException _dio4xx(int statusCode, String path) {
    return DioException(
      requestOptions: RequestOptions(path: path, method: 'POST'),
      response: Response<Object?>(
        statusCode: statusCode,
        data: {'code': 'FINDING_INVALID'},
        requestOptions: RequestOptions(path: path, method: 'POST'),
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  }) async {
    if (rejectCreateWith422) {
      throw _dio4xx(422, '/patrol-sessions/$patrolSessionId/findings');
    }
    findingCreateCalls++;
    lastPatrolSessionId = patrolSessionId;
    lastPayload = payload;
    return {
      'id': 'srv-finding-1',
      'client_finding_uuid': payload['finding_id'],
      'status': duplicateResponse ? 'duplicate' : 'accepted',
    };
  }

  @override
  Future<SyncPushResponse> pushEvents(
    List<Map<String, dynamic>> events, {
    required String syncBatchId,
    required String deviceId,
  }) async {
    pushCalls.add(events);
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
  Future<MediaUploadResult> createMediaUpload({
    required String mediaId,
    required String mediaRole,
    required String mimeType,
    required int sizeBytes,
    required String sha256,
    String? ownerEventId,
    Map<String, dynamic>? gps,
    DateTime? capturedAt,
  }) async {
    if (mediaNetworkFail) {
      throw DioException(
        requestOptions: RequestOptions(path: '/api/v1/media/upload-sessions'),
        type: DioExceptionType.connectionTimeout,
        message: 'network down',
      );
    }
    return MediaUploadResult(
      mediaId: mediaId,
      uploadPath: '/api/v1/media/$mediaId/content',
    );
  }

  @override
  Future<void> putMediaContent({
    required String mediaId,
    required String mediaRole,
    required List<int> bytes,
    required String sha256,
    String? patrolEventId,
  }) async {}

  @override
  Future<MediaCompleteResult> completeMediaUpload({required String mediaId}) async {
    return MediaCompleteResult(
      mediaId: mediaId,
      serverMediaId: mediaId,
      status: 'uploaded',
    );
  }

  @override
  Future<String> startDutySession({required String assignmentId, DateTime? checkInDeviceAt}) => throw UnimplementedError();
  @override
  Future<void> endDutySession({required String dutySessionId, DateTime? checkOutDeviceAt}) => throw UnimplementedError();
  @override
  Future<String> startPatrolSession({required String dutySessionId, String? routeId, List<String>? selfieChallenges, DateTime? startedAtDevice}) => throw UnimplementedError();
  @override
  Future<void> completePatrolSession({required String patrolSessionId, DateTime? completedAtDevice}) => throw UnimplementedError();
  @override
  Future<SyncPullResponse> pull({required int cursor, int limit = 200}) => throw UnimplementedError();
  @override
  Future<String> createIncident(Map<String, dynamic> payload, List<String> mediaIds) => throw UnimplementedError();
  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) => throw UnimplementedError();
  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) => throw UnimplementedError();
  @override
  Future<BootstrapResponse> bootstrap() => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late _FakeSyncRemote remote;
  late SyncRepositoryImpl repository;

  Future<void> seedOutbox(
    String id,
    String eventType,
    Map<String, dynamic> payload, {
    String? idempotencyKey,
  }) async {
    await db.outboxDao.insertOutbox(OutboxCompanion.insert(
      id: id,
      eventType: eventType,
      payloadJson: jsonEncode(payload),
      idempotencyKey: idempotencyKey ?? 'idem-$id',
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: DateTime.now().toUtc(),
    ));
  }

  Future<void> seedFinding(String id) async {
    await db.patrolFindingsDao.insertFinding(PatrolFindingsCompanion.insert(
      id: id,
      patrolSessionId: 'ps-1',
      source: 'manual',
      note: 'Jendela rusak',
      urgency: 'high',
      handlingStatus: 'open',
      occurredAtDevice: DateTime.utc(2026, 12, 7, 12),
      createdAt: DateTime.now().toUtc(),
    ));
  }

  Future<String> seedMediaForOutbox(
    String outboxId,
    String mediaAssetId, {
    String attachmentType = 'finding_photo',
  }) async {
    final dir = await Directory.systemTemp.createTemp('secpat_finding_test');
    final file = File('${dir.path}/photo.jpg');
    final bytes = utf8.encode('fake-jpeg-$mediaAssetId');
    await file.writeAsBytes(bytes, flush: true);
    final sha = sha256.convert(bytes).toString();

    await db.mediaAssetsDao.insertMediaAsset(MediaAssetsCompanion.insert(
      id: mediaAssetId,
      patrolFindingId: const Value('finding-1'),
      attachmentType: attachmentType,
      filePath: file.path,
      sha256: sha,
      fileSize: bytes.length,
      createdAt: DateTime.now().toUtc(),
    ));

    await db.outboxUploadsDao.insertOutboxUpload(OutboxUploadsCompanion(
      id: Value('ou-$mediaAssetId'),
      outboxId: Value(outboxId),
      mediaAssetId: Value(mediaAssetId),
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: Value(DateTime.now().toUtc()),
    ));

    return mediaAssetId;
  }

  setUp(() async {
    db = AppDatabase.forTesting();
    remote = _FakeSyncRemote();
    repository = SyncRepositoryImpl(
      outboxDao: db.outboxDao,
      syncStateDao: db.syncStateDao,
      remoteDataSource: remote,
      deviceIdProvider: () async => 'device-1',
      mediaUploadCoordinator: MediaUploadCoordinator(
        db: db,
        remoteDataSource: remote,
      ),
      patrolFindingsDao: db.patrolFindingsDao,
    );
    await db.syncStateDao.setSyncState(
      'patrol_id_map',
      jsonEncode({'ps-1': 'server-ps-1'}),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncRepositoryImpl finding dispatcher', () {
    test('finding dibuat idempoten setelah media selesai diunggah', () async {
      await seedFinding('finding-1');
      await seedOutbox(
        'ob-finding',
        'patrol.finding_created',
        {
          'finding_id': 'finding-1',
          'patrol_session_id': 'ps-1',
          'checkpoint_id': 'cp-1',
          'note': 'Jendela rusak',
          'urgency': 'high',
          'handling_status': 'open',
          'occurred_at_device': DateTime.utc(2026, 12, 7, 12).toIso8601String(),
          'photo_media_ids': ['media-1'],
        },
        idempotencyKey: 'finding-1',
      );
      await seedMediaForOutbox('ob-finding', 'media-1');

      await repository.syncAll();

      expect(remote.findingCreateCalls, 1);
      expect(remote.lastPatrolSessionId, 'server-ps-1');
      expect(remote.lastPayload?['finding_id'], 'finding-1');
      expect(remote.lastPayload?['urgency'], 'high');

      final map = jsonDecode(
        (await db.syncStateDao.getSyncState('patrol_finding_id_map'))!,
      ) as Map;
      expect(map['finding-1'], 'srv-finding-1');

      final row = await db.patrolFindingsDao.getFinding('finding-1');
      expect(row?.syncStatus, 'synced');
      expect(row?.serverFindingId, 'srv-finding-1');

      final entry = await db.outboxDao.getOutboxEntry('ob-finding');
      expect(entry?.status, 'synced');
    });

    test('jawaban duplicate tetap dianggap berhasil', () async {
      await seedFinding('finding-1');
      remote.duplicateResponse = true;
      await seedOutbox('ob-finding', 'patrol.finding_created', {
        'finding_id': 'finding-1',
        'patrol_session_id': 'ps-1',
        'note': 'Jendela rusak',
        'urgency': 'high',
        'handling_status': 'open',
      }, idempotencyKey: 'finding-1');

      await repository.syncAll();

      expect(remote.findingCreateCalls, 1);
      final entry = await db.outboxDao.getOutboxEntry('ob-finding');
      expect(entry?.status, 'synced');
      final row = await db.patrolFindingsDao.getFinding('finding-1');
      expect(row?.syncStatus, 'synced');
    });

    test('4xx final menolak outbox dan menandai temuan ditolak', () async {
      await seedFinding('finding-1');
      remote.rejectCreateWith422 = true;
      await seedOutbox('ob-finding', 'patrol.finding_created', {
        'finding_id': 'finding-1',
        'patrol_session_id': 'ps-1',
        'note': 'Jendela rusak',
        'urgency': 'high',
        'handling_status': 'open',
      }, idempotencyKey: 'finding-1');

      await repository.syncAll();

      final entry = await db.outboxDao.getOutboxEntry('ob-finding');
      expect(entry?.status, 'rejected');
      final row = await db.patrolFindingsDao.getFinding('finding-1');
      expect(row?.syncStatus, 'rejected');
      expect(row?.syncError, contains('HTTP_422'));
    });

    test('checklist dengan media tertunda tidak dikirim lebih dulu', () async {
      await seedOutbox('ob-checklist', 'patrol.checklist', {
        'patrol_session_id': 'ps-1',
        'checkpoint_id': 'cp-1',
        'checked_at': DateTime.utc(2026, 12, 7, 12).toIso8601String(),
        'results': [
          {
            'item_key': 'pintu',
            'label': 'Kondisi pintu',
            'result': 'fail',
            'note': 'Kunci rusak',
            'finding_id': 'finding-checklist',
            'urgency': 'medium',
            'handling_status': 'open',
          },
        ],
      });
      await seedMediaForOutbox('ob-checklist', 'media-checklist');
      remote.mediaNetworkFail = true;

      await repository.syncAll();

      expect(remote.pushCalls, isEmpty);
      final entry = await db.outboxDao.getOutboxEntry('ob-checklist');
      expect(entry?.status, 'pending');
      expect(entry?.lastError, contains('CHECKLIST_MEDIA_PENDING'));
      final upload =
          await db.outboxUploadsDao.getUploadsForOutbox('ob-checklist');
      expect(upload.single.status, 'pending');
    });

    test('checklist diterima menandai temuan checklist sebagai synced', () async {
      await db.patrolFindingsDao.insertFinding(PatrolFindingsCompanion.insert(
        id: 'finding-checklist',
        patrolSessionId: 'ps-1',
        source: 'checklist',
        note: 'Kunci rusak',
        urgency: 'medium',
        handlingStatus: 'open',
        occurredAtDevice: DateTime.utc(2026, 12, 7, 12),
        createdAt: DateTime.now().toUtc(),
      ));
      await seedOutbox('ob-checklist', 'patrol.checklist', {
        'patrol_session_id': 'ps-1',
        'checkpoint_id': 'cp-1',
        'checked_at': DateTime.utc(2026, 12, 7, 12).toIso8601String(),
        'results': [
          {
            'item_key': 'pintu',
            'label': 'Kondisi pintu',
            'result': 'fail',
            'note': 'Kunci rusak',
            'finding_id': 'finding-checklist',
            'urgency': 'medium',
            'handling_status': 'open',
          },
        ],
      });

      await repository.syncAll();

      final row =
          await db.patrolFindingsDao.getFinding('finding-checklist');
      expect(row?.syncStatus, 'synced');
      final entry = await db.outboxDao.getOutboxEntry('ob-checklist');
      expect(entry?.status, 'synced');
    });
  });
}
