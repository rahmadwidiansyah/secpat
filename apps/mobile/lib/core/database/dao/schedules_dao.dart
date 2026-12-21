import 'package:drift/drift.dart';
import '../app_database.dart';

class SchedulesDao {
  final AppDatabase _db;

  SchedulesDao(this._db);

  Future<void> insertSchedule(SchedulesCompanion schedule) async {
    await _db.into(_db.schedules).insertOnConflictUpdate(schedule);
  }

  Future<Schedule?> getSchedule(String id) async {
    return (_db.select(_db.schedules)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<ScheduleWithAssignment>> getTodaysSchedules(String guardUserId) async {
    final now = DateTime.now().toUtc();
    final today = DateTime(now.year, now.month, now.day).toUtc();

    // Join schedules with assignments for this guard
    final query = _db.select(_db.schedules).join([
      innerJoin(
        _db.assignments,
        _db.assignments.scheduleId.equalsExp(_db.schedules.id),
      ),
    ])..where(_db.schedules.dutyDate.equals(today) &
        _db.assignments.guardUserId.equals(guardUserId) &
        _db.schedules.status.equals('published'));

    final rows = await query.get();
    return rows.map((row) {
      return ScheduleWithAssignment(
        schedule: row.readTable(_db.schedules),
        assignment: row.readTable(_db.assignments),
      );
    }).toList();
  }

  /// Returns today's active assignments for [guardUserId] with the route and
  /// shift attached, ordered by the assignment window.
  Future<List<ScheduleAssignmentRow>> getTodayAssignments(
    String guardUserId, {
    DateTime? now,
  }) async {
    final reference = (now ?? DateTime.now()).toUtc();
    final today = DateTime.utc(reference.year, reference.month, reference.day);
    final tomorrow = today.add(const Duration(days: 1));

    final query = _db.select(_db.assignments).join([
      innerJoin(
        _db.schedules,
        _db.schedules.id.equalsExp(_db.assignments.scheduleId),
      ),
      leftOuterJoin(
        _db.routes,
        _db.routes.id.equalsExp(_db.assignments.routeId),
      ),
      leftOuterJoin(
        _db.shifts,
        _db.shifts.id.equalsExp(_db.schedules.shiftId),
      ),
    ])
      ..where(
        _db.assignments.guardUserId.equals(guardUserId) &
            // Server AssignmentStatus: assigned/accepted (legacy local rows: active).
            _db.assignments.status.isIn(const ['active', 'assigned', 'accepted']) &
            _db.schedules.status.equals('published') &
            _db.schedules.dutyDate.isBiggerOrEqualValue(today) &
            _db.schedules.dutyDate.isSmallerThanValue(tomorrow),
      )
      ..orderBy([OrderingTerm.asc(_db.assignments.windowStartAt)]);

    final rows = await query.get();
    final routes = await _routesFor(
      rows.map((row) => row.readTable(_db.assignments).id),
    );
    return rows
        .map((row) => _mapRow(row, routes[row.readTable(_db.assignments).id]))
        .toList();
  }

  /// Returns every assignment for [guardUserId], whatever the duty date, for
  /// the full schedule & task page. Ordered newest first.
  Future<List<ScheduleAssignmentRow>> getAssignmentsForGuard(
    String guardUserId,
  ) async {
    final query = _db.select(_db.assignments).join([
      innerJoin(
        _db.schedules,
        _db.schedules.id.equalsExp(_db.assignments.scheduleId),
      ),
      leftOuterJoin(
        _db.routes,
        _db.routes.id.equalsExp(_db.assignments.routeId),
      ),
      leftOuterJoin(
        _db.shifts,
        _db.shifts.id.equalsExp(_db.schedules.shiftId),
      ),
    ])
      ..where(_db.assignments.guardUserId.equals(guardUserId))
      ..orderBy([OrderingTerm.desc(_db.assignments.windowStartAt)]);

    final rows = await query.get();
    final routes = await _routesFor(
      rows.map((row) => row.readTable(_db.assignments).id),
    );
    return rows
        .map((row) => _mapRow(row, routes[row.readTable(_db.assignments).id]))
        .toList();
  }

  /// Returns one assignment with its schedule, routes and shift, regardless of
  /// the duty date. Used to validate a check-in against its window.
  Future<ScheduleAssignmentRow?> getAssignmentRow(String assignmentId) async {
    final query = _db.select(_db.assignments).join([
      innerJoin(
        _db.schedules,
        _db.schedules.id.equalsExp(_db.assignments.scheduleId),
      ),
      leftOuterJoin(
        _db.routes,
        _db.routes.id.equalsExp(_db.assignments.routeId),
      ),
      leftOuterJoin(
        _db.shifts,
        _db.shifts.id.equalsExp(_db.schedules.shiftId),
      ),
    ])
      ..where(_db.assignments.id.equals(assignmentId));

    final row = await query.getSingleOrNull();
    if (row == null) return null;
    final routes = await _routesFor([assignmentId]);
    return _mapRow(row, routes[assignmentId]);
  }

  /// Ordered route rows for [assignmentIds], joined with the route master so
  /// sequence mode and version are available.
  Future<Map<String, List<ScheduleRouteRow>>> _routesFor(
    Iterable<String> assignmentIds,
  ) async {
    final ids = assignmentIds.toSet().toList();
    if (ids.isEmpty) return const {};

    final query = _db.select(_db.assignmentRoutes).join([
      leftOuterJoin(
        _db.routes,
        _db.routes.id.equalsExp(_db.assignmentRoutes.routeId),
      ),
    ])
      ..where(_db.assignmentRoutes.assignmentId.isIn(ids))
      ..orderBy([
        OrderingTerm.asc(_db.assignmentRoutes.sortOrder),
        OrderingTerm.asc(_db.assignmentRoutes.routeId),
      ]);

    final grouped = <String, List<ScheduleRouteRow>>{};
    for (final row in await query.get()) {
      final assignmentRoute = row.readTable(_db.assignmentRoutes);
      grouped.putIfAbsent(assignmentRoute.assignmentId, () => []).add(
            ScheduleRouteRow(
              assignmentRoute: assignmentRoute,
              route: row.readTableOrNull(_db.routes),
            ),
          );
    }
    return grouped;
  }

  ScheduleAssignmentRow _mapRow(
    TypedResult row,
    List<ScheduleRouteRow>? routes,
  ) {
    return ScheduleAssignmentRow(
      schedule: row.readTable(_db.schedules),
      assignment: row.readTable(_db.assignments),
      route: row.readTableOrNull(_db.routes),
      shift: row.readTableOrNull(_db.shifts),
      routes: routes ?? const [],
    );
  }
}

class ScheduleRouteRow {
  final AssignmentRoute assignmentRoute;
  final Route? route;

  ScheduleRouteRow({required this.assignmentRoute, this.route});
}

class ScheduleAssignmentRow {
  final Schedule schedule;
  final Assignment assignment;
  final Route? route;
  final Shift? shift;
  final List<ScheduleRouteRow> routes;

  ScheduleAssignmentRow({
    required this.schedule,
    required this.assignment,
    this.route,
    this.shift,
    this.routes = const [],
  });
}

class ScheduleWithAssignment {
  final Schedule schedule;
  final Assignment assignment;

  ScheduleWithAssignment({required this.schedule, required this.assignment});
}

class AssignmentsDao {
  final AppDatabase _db;

  AssignmentsDao(this._db);

  Future<void> insertAssignment(AssignmentsCompanion assignment) async {
    await _db.into(_db.assignments).insertOnConflictUpdate(assignment);
  }

  Future<Assignment?> getAssignment(String id) async {
    return (_db.select(_db.assignments)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Assignment>> getAssignmentsByGuard(String guardUserId) async {
    return (_db.select(_db.assignments)
          ..where((t) => t.guardUserId.equals(guardUserId))
          ..orderBy([(t) => OrderingTerm.desc(t.windowStartAt)]))
        .get();
  }

  Future<Assignment?> getActiveAssignmentForSchedule(String scheduleId, String guardUserId) async {
    return (_db.select(_db.assignments)
          ..where((t) => t.scheduleId.equals(scheduleId) &
              t.guardUserId.equals(guardUserId) &
              t.status.equals('active')))
        .getSingleOrNull();
  }

  /// The server refused a new duty because this assignment already has a
  /// finished one; keep the local copy in the same terminal state.
  Future<void> markCompleted(String id) async {
    await (_db.update(_db.assignments)..where((t) => t.id.equals(id))).write(
      const AssignmentsCompanion(status: Value('completed')),
    );
  }
}
