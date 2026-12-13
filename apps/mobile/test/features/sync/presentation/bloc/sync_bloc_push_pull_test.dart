import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/sync/domain/repositories/sync_repository.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_pull_usecase.dart';
import 'package:secpat_mobile/features/sync/domain/usecases/sync_push_usecase.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class _FakePushUseCase implements SyncPushUseCase {
  final SyncResult result;
  Object? error;

  _FakePushUseCase(this.result);

  @override
  Future<SyncResult> call() async {
    final error = this.error;
    if (error != null) throw error;
    return result;
  }
}

class _FakePullUseCase implements SyncPullUseCase {
  final SyncResult result;
  final Completer<void>? gate;

  _FakePullUseCase(this.result, {this.gate});

  @override
  Future<SyncResult> call() async {
    final gate = this.gate;
    if (gate != null) await gate.future;
    return result;
  }
}

SyncBloc _bloc({
  required SyncPushUseCase push,
  required SyncPullUseCase pull,
  Future<int> Function()? pending,
}) {
  return SyncBloc(
    syncPushUseCase: push,
    syncPullUseCase: pull,
    getPendingCount: pending ?? () async => 0,
  );
}

void main() {
  test('pull gagal: status error tetapi hasil push tetap tersimpan', () async {
    final bloc = _bloc(
      push: _FakePushUseCase(const SyncResult(total: 1, synced: 1)),
      pull: _FakePullUseCase(
        const SyncResult(pullFailed: true, pullError: 'Koneksi lambat.'),
      ),
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final finalState = await bloc.stream.firstWhere(
      (state) => state.pullFailed,
    );

    expect(finalState.status, SyncStatus.error);
    expect(finalState.result.synced, 1);
    expect(finalState.pullError, 'Koneksi lambat.');
    expect(finalState.message, contains('Data belum diperbarui'));
  });

  test('pending count diperbarui setelah push, sebelum pull selesai',
      () async {
    final gate = Completer<void>();
    final bloc = _bloc(
      push: _FakePushUseCase(const SyncResult(total: 2, synced: 2)),
      pull: _FakePullUseCase(const SyncResult(), gate: gate),
      pending: () async => 3,
    );
    addTearDown(bloc.close);

    bloc.add(SyncRequested());
    final intermediate = await bloc.stream.firstWhere(
      (state) => state.pendingCount == 3,
    );

    expect(intermediate.status, SyncStatus.inProgress);
    expect(intermediate.pullFailed, isFalse);

    gate.complete();
  });

  test('pull berikutnya yang sukses menghapus pullFailed', () async {
    final bloc = _bloc(
      push: _FakePushUseCase(const SyncResult()),
      pull: _FakePullUseCase(const SyncResult()),
    );
    addTearDown(bloc.close);

    bloc.add(const SyncStateChanged(SyncState(pullFailed: true, pullError: 'x')));
    bloc.add(SyncRequested());

    final state = await bloc.stream.firstWhere(
      (state) => state.status == SyncStatus.success,
    );
    expect(state.pullFailed, isFalse);
    expect(state.pullError, isNull);
  });

  test('koneksi putus memetakan SyncStatus.offline, bukan error', () async {
    final bloc = _bloc(
      push: _FakePushUseCase(const SyncResult()),
      pull: _FakePullUseCase(const SyncResult()),
    );
    addTearDown(bloc.close);

    bloc.add(const SyncConnectivityChanged(false));
    final offline = await bloc.stream.first;
    expect(offline.status, SyncStatus.offline);

    bloc.add(const SyncConnectivityChanged(true));
    final online = await bloc.stream.first;
    expect(online.status, SyncStatus.idle);
  });

  test('pull gagal saat offline tetap SyncStatus.offline', () async {
    final bloc = _bloc(
      push: _FakePushUseCase(const SyncResult()),
      pull: _FakePullUseCase(
        const SyncResult(pullFailed: true, pullError: 'offline'),
      ),
    );
    addTearDown(bloc.close);

    bloc.add(const SyncConnectivityChanged(false));
    await bloc.stream.first;

    bloc.add(SyncRequested());
    final failed = await bloc.stream.firstWhere((state) => state.pullFailed);

    expect(failed.status, SyncStatus.offline);
  });
}
