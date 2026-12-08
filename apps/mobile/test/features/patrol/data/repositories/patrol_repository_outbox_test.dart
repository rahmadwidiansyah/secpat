import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_remote_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/repositories/patrol_repository_impl.dart';

class _MockPatrolRemoteDataSource extends Mock
    implements PatrolRemoteDataSource {}

void main() {
  late AppDatabase db;
  late PatrolRepositoryImpl repository;

  setUp(() {
    db = AppDatabase.forTesting();
    repository = PatrolRepositoryImpl(
      PatrolLocalDataSourceImpl(
        db.patrolSessionsDao,
        db.patrolEventsDao,
        db.checkpointsDao,
        db.routesDao,
        db.routeCheckpointsDao,
      ),
      _MockPatrolRemoteDataSource(),
      db.outboxDao,
      LocalSequenceGenerator(db.syncStateDao),
      mediaAssetsDao: db.mediaAssetsDao,
      outboxUploadsDao: db.outboxUploadsDao,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('enqueues patrol.checkpoint with photo_sha256 and idempotency_key',
      () async {
    final event = await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: true,
      photoPath: '/data/secpat/media/photo.jpg',
      photoSha256: 'abc123',
      photoFileSize: 4096,
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));
    expect(outbox.single.eventType, 'patrol.checkpoint');
    expect(outbox.single.payloadJson, contains('"photo_sha256":"abc123"'));
    expect(outbox.single.payloadJson, contains('"idempotency_key"'));
    expect(outbox.single.idempotencyKey, isNotEmpty);
    expect(outbox.single.idempotencyKey, event.idempotencyKey);

    final events = await db.select(db.patrolEvents).get();
    expect(events.single.eventType, 'checkpoint');
    expect(events.single.photoPath, '/data/secpat/media/photo.jpg');
    expect(events.single.photoSha256, 'abc123');

    final assets = await db.select(db.mediaAssets).get();
    expect(assets, hasLength(1));
    expect(assets.single.patrolEventId, event.id);
    expect(assets.single.attachmentType, 'photo');
    expect(assets.single.filePath, '/data/secpat/media/photo.jpg');
    expect(assets.single.sha256, 'abc123');
    expect(assets.single.fileSize, 4096);
  });

  test('inserts a selfie media asset linked to the patrol event', () async {
    final event = await repository.recordPatrolEvent(
      patrolSessionId: 'ps-1',
      checkpointId: 'cp-1',
      guardUserId: 'user-1',
      sequenceNumber: 1,
      scannedAt: DateTime.utc(2026, 12, 7, 12),
      photoRequired: false,
      selfiePath: '/data/secpat/selfies/selfie.jpg',
      selfieSha256: 'def456',
      selfieFileSize: 2048,
    );

    final assets = await db.select(db.mediaAssets).get();
    expect(assets, hasLength(1));
    expect(assets.single.patrolEventId, event.id);
    expect(assets.single.attachmentType, 'selfie');
    expect(assets.single.sha256, 'def456');

    final outbox = await db.select(db.outbox).get();
    expect(outbox.single.payloadJson, contains('"selfie_sha256":"def456"'));
  });
}
