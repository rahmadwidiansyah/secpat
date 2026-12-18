import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/friendly_error.dart';
import '../../domain/repositories/sync_repository.dart';
import '../../domain/usecases/sync_pull_usecase.dart';
import '../../domain/usecases/sync_push_usecase.dart';

part 'sync_event.dart';
part 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final SyncPushUseCase _syncPushUseCase;
  final SyncPullUseCase _syncPullUseCase;
  final Future<int> Function() _getPendingCount;
  final Future<int> Function()? _getRejectedCount;
  final Future<void> Function()? _syncMasterData;
  final Future<void> Function()? _resetRetryBackoff;
  bool _syncRequestedAgain = false;

  SyncBloc({
    required SyncPushUseCase syncPushUseCase,
    required SyncPullUseCase syncPullUseCase,
    required Future<int> Function() getPendingCount,
    Future<int> Function()? getRejectedCount,
    Future<void> Function()? syncMasterData,
    Future<void> Function()? resetRetryBackoff,
  })  : _syncPushUseCase = syncPushUseCase,
        _syncPullUseCase = syncPullUseCase,
        _getPendingCount = getPendingCount,
        _getRejectedCount = getRejectedCount,
        _syncMasterData = syncMasterData,
        _resetRetryBackoff = resetRetryBackoff,
        super(const SyncState()) {
    on<SyncRequested>(_onSyncRequested);
    on<MasterSyncRequested>(_onMasterSyncRequested);
    on<SyncPendingCountChanged>(_onSyncPendingCountChanged);
    on<SyncStateChanged>(_onSyncStateChanged);
    on<SyncConnectivityChanged>(_onSyncConnectivityChanged);
    _seedCounts();
  }

  Future<void> _seedCounts() async {
    final pending = await _getPendingCount();
    final rejected = await _getRejectedCount?.call() ?? 0;
    add(SyncPendingCountChanged(pending, rejectedCount: rejected));
  }

  Future<void> _onMasterSyncRequested(
    MasterSyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (state.status == SyncStatus.inProgress) return;

    // A resume is a fresh chance to deliver stuck events, so drop backoff.
    await _resetRetryBackoff?.call();

    // Master data comes first so the outbox has fresh checkpoint, route and
    // assignment references. A failed pull must not block the outbox sync.
    final syncMasterData = _syncMasterData;
    if (syncMasterData != null) {
      try {
        await syncMasterData();
      } catch (_) {}
    }

    await _runSyncRequested(emit);
  }

  void _onSyncPendingCountChanged(
    SyncPendingCountChanged event,
    Emitter<SyncState> emit,
  ) {
    emit(state.copyWith(
      pendingCount: event.pendingCount,
      rejectedCount: event.rejectedCount,
    ));
  }

  void _onSyncStateChanged(SyncStateChanged event, Emitter<SyncState> emit) {
    emit(event.state);
  }

  Future<void> _onSyncRequested(
    SyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (state.status == SyncStatus.inProgress) {
      _syncRequestedAgain = true;
      return;
    }

    if (event.force) {
      await _resetRetryBackoff?.call();
    }

    await _runSyncRequested(emit);

    if (_syncRequestedAgain) {
      _syncRequestedAgain = false;
      await _runSyncRequested(emit);
    }
  }

  Future<void> _runSyncRequested(Emitter<SyncState> emit) async {
    emit(state.copyWith(
      status: _effectiveStatus(SyncStatus.inProgress),
      message: null,
    ));

    _lastPullResult = null;
    _lastPullError = null;

    final pullFuture = _syncPullUseCase().then<SyncResult>((result) {
      _lastPullResult = result;
      return result;
    }).catchError((Object error) {
      _lastPullError = error;
      return const SyncResult();
    });

    SyncResult pushResult = const SyncResult();
    Object? pushFailure;
    try {
      pushResult = await _syncPushUseCase();
    } catch (e) {
      pushFailure = e;
    }

    final pendingCount = await _getPendingCount();

    // Intermediate: the push backlog is accurate while a slow pull continues.
    emit(state.copyWith(
      status: _effectiveStatus(pushResult.rejected > 0
          ? SyncStatus.needsReview
          : (pushResult.retryable > 0 || pushFailure != null)
              ? SyncStatus.error
              : SyncStatus.inProgress),
      pendingCount: pendingCount,
      result: pushResult,
      lastSyncedAt: DateTime.now().toUtc(),
      message: pushResult.rejected > 0
          ? 'Ada event yang ditolak perlu ditinjau.'
          : pushResult.retryable > 0
              ? 'Sebagian event belum tersinkron dan akan dicoba lagi.'
              : pushFailure != null
                  ? friendlyErrorMessage(pushFailure)
                  : null,
    ));

    await pullFuture;

    if (_lastPullError != null) {
      final error = friendlyErrorMessage(_lastPullError!);
      emit(state.copyWith(
        status: _effectiveStatus(SyncStatus.error),
        pullFailed: true,
        pullError: error,
        message: 'Data belum diperbarui. $error',
      ));
      return;
    }

    final merged = mergeSyncResults(
      pushResult,
      _lastPullResult ?? const SyncResult(),
    );
    final rejectedCount = await _getRejectedCount?.call() ?? merged.rejected;

    emit(state.copyWith(
      status: _effectiveStatus(merged.rejected > 0
          ? SyncStatus.needsReview
          : (merged.retryable > 0 || merged.pullFailed || pushFailure != null)
              ? SyncStatus.error
              : SyncStatus.success),
      pendingCount: pendingCount,
      rejectedCount: rejectedCount,
      result: merged,
      pullFailed: merged.pullFailed,
      pullError: merged.pullError,
      lastPulledAt:
          merged.pullFailed ? state.lastPulledAt : DateTime.now().toUtc(),
      message: merged.rejected > 0
          ? 'Ada event yang ditolak perlu ditinjau.'
          : merged.pullFailed
              ? 'Data belum diperbarui. ${merged.pullError ?? 'Periksa koneksi lalu coba lagi.'}'
              : merged.retryable > 0
                  ? 'Sebagian event belum tersinkron dan akan dicoba lagi.'
                  : pushFailure != null
                      ? friendlyErrorMessage(pushFailure)
                      : null,
    ));
  }

  void _onSyncConnectivityChanged(
    SyncConnectivityChanged event,
    Emitter<SyncState> emit,
  ) {
    _offline = !event.connected;
    if (!event.connected) {
      emit(state.copyWith(
        status: SyncStatus.offline,
        connection: SyncConnection.disconnected,
        message: 'Tidak ada koneksi internet.',
      ));
    } else if (state.status == SyncStatus.offline) {
      emit(state.copyWith(
        status: SyncStatus.idle,
        connection: SyncConnection.connected,
        message: null,
      ));
    }
  }

  bool _offline = false;

  /// A disconnected device always reads as offline, even when a sync attempt
  /// fails with a network error.
  SyncStatus _effectiveStatus(SyncStatus status) {
    if (_offline && status != SyncStatus.needsReview) return SyncStatus.offline;
    return status;
  }

  SyncResult? _lastPullResult;
  Object? _lastPullError;
}
