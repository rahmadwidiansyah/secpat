import '../../patrol/domain/entities/patrol_session.dart';

class PerformanceRecap {
  final int roundsCompleted;
  final int checkpointsScanned;

  /// Completed rounds per day, oldest first, exactly 7 entries ending today.
  final List<int> dailyCounts;

  const PerformanceRecap({
    required this.roundsCompleted,
    required this.checkpointsScanned,
    required this.dailyCounts,
  });
}

/// Local-only recap for the last seven days. It never claims to be complete:
/// unsynced history may be missing, so the UI says so.
PerformanceRecap buildRecap({
  required List<PatrolSession> sessions,
  required Map<String, int> eventsPerSession,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(const Duration(days: 6));
  final daily = List<int>.filled(7, 0);

  var rounds = 0;
  var scanned = 0;

  for (final session in sessions) {
    final completed = session.completedAtDevice ?? session.completedAtServer;
    if (completed == null) continue;
    final local = completed.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    if (day.isBefore(start) || day.isAfter(today)) continue;

    rounds++;
    scanned += eventsPerSession[session.id] ?? 0;
    daily[day.difference(start).inDays]++;
  }

  return PerformanceRecap(
    roundsCompleted: rounds,
    checkpointsScanned: scanned,
    dailyCounts: daily,
  );
}
