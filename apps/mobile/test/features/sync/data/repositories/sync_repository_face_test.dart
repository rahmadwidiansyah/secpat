import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_repository_impl.dart';

class _FaceFakeRemote implements SyncRemoteDataSource {
  int recordFaceVerificationCalls = 0;
  final List<Map<String, dynamic>> faceRecordPayloads = [];
  bool face422 = false;
  bool face401 = false;
  bool faceNetwork = false;

  DioException _dioResponse(int statusCode, Map<String, dynamic> data) {
    final options = RequestOptions(path: '/api/v1/face-verifications', method: 'POST');
    return DioException(
      requestOptions: options,
      response: Response<Object?>(
        statusCode: statusCode,
        data: data,
        requestOptions: options,
      ),
    );
  }

  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) async {
    if (faceNetwork) {
      throw DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionTimeout,
        message: 'network down',
      );
    }
    if (face422) {
      throw _dioResponse(422, {'code': 'INVALID_FACE_VERIFICATION'});
    }
    if (face401) {
      throw _dioResponse(401, {'code': 'UNAUTHORIZED'});
    }
    recordFaceVerificationCalls++;
    faceRecordPayloads.add(payload);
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
  Future<SyncPullResponse> pull({required int cursor, int limit = 200}) =>
      throw UnimplementedError();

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
  Future<String> createIncident(Map<String, dynamic> payload, List<String> mediaIds) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  }) => throw UnimplementedError();

  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) =>
      throw UnimplementedError();

  @override
  Future<BootstrapResponse> bootstrap() => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late _FaceFakeRemote remote;
  late SyncRepositoryImpl repository;

  Future<void> seedOutbox(
    String id,
    String eventType,
    Map<String, dynamic> payload,
  ) async {
    await db.outboxDao.insertOutbox(OutboxCompanion.insert(
      id: id,
      eventType: eventType,
      payloadJson: jsonEncode(payload),
      idempotencyKey: 'idem-$id',
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: DateTime.now().toUtc(),
    ));
  }

  Future<OutboxData?> outboxStatus(String id) async {
    return db.outboxDao.getOutboxEntry(id);
  }

  setUp(() async {
    db = AppDatabase.forTesting();
    remote = _FaceFakeRemote();
    repository = SyncRepositoryImpl(
      outboxDao: db.outboxDao,
      syncStateDao: db.syncStateDao,
      remoteDataSource: remote,
      deviceIdProvider: () async => 'device-1',
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncRepositoryImpl face verification dispatcher', () {
    test('face.verification_recorded sukses: 1 POST, outbox synced', () async {
      await seedOutbox('ob-face', 'face.verification_recorded', {
        'purpose': 'manual',
        'result': 'unavailable',
        'performed_at_device': DateTime.utc(2026, 12, 8, 10).toIso8601String(),
      });

      await repository.syncAll();

      expect(remote.recordFaceVerificationCalls, 1);
      expect(remote.faceRecordPayloads.single['result'], 'unavailable');
      expect(remote.faceRecordPayloads.single.containsKey('similarity_score'), isFalse);
      final entry = await outboxStatus('ob-face');
      expect(entry?.status, 'synced');
    });

    test('face.verification_recorded gagal 4xx (422): rejected final, tak retry',
        () async {
      await seedOutbox('ob-face', 'face.verification_recorded', {
        'purpose': 'manual',
        'result': 'unavailable',
      });
      remote.face422 = true;

      await repository.syncAll();

      final entry = await outboxStatus('ob-face');
      expect(entry?.status, 'rejected');
      expect(entry?.lastError, contains('FACE_VERIFY: HTTP_422'));
    });

    test('face.verification_recorded gagal 401: pending (retry), attempts naik',
        () async {
      await seedOutbox('ob-face', 'face.verification_recorded', {
        'purpose': 'manual',
        'result': 'unavailable',
      });
      remote.face401 = true;

      await repository.syncAll();

      final entry = await outboxStatus('ob-face');
      expect(entry?.status, 'pending');
      expect(entry?.attempts, 1);
      expect(entry?.lastError, isNotNull);
    });

    test('face.verification_recorded gagal jaringan: pending (retry)', () async {
      await seedOutbox('ob-face', 'face.verification_recorded', {
        'purpose': 'manual',
        'result': 'unavailable',
      });
      remote.faceNetwork = true;

      await repository.syncAll();

      final entry = await outboxStatus('ob-face');
      expect(entry?.status, 'pending');
      expect(entry?.attempts, 1);
      expect(entry?.lastError, contains('FACE_VERIFY_FAILED'));
    });

    test('event type tak dikenal tetap rejected UNSUPPORTED_EVENT_TYPE',
        () async {
      await seedOutbox('ob-x', 'x.y', {'whatever': 1});

      await repository.syncAll();

      expect(remote.recordFaceVerificationCalls, 0);
      final entry = await outboxStatus('ob-x');
      expect(entry?.status, 'rejected');
      expect(entry?.lastError, contains('UNSUPPORTED_EVENT_TYPE'));
    });

    test('re-syncAll setelah synced: tak POST ulang (tanpa duplikat)',
        () async {
      await seedOutbox('ob-face', 'face.verification_recorded', {
        'purpose': 'manual',
        'result': 'unavailable',
      });

      await repository.syncAll();
      await repository.syncAll();

      expect(remote.recordFaceVerificationCalls, 1);
      final entry = await outboxStatus('ob-face');
      expect(entry?.status, 'synced');
    });
  });
}
