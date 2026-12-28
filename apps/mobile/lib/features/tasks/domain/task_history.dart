/// Plain data for the full "Jadwal & Tugas" page and the round detail, so the
/// screens stay free of database dependencies and can be tested with fakes.
library;

/// One route inside a schedule entry, with its own target and progress.
class ScheduleRouteTask {
  const ScheduleRouteTask({
    required this.routeId,
    required this.routeName,
    required this.expectedRounds,
    required this.completedRounds,
  });

  final String routeId;
  final String routeName;
  final int expectedRounds;
  final int completedRounds;

  bool get targetReached =>
      expectedRounds > 0 && completedRounds >= expectedRounds;
}

/// One schedule assignment in the full task list.
class ScheduleTaskEntry {
  const ScheduleTaskEntry({
    required this.assignmentId,
    required this.routeName,
    required this.shiftName,
    required this.windowStartAt,
    required this.windowEndAt,
    required this.status,
    required this.expectedRounds,
    required this.completedRounds,
    this.routes = const [],
  });

  final String assignmentId;
  final String routeName;
  final String shiftName;
  final DateTime windowStartAt;
  final DateTime windowEndAt;

  /// Server assignment status: assigned, accepted, cancelled, completed.
  final String status;
  final int expectedRounds;
  final int completedRounds;

  /// Per-route targets; empty for older cached rows.
  final List<ScheduleRouteTask> routes;

  bool get targetReached =>
      expectedRounds > 0 && completedRounds >= expectedRounds;
}

/// Label for [ScheduleTaskEntry.status] combined with its window, never a raw
/// enum value.
String scheduleTaskStatusLabel(ScheduleTaskEntry entry, DateTime now) {
  if (entry.status == 'completed') return 'Selesai';
  if (entry.status == 'cancelled') return 'Dibatalkan';
  if (entry.targetReached) return 'Selesai';
  if (now.isAfter(entry.windowEndAt)) {
    return entry.completedRounds == 0 ? 'Tidak dikerjakan' : 'Terlewat';
  }
  if (now.isBefore(entry.windowStartAt)) return 'Akan datang';
  return 'Aktif';
}

/// One finished (or running) patrol round in the history list.
class RoundHistoryEntry {
  const RoundHistoryEntry({
    required this.sessionId,
    required this.routeName,
    required this.startedAt,
    required this.completedAt,
    required this.status,
    required this.checkpointCount,
    required this.photoCount,
  });

  final String sessionId;
  final String routeName;
  final DateTime? startedAt;
  final DateTime? completedAt;

  /// Local patrol session status: active or completed.
  final String status;
  final int checkpointCount;
  final int photoCount;

  bool get isFinished => status == 'completed';
}

String roundHistoryStatusLabel(RoundHistoryEntry entry) =>
    entry.isFinished ? 'Selesai' : 'Berjalan';

/// One checkpoint event inside a round detail, with its evidence.
class RoundCheckpointEntry {
  const RoundCheckpointEntry({
    required this.checkpointName,
    required this.checkpointCode,
    required this.occurredAt,
    this.photoPath,
    this.selfiePath,
  });

  final String checkpointName;
  final String checkpointCode;
  final DateTime occurredAt;
  final String? photoPath;
  final String? selfiePath;
}
