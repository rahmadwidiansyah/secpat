part of 'sync_bloc.dart';

enum SyncStatus { idle, inProgress, success, error, needsReview, offline }

class SyncState extends Equatable {
  final SyncStatus status;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final SyncResult result;
  final String? message;

  const SyncState({
    this.status = SyncStatus.idle,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.result = const SyncResult(),
    this.message,
  });

  SyncState copyWith({
    SyncStatus? status,
    int? pendingCount,
    DateTime? lastSyncedAt,
    SyncResult? result,
    Object? message = _sentinel,
  }) {
    return SyncState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      result: result ?? this.result,
      message: message == _sentinel ? this.message : message as String?,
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
        message,
      ];
}

const _sentinel = Object();
