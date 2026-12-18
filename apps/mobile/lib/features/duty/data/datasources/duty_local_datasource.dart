import 'package:drift/drift.dart';
import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/duty_sessions_dao.dart';
import 'package:secpat_mobile/core/database/dao/schedules_dao.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_assignment.dart';
import 'package:secpat_mobile/features/duty/domain/entities/duty_session.dart';

abstract class DutyLocalDataSource {
  Future<DutySession?> getActiveDutySession(String guardUserId);
  Future<void> insertDutySession(DutySession session);
  Future<void> updateDutySession(DutySession session);
  Future<DutySession?> getDutySession(String id);
  Stream<DutySession?> watchActiveDutySession(String guardUserId);
  Future<List<DutyAssignment>> getTodaySchedules(String guardUserId);
  Future<DutyAssignment?> getAssignment(String assignmentId);
}

class DutyLocalDataSourceImpl implements DutyLocalDataSource {
  final DutySessionsDao _dao;
  final SchedulesDao _schedulesDao;

  DutyLocalDataSourceImpl(this._dao, this._schedulesDao);

  @override
  Future<DutySession?> getActiveDutySession(String guardUserId) async {
    final dbSession = await _dao.getActiveDutySession(guardUserId);
    if (dbSession == null) return null;
    return _mapToEntity(dbSession);
  }

  @override
  Future<void> insertDutySession(DutySession session) async {
    await _dao.insertDutySession(_mapToCompanion(session));
  }

  @override
  Future<void> updateDutySession(DutySession session) async {
    await _dao.updateDutySession(_mapToCompanion(session));
  }

  @override
  Future<DutySession?> getDutySession(String id) async {
    final dbSession = await _dao.getDutySession(id);
    if (dbSession == null) return null;
    return _mapToEntity(dbSession);
  }

  @override
  Stream<DutySession?> watchActiveDutySession(String guardUserId) {
    return _dao.watchActiveDutySession(guardUserId).map((dbSession) {
      if (dbSession == null) return null;
      return _mapToEntity(dbSession);
    });
  }

  @override
  Future<List<DutyAssignment>> getTodaySchedules(String guardUserId) async {
    final rows = await _schedulesDao.getTodayAssignments(guardUserId);
    return rows.map(_mapToAssignment).toList();
  }

  @override
  Future<DutyAssignment?> getAssignment(String assignmentId) async {
    final row = await _schedulesDao.getAssignmentRow(assignmentId);
    if (row == null) return null;
    return _mapToAssignment(row);
  }

  DutyAssignment _mapToAssignment(ScheduleAssignmentRow row) {
    final routes = [
      for (final routeRow in row.routes)
        AssignmentRoute(
          routeId: routeRow.assignmentRoute.routeId,
          routeName: routeRow.assignmentRoute.routeName,
          expectedPatrolCount:
              routeRow.assignmentRoute.expectedPatrolCount,
          sequenceMode: routeRow.route?.sequenceMode ?? 'fixed',
          routeVersion: routeRow.route?.version ?? 1,
        ),
    ];
    final primary = routes.isEmpty ? null : routes.first;

    return DutyAssignment(
      assignmentId: row.assignment.id,
      scheduleId: row.schedule.id,
      guardUserId: row.assignment.guardUserId,
      routeId: primary?.routeId ?? row.assignment.routeId,
      routeName: primary?.routeName ??
          row.route?.name ??
          row.assignment.routeId,
      shiftName: row.shift?.name ?? row.schedule.shiftId,
      sequenceMode: primary?.sequenceMode ?? row.route?.sequenceMode ?? 'fixed',
      routeVersion: primary?.routeVersion ?? row.route?.version ?? 1,
      dutyDate: row.schedule.dutyDate,
      startsAt: row.schedule.startsAt,
      endsAt: row.schedule.endsAt,
      windowStartAt: row.assignment.windowStartAt,
      windowEndAt: row.assignment.windowEndAt,
      expectedPatrolCount: row.assignment.expectedPatrolCount,
      assignmentStatus: row.assignment.status,
      scheduleStatus: row.schedule.status,
      earlyStartMinutes: row.schedule.earlyStartMinutes,
      lateGraceMinutes: row.schedule.lateGraceMinutes,
      routes: routes,
    );
  }

  DutySession _mapToEntity(db.DutySession dbSession) {
    return DutySession(
      id: dbSession.id,
      assignmentId: dbSession.assignmentId,
      guardUserId: dbSession.guardUserId,
      deviceId: dbSession.deviceId,
      status: dbSession.status,
      checkInServerAt: dbSession.checkInServerAt,
      checkOutServerAt: dbSession.checkOutServerAt,
      checkInDeviceAt: dbSession.checkInDeviceAt,
      checkOutDeviceAt: dbSession.checkOutDeviceAt,
      syncedAt: dbSession.syncedAt,
    );
  }

  db.DutySessionsCompanion _mapToCompanion(DutySession session) {
    return db.DutySessionsCompanion(
      id: Value(session.id),
      assignmentId: Value(session.assignmentId),
      guardUserId: Value(session.guardUserId),
      deviceId: Value(session.deviceId),
      status: Value(session.status),
      checkInServerAt: Value(session.checkInServerAt),
      checkOutServerAt: Value(session.checkOutServerAt),
      checkInDeviceAt: Value(session.checkInDeviceAt),
      checkOutDeviceAt: Value(session.checkOutDeviceAt),
      syncedAt: Value(session.syncedAt),
    );
  }
}