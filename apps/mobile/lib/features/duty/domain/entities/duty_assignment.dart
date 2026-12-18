import 'package:equatable/equatable.dart';

/// One route assigned to a duty assignment, with its own round target.
class AssignmentRoute extends Equatable {
  final String routeId;
  final String routeName;
  final int expectedPatrolCount;
  final String sequenceMode;
  final int routeVersion;

  const AssignmentRoute({
    required this.routeId,
    required this.routeName,
    required this.expectedPatrolCount,
    this.sequenceMode = 'fixed',
    this.routeVersion = 1,
  });

  @override
  List<Object?> get props => [
        routeId,
        routeName,
        expectedPatrolCount,
        sequenceMode,
        routeVersion,
      ];
}

/// A scheduled assignment for the signed-in guard, joined with its schedule,
/// routes and shift so the duty home screen can render it without extra reads.
class DutyAssignment extends Equatable {
  final String assignmentId;
  final String scheduleId;
  final String guardUserId;

  /// Primary route kept for older screens; [routes] is the real list.
  final String routeId;
  final String routeName;
  final String shiftName;
  final String sequenceMode;
  final int routeVersion;
  final DateTime dutyDate;
  final DateTime startsAt;
  final DateTime endsAt;
  final DateTime windowStartAt;
  final DateTime windowEndAt;
  final int expectedPatrolCount;
  final String assignmentStatus;
  final String scheduleStatus;
  final int earlyStartMinutes;
  final int lateGraceMinutes;

  /// Routes and per-route targets from `assignment_routes`. Older cached
  /// payloads may be empty, so [effectiveRoutes] falls back to the primary
  /// route fields.
  final List<AssignmentRoute> routes;

  const DutyAssignment({
    required this.assignmentId,
    required this.scheduleId,
    required this.guardUserId,
    required this.routeId,
    required this.routeName,
    required this.shiftName,
    required this.sequenceMode,
    required this.routeVersion,
    required this.dutyDate,
    required this.startsAt,
    required this.endsAt,
    required this.windowStartAt,
    required this.windowEndAt,
    required this.expectedPatrolCount,
    required this.assignmentStatus,
    required this.scheduleStatus,
    required this.earlyStartMinutes,
    required this.lateGraceMinutes,
    this.routes = const [],
  });

  DateTime get checkInOpensAt =>
      windowStartAt.subtract(Duration(minutes: earlyStartMinutes));

  DateTime get checkInClosesAt =>
      windowEndAt.add(Duration(minutes: lateGraceMinutes));

  /// The server uses `assigned`/`accepted` (AssignmentStatus enum); older
  /// local rows may still store `active`.
  bool get isActive =>
      assignmentStatus == 'active' ||
      assignmentStatus == 'assigned' ||
      assignmentStatus == 'accepted';

  List<AssignmentRoute> get effectiveRoutes {
    if (routes.isNotEmpty) return routes;
    if (routeId.isEmpty) return const [];
    return [
      AssignmentRoute(
        routeId: routeId,
        routeName: routeName,
        expectedPatrolCount: expectedPatrolCount,
        sequenceMode: sequenceMode,
        routeVersion: routeVersion,
      ),
    ];
  }

  String get routeLabel =>
      effectiveRoutes.map((route) => route.routeName).join(', ');

  int get totalExpectedPatrolCount => effectiveRoutes.fold(
        0,
        (total, route) => total + route.expectedPatrolCount,
      );

  bool canCheckInAt(DateTime at) {
    final utc = at.toUtc();
    return !utc.isBefore(checkInOpensAt) && !utc.isAfter(checkInClosesAt);
  }

  @override
  List<Object?> get props => [
        assignmentId,
        scheduleId,
        guardUserId,
        routeId,
        routeName,
        shiftName,
        sequenceMode,
        routeVersion,
        dutyDate,
        startsAt,
        endsAt,
        windowStartAt,
        windowEndAt,
        expectedPatrolCount,
        assignmentStatus,
        scheduleStatus,
        earlyStartMinutes,
        lateGraceMinutes,
        routes,
      ];
}
