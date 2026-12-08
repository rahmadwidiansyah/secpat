import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/sync/domain/repositories/sync_repository.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_all_usecase.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class _FakeSyncRepository implements SyncRepository {
  SyncResult result = const SyncResult();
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
      syncAllUseCase: SyncAllUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final states = await bloc.stream.take(2).toList();

    expect(states[0].status, SyncStatus.inProgress);
    expect(states[1].status, SyncStatus.success);
    expect(states[1].pendingCount, 1);
    expect(states[1].result.synced, 2);
  });

  test('SyncRequested emits needsReview when rejected events remain',
      () async {
    final repository = _FakeSyncRepository()
      ..result = const SyncResult(total: 1, rejected: 1);
    final bloc = SyncBloc(
      syncAllUseCase: SyncAllUseCase(repository),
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
      syncAllUseCase: SyncAllUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final states = await bloc.stream.take(2).toList();

    expect(states[1].status, SyncStatus.error);
    expect(states[1].result.retryable, 1);
  });

  test('SyncRequested emits error + pending count on failure', () async {
    final repository = _FakeSyncRepository()
      ..error = Exception('offline')
      ..pending = 3;
    final bloc = SyncBloc(
      syncAllUseCase: SyncAllUseCase(repository),
      getPendingCount: repository.getPendingCount,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final states = await bloc.stream.take(2).toList();

    expect(states[1].status, SyncStatus.error);
    expect(states[1].message, contains('offline'));
    expect(states[1].pendingCount, 3);
  });


  test('SyncStateChanged replaces the current sync state', () async {
    final repository = _FakeSyncRepository();
    final bloc = SyncBloc(
      syncAllUseCase: SyncAllUseCase(repository),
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

  test('coalesces events during sync into one follow-up run', () async {
    // Build a repository whose first call waits until released.
    final repository = _SlowSyncRepository();
    final bloc = SyncBloc(
      syncAllUseCase: SyncAllUseCase(repository),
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
