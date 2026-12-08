part of 'sync_bloc.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

class SyncRequested extends SyncEvent {
  const SyncRequested();
}

class SyncPendingCountChanged extends SyncEvent {
  final int pendingCount;

  const SyncPendingCountChanged(this.pendingCount);

  @override
  List<Object?> get props => [pendingCount];
}

class SyncStateChanged extends SyncEvent {
  final SyncState state;

  const SyncStateChanged(this.state);

  @override
  List<Object?> get props => [state];
}
