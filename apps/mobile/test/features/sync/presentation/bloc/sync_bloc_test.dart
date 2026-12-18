import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/sync/domain/repositories/sync_repository.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_pull_usecase.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_push_usecase.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class _FakeSyncRepository implements SyncRepository {
  SyncResult result = const SyncResult();
  SyncResult pullResult = const SyncResult();
  Object? error;
  int pending = 0;

  @override
  Future<void> enqueue(
    String eventType,
    Map<String, dynamic> payload,
    String idempotencyKey,
  ) async {}

  @override
  Future<int> getPendingCount() async => pending;
  @override
  Future<int> getRejectedCount() async => 0;

  @override
  Future<void> clearRetrySchedule() async {}

  @override
  Future<SyncResult> syncPush() => syncAll();

  @override
  Future<SyncResult> syncPull() async => pullResult;

  @override
  Future<SyncResult> syncAll() async {
    final error = this.error;
    if (error != null) throw error;
    return result;
  }
}

void main() {
  test('SyncRequested emits inProgress then success + pending count',
      () async {
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(total: 2, synced: 2)
      ..pending = 1;
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final states = await bloc.stream.take(4).toList();

    expect(states[1].status, SyncStatus.inProgress);
    expect(states.last.status, SyncStatus.success);
    expect(states.last.pendingCount, 1);
    expect(states.last.result.synced, 2);
  });

  test('SyncRequested emits needsReview when rejected events remain',
      () async {
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(total: 1, rejected: 1);
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final states = await bloc.stream.take(2).toList();

    expect(states[1].status, SyncStatus.needsReview);
    expect(states[1].result.rejected, 1);
  });

  test('SyncRequested emits retryable error when retryable events remain',
      () async {
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(total: 1, retryable: 1);
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final states = await bloc.stream.take(2).toList();

    expect(states[1].status, SyncStatus.error);
    expect(states[1].result.retryable, 1);
  });

  test('SyncRequested emits error when pull failed even if push succeeded',
      () async {
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(total: 1, synced: 1)
      ..pullResult = const SyncResult(
        pullFailed: true,
        pullError: 'Koneksi lambat.',
      );
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final failed = await bloc.stream.firstWhere((state) => state.pullFailed);

    expect(failed.status, SyncStatus.error);
    expect(failed.message, contains('Data belum diperbarui'));
  });

  test('SyncRequested emits error + pending count on failure', () async {
    final repository = _FakeSyncRepository()
      ..error = Exception('offline')
      ..pending = 3;
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final states = await bloc.stream.take(3).toList();

    expect(states[2].status, SyncStatus.error);
    expect(states[2].message, contains('offline'));
    expect(states[2].pendingCount, 3);
  });


  test('SyncStateChanged replaces the current sync state', () async {
    final repository = _FakeSyncRepository();
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    const replacement = SyncState(
      status: SyncStatus.needsReview,
      pendingCount: 4,
      message: 'Perlu ditinjau.',
    );
    bloc.add(const SyncStateChanged(replacement));

    expect(await bloc.stream.first, replacement);
  });

  test('MasterSyncRequested pulls master data before running the outbox sync',
      () async {
    final calls = <String>[];
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(total: 1, synced: 1);
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
      syncMasterData: () async => calls.add('master'),
    );
    addTearDown(bloc.close);

    bloc.add(const MasterSyncRequested());
    final state = await bloc.stream
        .firstWhere((state) => state.status == SyncStatus.success);

    expect(calls, ['master']);
    expect(state.result.synced, 1);
  });

  test('MasterSyncRequested still syncs the outbox when master data fails',
      () async {
    final calls = <String>[];
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(total: 1, synced: 1);
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
      syncMasterData: () async {
        calls.add('master');
        throw Exception('offline');
      },
    );
    addTearDown(bloc.close);

    bloc.add(const MasterSyncRequested());
    final state = await bloc.stream
        .firstWhere((state) => state.status == SyncStatus.success);

    expect(calls, ['master']);
    expect(state.result.synced, 1);
  });

  test('forced retry clears the backoff before syncing', () async {
    var cleared = 0;
    final repository = _FakeSyncRepository();
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
      resetRetryBackoff: () async => cleared++,
    );
    addTearDown(bloc.close);

    bloc.add(const SyncRequested(force: true));
    await bloc.stream.firstWhere((state) => state.status == SyncStatus.success);

    expect(cleared, 1);
  });

  test('master sync also clears the backoff', () async {
    var cleared = 0;
    final repository = _FakeSyncRepository();
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
      syncMasterData: () async {},
      resetRetryBackoff: () async => cleared++,
    );
    addTearDown(bloc.close);

    bloc.add(const MasterSyncRequested());
    await bloc.stream.firstWhere((state) => state.status == SyncStatus.success);

    expect(cleared, 1);
  });

  test('coalesces events during sync into one follow-up run', () async {
    // Build a repository whose first call waits until released.
    final repository = _SlowSyncRepository();
    final bloc = SyncBloc(
      syncPushUseCase: SyncPushUseCase(repository),
      syncPullUseCase: SyncPullUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    await Future<void>.delayed(Duration.zero);
    expect(repository.calls, 1);

    bloc.add(SyncRequested());
    await Future<void>.delayed(Duration.zero);
    expect(repository.calls, 1);

    repository.releaseFirst();
    await bloc.stream.firstWhere((state) => state.status == SyncStatus.success);
    await Future<void>.delayed(Duration.zero);

    expect(repository.calls, 2);
  });
}

class _SlowSyncRepository implements SyncRepository {
  int calls = 0;
  bool _release = false;

  void releaseFirst() {
    _release = true;
  }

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
    calls++;
    if (calls == 1) {
      while (!_release) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    }
    return const SyncResult();
  }
}
