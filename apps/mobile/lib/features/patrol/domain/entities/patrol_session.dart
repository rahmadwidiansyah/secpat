import 'package:equatable/equatable.dart';

class PatrolSession extends Equatable {
  final String id;
  final String dutySessionId;
  final String guardUserId;
  final String assignmentId;
  final String routeId;
  final int routeVersionSnapshot;
  final int runNumber;
  final String sequenceModeSnapshot;
  final String status;
  final DateTime? startedAtServer;
  final DateTime? completedAtServer;
  final DateTime? startedAtDevice;
  final DateTime? completedAtDevice;
  final DateTime? syncedAt;

  const PatrolSession({
    required this.id,
    required this.dutySessionId,
    required this.guardUserId,
    required this.assignmentId,
    required this.routeId,
    required this.routeVersionSnapshot,
    required this.runNumber,
    required this.sequenceModeSnapshot,
    required this.status,
    this.startedAtServer,
    this.completedAtServer,
    this.startedAtDevice,
    this.completedAtDevice,
    this.syncedAt,
  });

  @override
  List<Object?> get props => [
        id,
        dutySessionId,
        guardUserId,
        assignmentId,
        routeId,
        routeVersionSnapshot,
        runNumber,
        sequenceModeSnapshot,
        status,
        startedAtServer,
        completedAtServer,
        startedAtDevice,
        completedAtDevice,
        syncedAt,
      ];

  PatrolSession copyWith({
    String? id,
    String? dutySessionId,
    String? guardUserId,
    String? assignmentId,
    String? routeId,
    int? routeVersionSnapshot,
    int? runNumber,
    String? sequenceModeSnapshot,
    String? status,
    DateTime? startedAtServer,
    DateTime? completedAtServer,
    DateTime? startedAtDevice,
    DateTime? completedAtDevice,
    DateTime? syncedAt,
  }) {
    return PatrolSession(
      id: id ?? this.id,
      dutySessionId: dutySessionId ?? this.dutySessionId,
      guardUserId: guardUserId ?? this.guardUserId,
      assignmentId: assignmentId ?? this.assignmentId,
      routeId: routeId ?? this.routeId,
      routeVersionSnapshot: routeVersionSnapshot ?? this.routeVersionSnapshot,
      runNumber: runNumber ?? this.runNumber,
      sequenceModeSnapshot: sequenceModeSnapshot ?? this.sequenceModeSnapshot,
      status: status ?? this.status,
      startedAtServer: startedAtServer ?? this.startedAtServer,
      completedAtServer: completedAtServer ?? this.completedAtServer,
      startedAtDevice: startedAtDevice ?? this.startedAtDevice,
      completedAtDevice: completedAtDevice ?? this.completedAtDevice,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}