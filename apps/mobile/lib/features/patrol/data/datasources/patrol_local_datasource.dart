import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/patrol_events_dao.dart';
import 'package:secpat_mobile/core/database/dao/patrol_findings_dao.dart';
import 'package:secpat_mobile/core/database/dao/patrol_sessions_dao.dart';
import 'package:secpat_mobile/core/database/dao/checkpoints_dao.dart';
import 'package:secpat_mobile/core/database/dao/routes_dao.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart' as domain_patrol;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_finding.dart';

abstract class PatrolLocalDataSource {
  // Patrol Session
  Future<PatrolSession?> getActivePatrolSession(String guardUserId);
  Future<PatrolSession?> getActivePatrolSessionForDuty(String dutySessionId);
  Future<void> insertPatrolSession(PatrolSession session);
  Future<void> updatePatrolSession(PatrolSession session);
  Future<void> completeActivePatrolSessionsForDuty(
    String dutySessionId,
    DateTime completedTime,
  );
  Future<PatrolSession?> getPatrolSession(String id);
  Future<int> countPatrolSessionsForDutyRoute(
    String dutySessionId,
    String routeId,
  );
  Stream<PatrolSession?> watchActivePatrolSession(String guardUserId);

  // Patrol Events
  Future<void> insertPatrolEvent(domain_patrol.PatrolEvent event);
  Future<List<domain_patrol.PatrolEvent>> getPatrolEvents(String patrolSessionId);
  Future<domain_patrol.PatrolEvent?> getPatrolEvent(String id);

  // Patrol Findings
  Future<void> insertFinding(PatrolFinding finding);
  Future<List<PatrolFinding>> getFindings(String patrolSessionId);

  // Checkpoints
  Future<Checkpoint?> getCheckpoint(String id);
  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId);
  Future<void> insertCheckpoint(Checkpoint checkpoint);
  Future<void> updateCheckpoint(Checkpoint checkpoint);

  // Routes
  Future<Route?> getRoute(String id);
  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId);
  Future<List<ChecklistItem>> getChecklistItems(String checkpointId);
  Future<void> insertRoute(Route route);
  Future<void> insertRouteCheckpoints(List<RouteCheckpoint> checkpoints);
}

class PatrolLocalDataSourceImpl implements PatrolLocalDataSource {
  final PatrolSessionsDao _patrolSessionsDao;
  final PatrolEventsDao _patrolEventsDao;
  final CheckpointsDao _checkpointsDao;
  final RoutesDao _routesDao;
  final RouteCheckpointsDao _routeCheckpointsDao;
  final PatrolFindingsDao? _patrolFindingsDao;

  PatrolLocalDataSourceImpl(
    this._patrolSessionsDao,
    this._patrolEventsDao,
    this._checkpointsDao,
    this._routesDao,
    this._routeCheckpointsDao, {
    PatrolFindingsDao? patrolFindingsDao,
  }) : _patrolFindingsDao = patrolFindingsDao;

  @override
  Future<PatrolSession?> getActivePatrolSession(String guardUserId) async {
    final dbSession = await _patrolSessionsDao.getActivePatrolSession(guardUserId);
    if (dbSession == null) return null;
    return _mapPatrolSessionToEntity(dbSession);
  }

  @override
  Future<PatrolSession?> getActivePatrolSessionForDuty(String dutySessionId) async {
    final dbSession = await _patrolSessionsDao.getActivePatrolSessionForDuty(dutySessionId);
    if (dbSession == null) return null;
    return _mapPatrolSessionToEntity(dbSession);
  }

  @override
  Future<void> insertPatrolSession(PatrolSession session) async {
    await _patrolSessionsDao.insertPatrolSession(_mapPatrolSessionToCompanion(session));
  }

  @override
  Future<void> updatePatrolSession(PatrolSession session) async {
    await _patrolSessionsDao.updatePatrolSession(_mapPatrolSessionToCompanion(session));
  }

  @override
  Future<void> completeActivePatrolSessionsForDuty(
    String dutySessionId,
    DateTime completedTime,
  ) async {
    await _patrolSessionsDao
        .completeActivePatrolSessionsForDuty(dutySessionId, completedTime);
  }

  @override
  Future<PatrolSession?> getPatrolSession(String id) async {
    final dbSession = await _patrolSessionsDao.getPatrolSession(id);
    if (dbSession == null) return null;
    return _mapPatrolSessionToEntity(dbSession);
  }

  @override
  Future<int> countPatrolSessionsForDutyRoute(
    String dutySessionId,
    String routeId,
  ) {
    return _patrolSessionsDao.countPatrolSessionsForDutyRoute(
      dutySessionId,
      routeId,
    );
  }

  @override
  Stream<PatrolSession?> watchActivePatrolSession(String guardUserId) {
    return _patrolSessionsDao.watchActivePatrolSession(guardUserId)
        .map((dbSession) => dbSession != null ? _mapPatrolSessionToEntity(dbSession) : null);
  }

  @override
  Future<void> insertPatrolEvent(domain_patrol.PatrolEvent event) async {
    await _patrolEventsDao.insertPatrolEvent(_mapPatrolEventToCompanion(event));
  }

  @override
  Future<List<domain_patrol.PatrolEvent>> getPatrolEvents(String patrolSessionId) async {
    final dbEvents = await _patrolEventsDao.getPatrolEventsBySession(patrolSessionId);
    return dbEvents.map(_mapPatrolEventToEntity).toList();
  }

  @override
  Future<domain_patrol.PatrolEvent?> getPatrolEvent(String id) async {
    final dbEvent = await _patrolEventsDao.getPatrolEvent(id);
    if (dbEvent == null) return null;
    return _mapPatrolEventToEntity(dbEvent);
  }

  @override
  Future<void> insertFinding(PatrolFinding finding) async {
    final dao = _patrolFindingsDao;
    if (dao == null) throw StateError('PatrolFindingsDao is not configured');
    await dao.insertFinding(db.PatrolFindingsCompanion.insert(
      id: finding.id,
      patrolSessionId: finding.patrolSessionId,
      checkpointId: Value(finding.checkpointId),
      source: finding.source,
      note: finding.note,
      urgency: finding.urgency,
      handlingStatus: finding.handlingStatus,
      resolutionNote: Value(finding.resolutionNote),
      resolvedAt: Value(finding.resolvedAt),
      serverFindingId: Value(finding.serverFindingId),
      syncStatus: Value(finding.syncStatus),
      occurredAtDevice: finding.occurredAtDevice,
      createdAt: DateTime.now(),
    ));
  }

  @override
  Future<List<PatrolFinding>> getFindings(String patrolSessionId) async {
    final dao = _patrolFindingsDao;
    if (dao == null) throw StateError('PatrolFindingsDao is not configured');
    final rows = await dao.getFindingsBySession(patrolSessionId);
    return rows.map(_mapFindingToEntity).toList();
  }

  PatrolFinding _mapFindingToEntity(db.PatrolFinding row) {
    return PatrolFinding(
      id: row.id,
      patrolSessionId: row.patrolSessionId,
      checkpointId: row.checkpointId,
      source: row.source,
      note: row.note,
      urgency: row.urgency,
      handlingStatus: row.handlingStatus,
      resolutionNote: row.resolutionNote,
      resolvedAt: row.resolvedAt,
      serverFindingId: row.serverFindingId,
      syncStatus: row.syncStatus,
      occurredAtDevice: row.occurredAtDevice,
    );
  }

  @override
  Future<Checkpoint?> getCheckpoint(String id) async {
    final dbCheckpoint = await _checkpointsDao.getCheckpoint(id);
    if (dbCheckpoint == null) return null;
    return _mapCheckpointToEntity(dbCheckpoint);
  }

  @override
  Future<List<Checkpoint>> getCheckpointsByRoute(String routeId) async {
    final dbCheckpoints = await _checkpointsDao.getCheckpointsByRoute(routeId);
    return dbCheckpoints.map(_mapCheckpointToEntity).toList();
  }

  @override
  Future<void> insertCheckpoint(Checkpoint checkpoint) async {
    await _checkpointsDao.insertCheckpoint(_mapCheckpointToCompanion(checkpoint));
  }

  @override
  Future<void> updateCheckpoint(Checkpoint checkpoint) async {
    await _checkpointsDao.updateCheckpoint(_mapCheckpointToCompanion(checkpoint));
  }

  @override
  Future<Route?> getRoute(String id) async {
    final dbRoute = await _routesDao.getRoute(id);
    if (dbRoute == null) return null;
    return _mapRouteToEntity(dbRoute);
  }

  @override
  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId) async {
    final dbRouteCheckpoints = await _routeCheckpointsDao.getRouteCheckpoints(routeId);
    final result = <RouteCheckpoint>[];
    for (final dbRouteCheckpoint in dbRouteCheckpoints) {
      final checkpoint = await _checkpointsDao.getCheckpoint(dbRouteCheckpoint.checkpointId);
      result.add(_mapRouteCheckpointToEntity(
        dbRouteCheckpoint,
        checkpointCode: checkpoint?.code,
        checkpointName: checkpoint?.name,
      ));
    }
    return result;
  }

  @override
  Future<List<ChecklistItem>> getChecklistItems(String checkpointId) async {
    final rows = await _checkpointsDao.getChecklistItems(checkpointId);
    return rows
        .map((row) => ChecklistItem(
              id: row.id,
              checkpointId: row.checkpointId,
              itemKey: row.itemKey,
              label: row.label,
              description: row.description,
              isRequired: row.isRequired,
              sortOrder: row.sortOrder,
            ))
        .toList();
  }

  @override
  Future<void> insertRoute(Route route) async {
    await _routesDao.insertRoute(_mapRouteToCompanion(route));
  }

  @override
  Future<void> insertRouteCheckpoints(List<RouteCheckpoint> checkpoints) async {
    for (final cp in checkpoints) {
      await _routeCheckpointsDao.insertRouteCheckpoint(_mapRouteCheckpointToCompanion(cp));
    }
  }

  // Mapping methods
  PatrolSession _mapPatrolSessionToEntity(db.PatrolSession dbSession) {
    return PatrolSession(
      id: dbSession.id,
      dutySessionId: dbSession.dutySessionId,
      guardUserId: dbSession.guardUserId,
      assignmentId: dbSession.assignmentId,
      routeId: dbSession.routeId,
      routeVersionSnapshot: dbSession.routeVersionSnapshot,
      runNumber: dbSession.runNumber,
      sequenceModeSnapshot: dbSession.sequenceModeSnapshot,
      status: dbSession.status,
      startedAtServer: dbSession.startedAtServer,
      completedAtServer: dbSession.completedAtServer,
      startedAtDevice: dbSession.startedAtDevice,
      completedAtDevice: dbSession.completedAtDevice,
      syncedAt: dbSession.syncedAt,
    );
  }

  db.PatrolSessionsCompanion _mapPatrolSessionToCompanion(PatrolSession session) {
    return db.PatrolSessionsCompanion(
      id: Value(session.id),
      dutySessionId: Value(session.dutySessionId),
      guardUserId: Value(session.guardUserId),
      assignmentId: Value(session.assignmentId),
      routeId: Value(session.routeId),
      routeVersionSnapshot: Value(session.routeVersionSnapshot),
      runNumber: Value(session.runNumber),
      sequenceModeSnapshot: Value(session.sequenceModeSnapshot),
      status: Value(session.status),
      startedAtServer: Value(session.startedAtServer),
      completedAtServer: Value(session.completedAtServer),
      startedAtDevice: Value(session.startedAtDevice),
      completedAtDevice: Value(session.completedAtDevice),
      syncedAt: Value(session.syncedAt),
    );
  }

  domain_patrol.PatrolEvent _mapPatrolEventToEntity(db.PatrolEvent dbEvent) {
    return domain_patrol.PatrolEvent(
      id: dbEvent.id,
      patrolSessionId: dbEvent.patrolSessionId,
      checkpointId: dbEvent.checkpointId,
      guardUserId: '', // Not stored in DB, would come from patrol session
      sequenceNumber: dbEvent.sequenceOrder,
      scannedAtDevice: dbEvent.occurredAtDevice,
      scannedAtServer: dbEvent.occurredAtServer,
      photoRequired: dbEvent.photoPath != null || dbEvent.selfiePath != null,
      photoPath: dbEvent.photoPath,
      photoSha256: dbEvent.photoSha256,
      selfiePath: dbEvent.selfiePath,
      selfieSha256: dbEvent.selfieSha256,
      photoMediaAssetId: dbEvent.photoSha256 ?? dbEvent.selfieSha256,
      qrSignature: null, // Not stored in DB
      qrPublicKeyUsed: null, // Not stored in DB
      gpsLatitude: dbEvent.latitude,
      gpsLongitude: dbEvent.longitude,
      gpsAccuracyM: dbEvent.gpsAccuracyM,
      status: dbEvent.eventType,
      idempotencyKey: dbEvent.idempotencyKey,
    );
  }

  db.PatrolEventsCompanion _mapPatrolEventToCompanion(domain_patrol.PatrolEvent event) {
    return db.PatrolEventsCompanion(
      id: Value(event.id),
      patrolSessionId: Value(event.patrolSessionId),
      checkpointId: Value(event.checkpointId),
      eventType: Value(event.status),
      sequenceOrder: Value(event.sequenceNumber),
      latitude: Value(event.gpsLatitude),
      longitude: Value(event.gpsLongitude),
      gpsAccuracyM: Value(event.gpsAccuracyM),
      photoPath: Value(event.photoPath),
      photoSha256: Value(event.photoSha256),
      selfiePath: Value(event.selfiePath),
      selfieSha256: Value(event.selfieSha256),
      faceResult: Value(null),
      faceLiveness: Value(null),
      faceModelVersion: Value(null),
      occurredAtDevice: Value(event.scannedAtDevice),
      occurredAtServer: Value(event.scannedAtServer),
      syncedAt: Value(null),
      idempotencyKey: Value(event.idempotencyKey),
    );
  }

  Checkpoint _mapCheckpointToEntity(db.Checkpoint dbCheckpoint) {
    return Checkpoint(
      id: dbCheckpoint.id,
      zoneId: dbCheckpoint.zoneId,
      code: dbCheckpoint.code,
      name: dbCheckpoint.name,
      requiresPhoto: dbCheckpoint.requiresPhoto,
      latitude: dbCheckpoint.latitude,
      longitude: dbCheckpoint.longitude,
      gpsRadiusM: dbCheckpoint.gpsRadiusM,
      isActive: dbCheckpoint.isActive,
      qrPublicKey: dbCheckpoint.qrPublicKey,
      qrKeyVersion: dbCheckpoint.qrKeyVersion,
      qrValidityDays: dbCheckpoint.qrValidityDays,
      qrGraceDays: dbCheckpoint.qrGraceDays,
    );
  }

  db.CheckpointsCompanion _mapCheckpointToCompanion(Checkpoint checkpoint) {
    return db.CheckpointsCompanion(
      id: Value(checkpoint.id),
      zoneId: Value(checkpoint.zoneId),
      code: Value(checkpoint.code),
      name: Value(checkpoint.name),
      requiresPhoto: Value(checkpoint.requiresPhoto),
      latitude: Value(checkpoint.latitude),
      longitude: Value(checkpoint.longitude),
      gpsRadiusM: Value(checkpoint.gpsRadiusM),
      isActive: Value(checkpoint.isActive),
      qrPublicKey: Value(checkpoint.qrPublicKey),
      qrKeyVersion: Value(checkpoint.qrKeyVersion),
      qrValidityDays: Value(checkpoint.qrValidityDays),
      qrGraceDays: Value(checkpoint.qrGraceDays),
    );
  }

  Route _mapRouteToEntity(db.Route dbRoute) {
    return Route(
      id: dbRoute.id,
      code: dbRoute.code,
      name: dbRoute.name,
      sequenceMode: dbRoute.sequenceMode,
      selfieMin: dbRoute.selfieMin,
      selfieMax: dbRoute.selfieMax,
      selfieChallengeCheckpointIds:
          (jsonDecode(dbRoute.selfieChallenges) as List<dynamic>).cast<String>(),
      version: dbRoute.version,
      createdByUserId: dbRoute.createdByUserId,
    );
  }

  db.RoutesCompanion _mapRouteToCompanion(Route route) {
    return db.RoutesCompanion(
      id: Value(route.id),
      code: Value(route.code),
      name: Value(route.name),
      sequenceMode: Value(route.sequenceMode),
      selfieMin: Value(route.selfieMin),
      selfieMax: Value(route.selfieMax),
      selfieChallenges: Value(jsonEncode(route.selfieChallengeCheckpointIds)),
      version: Value(route.version),
      createdByUserId: Value(route.createdByUserId),
    );
  }

  RouteCheckpoint _mapRouteCheckpointToEntity(
    db.RouteCheckpoint dbRouteCheckpoint, {
    String? checkpointCode,
    String? checkpointName,
  }) {
    return RouteCheckpoint(
      id: dbRouteCheckpoint.id,
      routeId: dbRouteCheckpoint.routeId,
      checkpointId: dbRouteCheckpoint.checkpointId,
      sequenceOrder: dbRouteCheckpoint.sequenceOrder,
      isRequired: dbRouteCheckpoint.isRequired,
      photoRequired: dbRouteCheckpoint.photoRequired,
      checkpointCode: checkpointCode,
      checkpointName: checkpointName,
    );
  }

  db.RouteCheckpointsCompanion _mapRouteCheckpointToCompanion(RouteCheckpoint checkpoint) {
    return db.RouteCheckpointsCompanion(
      id: Value(checkpoint.id),
      routeId: Value(checkpoint.routeId),
      checkpointId: Value(checkpoint.checkpointId),
      sequenceOrder: Value(checkpoint.sequenceOrder),
      isRequired: Value(checkpoint.isRequired),
      photoRequired: Value(checkpoint.photoRequired),
    );
  }
}