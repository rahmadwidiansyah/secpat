import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/sync_repository.dart';
import '../../domain/usecases/sync_all_usecase.dart';

part 'sync_event.dart';
part 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final SyncAllUseCase _syncAllUseCase;
  final Future<int> Function() _getPendingCount;
  bool _syncRequestedAgain = false;

  SyncBloc({
    required SyncAllUseCase syncAllUseCase,
    required Future<int> Function() getPendingCount,
  })  : _syncAllUseCase = syncAllUseCase,
        _getPendingCount = getPendingCount,
        super(const SyncState()) {
    on<SyncRequested>(_onSyncRequested);
    on<SyncPendingCountChanged>(_onSyncPendingCountChanged);
    on<SyncStateChanged>(_onSyncStateChanged);
  }

  void _onSyncPendingCountChanged(
    SyncPendingCountChanged event,
    Emitter<SyncState> emit,
  ) {
    emit(state.copyWith(pendingCount: event.pendingCount));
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

    await _runSyncRequested(emit);

    if (_syncRequestedAgain) {
      _syncRequestedAgain = false;
      await _runSyncRequested(emit);
    }
  }

  Future<void> _runSyncRequested(Emitter<SyncState> emit) async {
    emit(state.copyWith(status: SyncStatus.inProgress, message: null));

    try {
      final result = await _syncAllUseCase();
      final pendingCount = await _getPendingCount();

      if (result.alreadyRunning) {
        emit(state.copyWith(
          status: SyncStatus.inProgress,
          pendingCount: pendingCount,
        ));
        return;
      }

      final hasRejected = result.rejected > 0;
      final hasRetryable = result.retryable > 0;
      emit(state.copyWith(
        status: hasRejected
            ? SyncStatus.needsReview
            : hasRetryable
                ? SyncStatus.error
                : SyncStatus.success,
        pendingCount: pendingCount,
        lastSyncedAt: DateTime.now().toUtc(),
        result: result,
        message: hasRejected
            ? 'Ada event yang ditolak perlu ditinjau.'
            : hasRetryable
                ? 'Sebagian event belum tersinkron dan akan dicoba lagi.'
                : null,
      ));
    } catch (e) {
      int pendingCount = state.pendingCount;
      try {
        pendingCount = await _getPendingCount();
      } catch (_) {}

      emit(state.copyWith(
        status: SyncStatus.error,
        pendingCount: pendingCount,
        message: e.toString(),
      ));
    }
  }
}
