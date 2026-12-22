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
  bool mediaNetworkFail = false;
  bool media4xxFail = false;
  bool ack403 = false;
  bool rejectCreateWith422 = false;

  int incidentCreateCalls = 0;
  int ackCalls = 0;
  List<String> lastCreateMediaIds = [];
  String? lastAckId;

  DioException _dio4xx(int statusCode, String path, [Map<String, dynamic>? data]) {
    return DioException(
      requestOptions: RequestOptions(path: path, method: 'POST'),
      response: Response<Object?>(
        statusCode: statusCode,
        data: data,
        requestOptions: RequestOptions(path: path, method: 'POST'),
      ),
    );
  }

  DioException _dioNetwork() {
    return DioException(
      requestOptions: RequestOptions(path: '/'),
      type: DioExceptionType.connectionTimeout,
      message: 'network down',
    );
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
  }) async {
    if (mediaNetworkFail) {
      throw _dioNetwork();
    }
    if (media4xxFail) {
      throw _dio4xx(422, '/media');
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
    String? patrolEventId,
    required String sha256,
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
  Future<String> createIncident(
    Map<String, dynamic> payload,
    List<String> mediaIds,
  ) async {
    if (rejectCreateWith422) {
      throw _dio4xx(422, '/incidents', {'code': 'INVALID_INCIDENT'});
    }
    incidentCreateCalls++;
    lastCreateMediaIds = mediaIds;
    return 'srv-incident-1';
  }

  @override
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  }) => throw UnimplementedError();

  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) async {
    if (ack403) {
      throw _dio4xx(403, '/incidents/$serverIncidentId/acknowledge',
          {'code': 'NOT_A_RECIPIENT'});
    }
    ackCalls++;
    lastAckId = serverIncidentId;
  }

  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) =>
      throw UnimplementedError();

  @override
  Future<BootstrapResponse> bootstrap() async {
    return const BootstrapResponse(cursor: 0, syncToken: 'test-token');
  }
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

  Future<String> seedMediaForOutbox(
    String outboxId,
    String mediaAssetId,
  ) async {
    final dir = await Directory.systemTemp.createTemp('secpat_inc_test');
    final file = File('${dir.path}/photo.jpg');
    final bytes = utf8.encode('fake-jpeg-$mediaAssetId');
    await file.writeAsBytes(bytes, flush: true);
    final sha = sha256.convert(bytes).toString();

    await db.mediaAssetsDao.insertMediaAsset(MediaAssetsCompanion.insert(
      id: mediaAssetId,
      incidentId: Value('inc-1'),
      attachmentType: 'photo',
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

  Future<OutboxData?> outboxStatus(String id) async {
    return db.outboxDao.getOutboxEntry(id);
  }

  Future<String?> idMapValue(String localId) async {
    final raw = await db.syncStateDao.getSyncState('incident_id_map');
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return decoded[localId]?.toString();
  }

  Future<void> seedIncident(
    String id, {
    DateTime? receivedAtServer,
  }) async {
    await db.incidentsDao.insertIncident(IncidentsCompanion.insert(
      id: id,
      title: 'Insiden',
      description: 'Deskripsi',
      status: 'submitted',
      reporterUserId: 'user-1',
      receivedAtServer:
          receivedAtServer == null ? const Value(null) : Value(receivedAtServer),
    ));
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
      incidentsDao: db.incidentsDao,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncRepositoryImpl incident dispatcher', () {
    test('incident.created tanpa media: create dikirim, id map tersimpan, synced',
        () async {
      await seedOutbox('ob-create', 'incident.created', {
        'incident_id': 'inc-1',
        'title': 'Insiden Baru',
        'status': 'submitted',
      });

      await repository.syncAll();

      expect(remote.incidentCreateCalls, 1);
      expect(remote.lastCreateMediaIds, isEmpty);
      expect(await idMapValue('inc-1'), 'srv-incident-1');
      final entry = await outboxStatus('ob-create');
      expect(entry?.status, 'synced');
    });

    test('incident.created sudah terpetakan: create tidak dipanggil lagi',
        () async {
      await db.syncStateDao.setSyncState(
        'incident_id_map',
        jsonEncode({'inc-1': 'srv-incident-1'}),
      );
      await seedOutbox('ob-create', 'incident.created', {
        'incident_id': 'inc-1',
        'title': 'Insiden Baru',
        'status': 'submitted',
      });

      await repository.syncAll();

      expect(remote.incidentCreateCalls, 0);
      final entry = await outboxStatus('ob-create');
      expect(entry?.status, 'synced');
    });

    test('incident.created foto masih pending (gagal jaringan): create tidak dikirim',
        () async {
      await seedOutbox('ob-create', 'incident.created', {
        'incident_id': 'inc-1',
        'title': 'Insiden Berfoto',
        'status': 'submitted',
      });
      await seedMediaForOutbox('ob-create', 'media-inc-1');
      remote.mediaNetworkFail = true;

      await repository.syncAll();

      expect(remote.incidentCreateCalls, 0);
      final entry = await outboxStatus('ob-create');
      expect(entry?.status, 'pending');
      expect(entry?.lastError, contains('INCIDENT_MEDIA_PENDING'));
      final upload =
          await db.outboxUploadsDao.getUploadsForOutbox('ob-create');
      expect(upload.single.status, 'pending');
    });

    test('incident.created foto gagal terminal (4xx): tetap pending', () async {
      await seedOutbox('ob-create', 'incident.created', {
        'incident_id': 'inc-1',
        'title': 'Insiden Berfoto',
        'status': 'submitted',
      });
      await seedMediaForOutbox('ob-create', 'media-inc-1');
      remote.media4xxFail = true;

      await repository.syncAll();

      expect(remote.incidentCreateCalls, 0);
      final entry = await outboxStatus('ob-create');
      expect(entry?.status, 'pending');
      expect(entry?.lastError, contains('INCIDENT_MEDIA_PENDING'));
      final upload =
          await db.outboxUploadsDao.getUploadsForOutbox('ob-create');
      expect(upload.single.status, 'failed');
    });

    test('incident.created semua foto selesai: media_ids berisi id aset',
        () async {
      await seedOutbox('ob-create', 'incident.created', {
        'incident_id': 'inc-1',
        'title': 'Insiden Berfoto',
        'status': 'submitted',
      });
      await seedMediaForOutbox('ob-create', 'media-inc-1');

      await repository.syncAll();

      expect(remote.incidentCreateCalls, 1);
      expect(remote.lastCreateMediaIds, ['media-inc-1']);
      final entry = await outboxStatus('ob-create');
      expect(entry?.status, 'synced');
      expect(await idMapValue('inc-1'), 'srv-incident-1');
    });

    test('incident.acknowledged setelah create (map ada): ack id server',
        () async {
      await db.syncStateDao.setSyncState(
        'incident_id_map',
        jsonEncode({'inc-1': 'srv-incident-1'}),
      );
      await seedOutbox('ob-ack', 'incident.acknowledged', {
        'incident_id': 'inc-1',
      });

      await repository.syncAll();

      expect(remote.ackCalls, 1);
      expect(remote.lastAckId, 'srv-incident-1');
      final entry = await outboxStatus('ob-ack');
      expect(entry?.status, 'synced');
    });

    test('incident.acknowledged insiden server-side (receivedAtServer set): '
        'ack id lokal', () async {
      await seedIncident('inc-1', receivedAtServer: DateTime.now().toUtc());
      await seedOutbox('ob-ack', 'incident.acknowledged', {
        'incident_id': 'inc-1',
      });

      await repository.syncAll();

      expect(remote.ackCalls, 1);
      expect(remote.lastAckId, 'inc-1');
      final entry = await outboxStatus('ob-ack');
      expect(entry?.status, 'synced');
    });

    test('ack sukses hanya mengubah acknowledgement state', () async {
      await seedIncident('inc-1', receivedAtServer: DateTime.now().toUtc());
      await seedOutbox('ob-ack', 'incident.acknowledged', {
        'incident_id': 'inc-1',
      });

      await repository.syncAll();

      final row = await db.incidentsDao.getIncident('inc-1');
      expect(row!.status, 'submitted');
      expect(row.acknowledgementState, 'acknowledged');
    });

    test('ack 403 menandai rejected tanpa mengubah status insiden', () async {
      await seedIncident('inc-1', receivedAtServer: DateTime.now().toUtc());
      await seedOutbox('ob-ack', 'incident.acknowledged', {
        'incident_id': 'inc-1',
      });
      remote.ack403 = true;

      await repository.syncAll();

      final row = await db.incidentsDao.getIncident('inc-1');
      expect(row!.status, 'submitted');
      expect(row.acknowledgementState, 'rejected');
      expect(row.acknowledgementError, contains('HTTP_403'));
    });

    test('incident.acknowledged lokal belum create: WAITING_INCIDENT_CREATE',
        () async {
      await seedIncident('inc-1');
      await seedOutbox('ob-ack', 'incident.acknowledged', {
        'incident_id': 'inc-1',
      });

      await repository.syncAll();

      expect(remote.ackCalls, 0);
      final entry = await outboxStatus('ob-ack');
      expect(entry?.status, 'pending');
      expect(entry?.lastError, contains('WAITING_INCIDENT_CREATE'));
    });

    test('REST ack 403: outbox rejected final', () async {
      await db.syncStateDao.setSyncState(
        'incident_id_map',
        jsonEncode({'inc-1': 'srv-incident-1'}),
      );
      await seedOutbox('ob-ack', 'incident.acknowledged', {
        'incident_id': 'inc-1',
      });
      remote.ack403 = true;

      await repository.syncAll();

      final entry = await outboxStatus('ob-ack');
      expect(entry?.status, 'rejected');
      expect(entry?.lastError, isNotNull);
    });

    test('REST create 4xx (bukan 401): outbox rejected final', () async {
      await seedOutbox('ob-create', 'incident.created', {
        'incident_id': 'inc-1',
        'title': 'Insiden Baru',
        'status': 'submitted',
      });
      remote.rejectCreateWith422 = true;

      await repository.syncAll();

      final entry = await outboxStatus('ob-create');
      expect(entry?.status, 'rejected');
      expect(entry?.lastError, contains('INCIDENT_CREATE'));
    });

    test('incident.urgent_broadcast: drain menjadi synced', () async {
      await seedOutbox('ob-broadcast', 'incident.urgent_broadcast', {
        'incident_id': 'inc-1',
      });

      await repository.syncAll();

      expect(remote.incidentCreateCalls, 0);
      final entry = await outboxStatus('ob-broadcast');
      expect(entry?.status, 'synced');
    });
  });
}
