class SyncResult {
  final int total;
  final int synced;
  final int rejected;
  final int retryable;
  final bool alreadyRunning;
  final bool pullFailed;
  final String? pullError;

  const SyncResult({
    this.total = 0,
    this.synced = 0,
    this.rejected = 0,
    this.retryable = 0,
    this.alreadyRunning = false,
    this.pullFailed = false,
    this.pullError,
  });
}

abstract class SyncRepository {
  Future<void> enqueue(
    String eventType,
    Map<String, dynamic> payload,
    String idempotencyKey,
  );

  Future<SyncResult> syncAll();

  /// Sends the local outbox (and pending media) to the server.
  Future<SyncResult> syncPush();

  /// Pulls server changes into the local database.
  Future<SyncResult> syncPull();

  Future<int> getPendingCount();

  Future<int> getRejectedCount() async => 0;

  /// Drops the exponential backoff so a user-initiated retry runs now.
  Future<void> clearRetrySchedule() async {}
}

SyncResult mergeSyncResults(SyncResult push, SyncResult pull) => SyncResult(
      total: push.total,
      synced: push.synced,
      rejected: push.rejected,
      retryable: push.retryable,
      alreadyRunning: push.alreadyRunning || pull.alreadyRunning,
      pullFailed: pull.pullFailed,
      pullError: pull.pullError,
    );
