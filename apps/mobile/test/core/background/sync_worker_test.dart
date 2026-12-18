import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/background/sync_worker.dart';
import 'package:secpat_mobile/features/sync/domain/repositories/sync_repository.dart';

class _FakeSyncRepository implements SyncRepository {
  bool called = false;
  bool throwError = false;
  SyncResult result = const SyncResult();

  @override
  Future<void> enqueue(
    String eventType,
    Map<String, dynamic> payload,
    String idempotencyKey,
  ) async {}

  @override
  Future<int> getPendingCount() async => 0;
  @override
  Future<int> getRejectedCount() async => 0;

  @override
  Future<void> clearRetrySchedule() async {}

  @override
  Future<SyncResult> syncPush() => syncAll();

  @override
  Future<SyncResult> syncPull() async => const SyncResult();

  @override
  Future<SyncResult> syncAll() async {
    called = true;
    if (throwError) throw Exception('sync failed');
    return result;
  }
}

void main() {
  test('runSyncOnce calls syncAll and returns success', () async {
    final repository = _FakeSyncRepository();

    expect(await runSyncOnce(repository), isTrue);
    expect(repository.called, isTrue);
  });

  test('runSyncOnce returns false when syncAll throws', () async {
    final repository = _FakeSyncRepository()..throwError = true;

    expect(await runSyncOnce(repository), isFalse);
  });

  test('runSyncOnce returns false when only the pull failed', () async {
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(pullFailed: true, pullError: 'offline');

    expect(await runSyncOnce(repository), isFalse);
  });
}
