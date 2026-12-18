/// Per-route round progress derived from local patrol sessions.
class RouteRoundProgress {
  final int completedRounds;
  final bool inProgress;

  const RouteRoundProgress({
    this.completedRounds = 0,
    this.inProgress = false,
  });

  static String key(String assignmentId, String routeId) =>
      '$assignmentId|$routeId';

  RouteRoundProgress addSession({required bool completed, required bool active}) {
    return RouteRoundProgress(
      completedRounds: completedRounds + (completed ? 1 : 0),
      inProgress: inProgress || active,
    );
  }
}
