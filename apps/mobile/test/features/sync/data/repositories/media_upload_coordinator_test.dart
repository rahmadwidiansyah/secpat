import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/sync/data/datasources/sync_remote_datasource.dart';
import 'package:secpat_mobile/features/sync/data/repositories/media_upload_coordinator.dart';

class _FakeSyncRemote implements SyncRemoteDataSource {
  String? lastCreateRole;
  String? lastCreateMime;
  String? lastOwnerEventId;
  String? lastPutRole;
  String? lastPutPatrolEventId;
  String? lastCompleteId;
  int createCalls = 0;
  int putCalls = 0;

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
    createCalls++;
    lastCreateRole = mediaRole;
    lastCreateMime = mimeType;
    lastOwnerEventId = ownerEventId;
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
  }) async {
    putCalls++;
    lastPutRole = mediaRole;
    lastPutPatrolEventId = patrolEventId;
  }

  @override
  Future<MediaCompleteResult> completeMediaUpload({
    required String mediaId,
  }) async {
    lastCompleteId = mediaId;
    return MediaCompleteResult(mediaId: mediaId, serverMediaId: mediaId, status: 'uploaded');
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
  Future<SyncPushResponse> pushEvents(List<Map<String, dynamic>> events, {required String syncBatchId, required String deviceId}) => throw UnimplementedError();
  @override
  Future<SyncPullResponse> pull({required int cursor, int limit = 200}) => throw UnimplementedError();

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
  Future<BootstrapResponse> bootstrap() => throw UnimplementedError();
}

Future<void> _seedMedia({
  required AppDatabase db,
  required String eventType,
  required String attachmentType,
  String? patrolEventId,
}) async {
  final dir = await Directory.systemTemp.createTemp('secpat_media_test');
  final file = File('${dir.path}/photo.jpg');
  final bytes = utf8.encode('fake-jpeg-$eventType-$attachmentType');
  await file.writeAsBytes(bytes, flush: true);
  final sha = sha256.convert(bytes).toString();
  final size = bytes.length;

  final outboxId = 'ob-${eventType}';
  await db.outboxDao.insertOutbox(OutboxCompanion.insert(
    id: outboxId,
    eventType: eventType,
    payloadJson: jsonEncode({
      'incident_id': 'inc-1',
      'patrol_session_id': 'ps-1',
      if (patrolEventId != null) 'patrol_event_id': patrolEventId,
    }),
    idempotencyKey: 'idem-$eventType',
    status: const Value('pending'),
    attempts: const Value(0),
    createdAt: DateTime.now().toUtc(),
  ));

  final mediaId = 'media-$eventType';
  await db.mediaAssetsDao.insertMediaAsset(MediaAssetsCompanion.insert(
    id: mediaId,
    incidentId: eventType == 'incident.created' ? Value('inc-1') : const Value(null),
    attachmentType: attachmentType,
    filePath: file.path,
    sha256: sha,
    fileSize: size,
    createdAt: DateTime.now().toUtc(),
  ));

  await db.outboxUploadsDao.insertOutboxUpload(OutboxUploadsCompanion(
    id: Value('ou-$eventType'),
    outboxId: Value(outboxId),
    mediaAssetId: Value(mediaId),
    status: const Value('pending'),
    attempts: const Value(0),
    createdAt: Value(DateTime.now().toUtc()),
  ));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('MediaUploadCoordinator', () {
    test('incident foto -> role incident_photo, completed + serverMediaId', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(db: db, eventType: 'incident.created', attachmentType: 'photo');
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      final uploads = await coordinator.uploadsForOutbox('ob-incident.created');
      expect(uploads, hasLength(1));

      await coordinator.processUploadsForOutbox('ob-incident.created');

      expect(remote.lastCreateRole, 'incident_photo');
      expect(remote.lastCreateMime, 'image/jpeg');
      expect(remote.lastPutRole, 'incident_photo');
      expect(remote.createCalls, 1);
      expect(remote.putCalls, 1);

      final after = await coordinator.uploadsForOutbox('ob-incident.created');
      expect(after.single.status, 'completed');
      expect(after.single.serverMediaId, 'media-incident.created');

      final asset = await db.mediaAssetsDao.getMediaAsset('media-incident.created');
      expect(asset?.serverMediaId, 'media-incident.created');

      await db.close();
    });

    test('finding foto -> role finding_photo tanpa owner event', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(
        db: db,
        eventType: 'patrol.finding_created',
        attachmentType: 'finding_photo',
      );
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-patrol.finding_created');

      expect(remote.lastCreateRole, 'finding_photo');
      expect(remote.lastPutRole, 'finding_photo');
      expect(remote.lastOwnerEventId, isNull);

      await db.close();
    });

    test('finding foto penyelesaian -> role finding_resolution_photo', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(
        db: db,
        eventType: 'patrol.finding_created',
        attachmentType: 'finding_resolution_photo',
      );
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-patrol.finding_created');

      expect(remote.lastCreateRole, 'finding_resolution_photo');

      await db.close();
    });

    test('patrol checkpoint foto -> role checkpoint_photo', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(db: db, eventType: 'patrol.checkpoint', attachmentType: 'photo');
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-patrol.checkpoint');

      expect(remote.lastCreateRole, 'checkpoint_photo');

      await db.close();
    });

    test('patrol photo passes the mapped server event id as owner', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(
        db: db,
        eventType: 'patrol.checkpoint',
        attachmentType: 'photo',
        patrolEventId: 'local-event-1',
      );
      await db.syncStateDao.setSyncState(
        'patrol_event_id_map',
        jsonEncode({'local-event-1': 'server-event-1'}),
      );
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-patrol.checkpoint');

      expect(remote.lastOwnerEventId, 'server-event-1');
      expect(remote.lastPutPatrolEventId, 'server-event-1');

      await db.close();
    });

    test('patrol photo tanpa mapping event ditunda, bukan upload orphan', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(
        db: db,
        eventType: 'patrol.checkpoint',
        attachmentType: 'photo',
        patrolEventId: 'local-event-1',
      );
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-patrol.checkpoint');

      expect(remote.createCalls, 0);
      final after = await coordinator.uploadsForOutbox('ob-patrol.checkpoint');
      expect(after.single.status, 'pending');
      expect(after.single.attempts, 1);
      expect(after.single.lastError, 'OWNER_EVENT_NOT_READY');

      await db.close();
    });

    test('patrol outbox rejected -> upload failed OWNER_EVENT_REJECTED', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(
        db: db,
        eventType: 'patrol.checkpoint',
        attachmentType: 'photo',
        patrolEventId: 'local-event-1',
      );
      await db.syncStateDao.setSyncState(
        'patrol_event_id_map',
        jsonEncode({'local-event-1': 'server-event-1'}),
      );
      await db.outboxDao.markOutboxRejected('ob-patrol.checkpoint', 'REJECTED');
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-patrol.checkpoint');

      expect(remote.createCalls, 0);
      final after = await coordinator.uploadsForOutbox('ob-patrol.checkpoint');
      expect(after.single.status, 'failed');
      expect(after.single.lastError, 'OWNER_EVENT_REJECTED');

      await db.close();
    });

    test('patrol selfie -> role random_selfie', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(db: db, eventType: 'patrol.checkpoint', attachmentType: 'selfie');
      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-patrol.checkpoint');

      expect(remote.lastCreateRole, 'random_selfie');

      await db.close();
    });

    test('file hilang -> upload failed terminal, tidak retry tanpa henti', () async {
      final db = AppDatabase.forTesting();
      await _seedMedia(db: db, eventType: 'incident.created', attachmentType: 'photo');
      // Hapus file di balik aset.
      final asset = await db.mediaAssetsDao.getMediaAsset('media-incident.created');
      File(asset!.filePath).deleteSync();

      final remote = _FakeSyncRemote();
      final coordinator = MediaUploadCoordinator(db: db, remoteDataSource: remote);

      await coordinator.processUploadsForOutbox('ob-incident.created');

      final after = await coordinator.uploadsForOutbox('ob-incident.created');
      expect(after.single.status, 'failed');
      expect(remote.createCalls, 0);

      await db.close();
    });
  });
}
