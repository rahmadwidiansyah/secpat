import 'package:equatable/equatable.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_finding.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';

sealed class PatrolState extends Equatable {
  const PatrolState();

  @override
  List<Object?> get props => [];
}

class PatrolInitial extends PatrolState {
  const PatrolInitial();
}

class PatrolLoading extends PatrolState {
  const PatrolLoading();
}

class PatrolStartProgress extends PatrolState {
  const PatrolStartProgress();
}

class PatrolActive extends PatrolState {
  final PatrolSession patrolSession;
  final List<RouteCheckpoint> routeCheckpoints;
  final List<PatrolEvent> completedEvents;
  final List<PatrolFinding> findings;

  const PatrolActive({
    required this.patrolSession,
    required this.routeCheckpoints,
    required this.completedEvents,
    this.findings = const [],
  });

  @override
  List<Object?> get props =>
      [patrolSession, routeCheckpoints, completedEvents, findings];

  // Helper to check if a checkpoint is completed
  bool isCheckpointCompleted(String checkpointId) {
    return completedEvents.any((e) => e.checkpointId == checkpointId);
  }

  // Helper to get next required checkpoint in fixed mode
  RouteCheckpoint? getNextRequiredCheckpoint() {
    if (patrolSession.sequenceModeSnapshot != 'fixed') return null;
    
    final requiredCheckpoints = routeCheckpoints.where((rc) => rc.isRequired).toList();
    requiredCheckpoints.sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));
    
    for (final rc in requiredCheckpoints) {
      if (!isCheckpointCompleted(rc.checkpointId)) {
        return rc;
      }
    }
    return null;
  }

  // Check if all required checkpoints are completed
  bool get allRequiredCompleted {
    final requiredCheckpoints = routeCheckpoints.where((rc) => rc.isRequired).toList();
    return requiredCheckpoints.every((rc) => isCheckpointCompleted(rc.checkpointId));
  }
}

class PatrolCompleteProgress extends PatrolState {
  const PatrolCompleteProgress();
}

class PatrolCompleted extends PatrolState {
  final PatrolSession patrolSession;

  const PatrolCompleted(this.patrolSession);

  @override
  List<Object?> get props => [patrolSession];
}

class PatrolError extends PatrolState {
  final String message;

  const PatrolError(this.message);

  @override
  List<Object?> get props => [message];
}

class PatrolNotStarted extends PatrolState {
  const PatrolNotStarted();
}

class RouteCheckpointsLoadedState extends PatrolState {
  final List<RouteCheckpoint> routeCheckpoints;

  const RouteCheckpointsLoadedState(this.routeCheckpoints);

  @override
  List<Object?> get props => [routeCheckpoints];
}

class PatrolScanning extends PatrolState {
  const PatrolScanning();
}

class PatrolScanResultState extends PatrolState {
  final ScanResult result;
  final PatrolSession session;
  final List<RouteCheckpoint> routeCheckpoints;
  final List<PatrolEvent> completedEvents;

  const PatrolScanResultState({
    required this.result,
    required this.session,
    required this.routeCheckpoints,
    required this.completedEvents,
  });

  @override
  List<Object?> get props => [
        result,
        session,
        routeCheckpoints,
        completedEvents,
      ];
}