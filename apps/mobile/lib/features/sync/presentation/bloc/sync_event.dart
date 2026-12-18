part of 'sync_bloc.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

class SyncRequested extends SyncEvent {
  /// A user-initiated retry bypasses the exponential backoff.
  final bool force;

  const SyncRequested({this.force = false});

  @override
  List<Object?> get props => [force];
}

/// Pulls master data (bootstrap) before flushing the outbox. Used on resume so
/// new schedules/assignments from the dashboard reach the device.
class MasterSyncRequested extends SyncEvent {
  const MasterSyncRequested();
}

class SyncPendingCountChanged extends SyncEvent {
  final int pendingCount;
  final int rejectedCount;

  const SyncPendingCountChanged(this.pendingCount, {this.rejectedCount = 0});

  @override
  List<Object?> get props => [pendingCount, rejectedCount];
}

class SyncStateChanged extends SyncEvent {
  final SyncState state;

  const SyncStateChanged(this.state);

  @override
  List<Object?> get props => [state];
}

/// Network availability changed. Disconnection maps to
/// [SyncStatus.offline] instead of a generic error.
class SyncConnectivityChanged extends SyncEvent {
  final bool connected;

  const SyncConnectivityChanged(this.connected);

  @override
  List<Object?> get props => [connected];
}
