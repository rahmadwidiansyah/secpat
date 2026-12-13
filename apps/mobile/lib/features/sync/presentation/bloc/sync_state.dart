part of 'sync_bloc.dart';

enum SyncStatus { idle, inProgress, success, error, needsReview, offline }

class SyncState extends Equatable {
  final SyncStatus status;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final SyncResult result;
  final String? message;
  final bool pullFailed;
  final String? pullError;
  final DateTime? lastPulledAt;

  const SyncState({
    this.status = SyncStatus.idle,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.result = const SyncResult(),
    this.message,
    this.pullFailed = false,
    this.pullError,
    this.lastPulledAt,
  });

  SyncState copyWith({
    SyncStatus? status,
    int? pendingCount,
    DateTime? lastSyncedAt,
    SyncResult? result,
    Object? message = _sentinel,
    bool? pullFailed,
    Object? pullError = _sentinel,
    DateTime? lastPulledAt,
  }) {
    return SyncState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      result: result ?? this.result,
      message: message == _sentinel ? this.message : message as String?,
      pullFailed: pullFailed ?? this.pullFailed,
      pullError:
          pullError == _sentinel ? this.pullError : pullError as String?,
      lastPulledAt: lastPulledAt ?? this.lastPulledAt,
    );
  }

  @override
  List<Object?> get props => [
        status,
        pendingCount,
        lastSyncedAt,
        result.total,
        result.synced,
        result.rejected,
        result.retryable,
        result.alreadyRunning,
        result.pullFailed,
        result.pullError,
        message,
        pullFailed,
        pullError,
        lastPulledAt,
      ];
}

const _sentinel = Object();
