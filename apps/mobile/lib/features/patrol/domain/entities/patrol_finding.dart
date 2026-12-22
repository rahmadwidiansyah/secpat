import 'package:equatable/equatable.dart';

/// A light patrol finding, kept separate from incidents until promoted.
class PatrolFinding extends Equatable {
  final String id;
  final String patrolSessionId;
  final String? checkpointId;
  final String source;
  final String note;
  final String urgency;
  final String handlingStatus;
  final String? resolutionNote;
  final DateTime? resolvedAt;
  final String? serverFindingId;
  final String syncStatus;
  final DateTime occurredAtDevice;

  const PatrolFinding({
    required this.id,
    required this.patrolSessionId,
    this.checkpointId,
    required this.source,
    required this.note,
    required this.urgency,
    required this.handlingStatus,
    this.resolutionNote,
    this.resolvedAt,
    this.serverFindingId,
    this.syncStatus = 'pending',
    required this.occurredAtDevice,
  });

  bool get isOpen => handlingStatus == 'open';

  @override
  List<Object?> get props => [
        id,
        patrolSessionId,
        checkpointId,
        source,
        note,
        urgency,
        handlingStatus,
        resolutionNote,
        resolvedAt,
        serverFindingId,
        syncStatus,
        occurredAtDevice,
      ];
}
