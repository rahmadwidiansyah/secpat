part of 'sync_bloc.dart';

enum SyncStatus { idle, inProgress, success, error, needsReview, offline }

enum SyncConnection { connected, disconnected }

enum SyncDataState { synced, pending, syncing, retrying, needsReview }

extension SyncConnectionLabel on SyncConnection {
  String get label => switch (this) {
    SyncConnection.connected => 'Tersambung',
    SyncConnection.disconnected => 'Tidak ada koneksi',
  };
}

extension SyncDataStateLabel on SyncDataState {
  String get label => switch (this) {
    SyncDataState.synced => 'Tersinkron',
    SyncDataState.pending => 'Menunggu sinkronisasi',
    SyncDataState.syncing => 'Sedang sinkron',
    SyncDataState.retrying => 'Mencoba kembali',
    SyncDataState.needsReview => 'Perlu tindak lanjut',
  };
}

class SyncState extends Equatable {
  final SyncStatus status;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final SyncResult result;
  final String? message;
  final bool pullFailed;
  final String? pullError;
  final DateTime? lastPulledAt;
  final SyncConnection? connection;
  final SyncDataState? dataState;
  final int rejectedCount;

  const SyncState({
    this.status = SyncStatus.idle,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.result = const SyncResult(),
    this.message,
    this.pullFailed = false,
    this.pullError,
    this.lastPulledAt,
    this.connection,
    this.dataState,
    this.rejectedCount = 0,
  });

  SyncConnection get effectiveConnection =>
      connection ??
      (status == SyncStatus.offline
          ? SyncConnection.disconnected
          : SyncConnection.connected);

  SyncDataState get effectiveDataState {
    if (rejectedCount > 0) return SyncDataState.needsReview;
    if (dataState != null) return dataState!;
    return switch (status) {
      SyncStatus.needsReview => SyncDataState.needsReview,
      SyncStatus.error => SyncDataState.retrying,
      SyncStatus.inProgress =>
        pendingCount > 0 ? SyncDataState.syncing : SyncDataState.synced,
      SyncStatus.success => SyncDataState.synced,
      SyncStatus.offline =>
        pendingCount > 0 ? SyncDataState.pending : SyncDataState.synced,
      SyncStatus.idle =>
        pendingCount > 0 ? SyncDataState.pending : SyncDataState.synced,
    };
  }

  String get connectionLabel => effectiveConnection.label;
  String get dataLabel => effectiveDataState.label;

  SyncState copyWith({
    SyncStatus? status,
    int? pendingCount,
    DateTime? lastSyncedAt,
    SyncResult? result,
    Object? message = _sentinel,
    bool? pullFailed,
    Object? pullError = _sentinel,
    DateTime? lastPulledAt,
    SyncConnection? connection,
    SyncDataState? dataState,
    int? rejectedCount,
  }) {
    return SyncState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      result: result ?? this.result,
      message: message == _sentinel ? this.message : message as String?,
      pullFailed: pullFailed ?? this.pullFailed,
      pullError: pullError == _sentinel ? this.pullError : pullError as String?,
      lastPulledAt: lastPulledAt ?? this.lastPulledAt,
      connection: connection ?? this.connection,
      dataState: dataState ?? this.dataState,
      rejectedCount: rejectedCount ?? this.rejectedCount,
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
    connection,
    dataState,
    rejectedCount,
  ];
}

const _sentinel = Object();
