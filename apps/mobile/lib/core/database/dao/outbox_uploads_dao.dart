import 'package:drift/drift.dart';
import '../app_database.dart';

class OutboxUploadsDao {
  final AppDatabase _db;

  OutboxUploadsDao(this._db);

  Future<void> insertOutboxUpload(OutboxUploadsCompanion entry) {
    return _db.into(_db.outboxUploads).insert(entry);
  }

  Future<OutboxUpload?> getOutboxUpload(String id) {
    return (_db.select(_db.outboxUploads)..where((u) => u.id.equals(id))).getSingleOrNull();
  }

  Future<List<OutboxUpload>> getPendingUploads({int limit = 50}) {
    return (_db.select(_db.outboxUploads)
          ..where((u) => u.status.equals('pending'))
          ..orderBy([(u) => OrderingTerm.asc(u.createdAt)])
          ..limit(limit))
        .get();
  }

  Future<List<OutboxUpload>> getUploadsForOutbox(String outboxId) {
    return (_db.select(_db.outboxUploads)
          ..where((u) => u.outboxId.equals(outboxId)))
        .get();
  }

  Future<void> markUploading(String id, String uploadSessionId) {
    return (_db.update(_db.outboxUploads)
          ..where((u) => u.id.equals(id)))
        .write(OutboxUploadsCompanion(
      status: const Value('uploading'),
      uploadSessionId: Value(uploadSessionId),
    ));
  }

  Future<void> markCompleted(String id, String serverMediaId) {
    return (_db.update(_db.outboxUploads)
          ..where((u) => u.id.equals(id)))
        .write(OutboxUploadsCompanion(
      status: const Value('completed'),
      serverMediaId: Value(serverMediaId),
      uploadedAt: Value(DateTime.now().toUtc()),
    ));
  }

  Future<void> markFailed(String id, String error) async {
    final entry = await getOutboxUpload(id);
    if (entry != null) {
      await (_db.update(_db.outboxUploads)
            ..where((u) => u.id.equals(id)))
          .write(OutboxUploadsCompanion(
        status: const Value('failed'),
        lastError: Value(error),
        attempts: Value(entry.attempts + 1),
        nextAttemptAt: Value(DateTime.now().toUtc().add(const Duration(minutes: 5))),
      ));
    }
  }

  Future<void> incrementAttempts(String id, String error) async {
    final entry = await getOutboxUpload(id);
    if (entry != null) {
      await (_db.update(_db.outboxUploads)
            ..where((u) => u.id.equals(id)))
          .write(OutboxUploadsCompanion(
        attempts: Value(entry.attempts + 1),
        lastError: Value(error),
        status: const Value('pending'),
        nextAttemptAt: Value(DateTime.now().toUtc().add(const Duration(minutes: 5))),
      ));
    }
  }
}