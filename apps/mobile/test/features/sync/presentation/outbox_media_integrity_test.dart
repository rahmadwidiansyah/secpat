import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting();
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> seedMedia() async {
    final dir = await Directory.systemTemp.createTemp('secpat_media_ref');
    final file = File('${dir.path}/evidence.jpg');
    await file.writeAsBytes([1, 2, 3, 4]);
    await db.mediaAssetsDao.insertMediaAsset(
      MediaAssetsCompanion.insert(
        id: 'media-1',
        attachmentType: 'photo',
        filePath: file.path,
        sha256: 'hash',
        fileSize: 4,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    return file.path;
  }

  Future<void> seedOutbox(String id) async {
    await db.outboxDao.insertOutbox(
      OutboxCompanion.insert(
        id: id,
        eventType: 'incident.created',
        payloadJson: '{}',
        idempotencyKey: 'idem-$id',
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> seedUpload(String id, String outboxId) async {
    await db.outboxUploadsDao.insertOutboxUpload(
      OutboxUploadsCompanion.insert(
        id: id,
        outboxId: outboxId,
        mediaAssetId: 'media-1',
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  test('media file survives until the last outbox reference is removed', () async {
    final path = await seedMedia();
    await seedOutbox('o1');
    await seedOutbox('o2');
    await seedUpload('u1', 'o1');
    await seedUpload('u2', 'o2');

    expect(await db.mediaAssetsDao.mediaReferenceCount('media-1'), 2);
    expect(await db.mediaAssetsDao.deleteMediaFileIfUnreferenced('media-1'), isFalse);
    expect(File(path).existsSync(), isTrue);

    await (db.delete(db.outboxUploads)..where((t) => t.id.equals('u1'))).go();
    expect(await db.mediaAssetsDao.deleteMediaFileIfUnreferenced('media-1'), isFalse);
    expect(File(path).existsSync(), isTrue);

    await (db.delete(db.outboxUploads)..where((t) => t.id.equals('u2'))).go();
    expect(await db.mediaAssetsDao.deleteMediaFileIfUnreferenced('media-1'), isTrue);
    expect(File(path).existsSync(), isFalse);
  });

  test('patrol event reference also keeps the media file', () async {
    final path = await seedMedia();
    await seedOutbox('o1');
    await seedUpload('u1', 'o1');
    await db.into(db.patrolEvents).insert(PatrolEventsCompanion.insert(
          id: 'event-1',
          patrolSessionId: 'ps-1',
          checkpointId: 'cp-1',
          eventType: 'checkpoint',
          sequenceOrder: 1,
          photoPath: Value(path),
          occurredAtDevice: DateTime.now().toUtc(),
          idempotencyKey: 'idem-event-1',
        ));

    expect(await db.mediaAssetsDao.mediaReferenceCount('media-1'), 2);
    expect(await db.mediaAssetsDao.deleteMediaFileIfUnreferenced('media-1'), isFalse);
    expect(File(path).existsSync(), isTrue);

    await (db.delete(db.patrolEvents)..where((t) => t.id.equals('event-1'))).go();
    await (db.delete(db.outboxUploads)..where((t) => t.id.equals('u1'))).go();

    expect(await db.mediaAssetsDao.mediaReferenceCount('media-1'), 0);
    expect(await db.mediaAssetsDao.deleteMediaFileIfUnreferenced('media-1'), isTrue);
    expect(File(path).existsSync(), isFalse);
  });

  test('arsip mempertahankan metadata, status asli, dan media', () async {
    final path = await seedMedia();
    await seedOutbox('o1');
    await seedUpload('u1', 'o1');
    await db.outboxDao.markOutboxRejected('o1', 'Hanya penerima', errorCode: 'NOT_A_RECIPIENT');

    await db.outboxDao.archiveOutbox('o1', 'Bukti sudah ditinjau');

    final row = await db.outboxDao.getOutboxEntry('o1');
    expect(row!.status, 'rejected');
    expect(row.lastError, 'Hanya penerima');
    expect(row.errorCode, 'NOT_A_RECIPIENT');
    expect(row.archivedAt, isNotNull);
    expect(row.archiveReason, 'Bukti sudah ditinjau');
    expect(await db.outboxDao.getArchivedOutbox(), hasLength(1));
    expect(await db.mediaAssetsDao.mediaReferenceCount('media-1'), 1);
    expect(await db.mediaAssetsDao.deleteMediaFileIfUnreferenced('media-1'), isFalse);
    expect(File(path).existsSync(), isTrue);
  });

  test('rejected outbox records increment attempts', () async {
    await seedOutbox('o1');
    await db.outboxDao.markOutboxRejected(
      'o1',
      'Hanya penerima',
      errorCode: 'NOT_A_RECIPIENT',
    );

    final row = await db.outboxDao.getOutboxEntry('o1');
    expect(row!.attempts, 1);
    expect(row.lastError, 'Hanya penerima');
    expect(row.errorCode, 'NOT_A_RECIPIENT');
    expect(row.status, 'rejected');
  });
}
