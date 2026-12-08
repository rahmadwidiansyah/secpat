class SyncResult {
  final int total;
  final int synced;
  final int rejected;
  final int retryable;
  final bool alreadyRunning;

  const SyncResult({
    this.total = 0,
    this.synced = 0,
    this.rejected = 0,
    this.retryable = 0,
    this.alreadyRunning = false,
  });
}

abstract class SyncRepository {
  Future<void> enqueue(
    String eventType,
    Map<String, dynamic> payload,
    String idempotencyKey,
  );

  Future<SyncResult> syncAll();

  Future<int> getPendingCount();
}
