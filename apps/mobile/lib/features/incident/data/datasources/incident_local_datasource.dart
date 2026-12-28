import 'package:drift/drift.dart';
import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/incidents_dao.dart';
import 'package:secpat_mobile/core/database/dao/incident_priorities_dao.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';

abstract class IncidentLocalDataSource {
  Future<void> insertIncident(Incident incident);
  Future<void> updateIncident(Incident incident);
  Future<Incident?> getIncident(String id);
  Future<List<Incident>> getIncidentsByUser(String userId);
  Future<List<Incident>> getOpenIncidentsForPriority(String priorityId);
  Future<List<Incident>> getOpenIncidents();
  Future<List<IncidentPriority>> getPriorities();
  Future<void> insertPriority(IncidentPriority priority);
  Future<void> updateAcknowledgement(
    String incidentId, {
    required String state,
    bool? canAcknowledge,
    DateTime? acknowledgedAtDevice,
    String? error,
  });
}

class IncidentLocalDataSourceImpl implements IncidentLocalDataSource {
  final IncidentsDao _incidentsDao;
  final IncidentPrioritiesDao _prioritiesDao;

  IncidentLocalDataSourceImpl(this._incidentsDao, this._prioritiesDao);

  @override
  Future<void> insertIncident(Incident incident) async {
    await _incidentsDao.insertIncident(_mapIncidentToCompanion(incident));
  }

  @override
  Future<void> updateIncident(Incident incident) async {
    await _incidentsDao.updateIncident(_mapIncidentToCompanion(incident));
  }

  @override
  Future<Incident?> getIncident(String id) async {
    final dbIncident = await _incidentsDao.getIncident(id);
    return dbIncident != null ? _mapIncidentToEntity(dbIncident) : null;
  }

  @override
  Future<List<Incident>> getIncidentsByUser(String userId) async {
    final dbIncidents = await _incidentsDao.getIncidentsByReporter(userId);
    return dbIncidents.map(_mapIncidentToEntity).toList();
  }

  @override
  Future<List<Incident>> getOpenIncidentsForPriority(String priorityId) async {
    final dbIncidents = await _incidentsDao.getOpenIncidentsForPriority(
      priorityId,
    );
    return dbIncidents.map(_mapIncidentToEntity).toList();
  }

  @override
  Future<List<Incident>> getOpenIncidents() async {
    final dbIncidents = await _incidentsDao.getOpenIncidents();
    return dbIncidents.map(_mapIncidentToEntity).toList();
  }

  @override
  Future<List<IncidentPriority>> getPriorities() async {
    final dbPriorities = await _prioritiesDao.getAllPriorities();
    return dbPriorities.map(_mapPriorityToEntity).toList();
  }

  @override
  Future<void> insertPriority(IncidentPriority priority) async {
    await _prioritiesDao.insertPriority(_mapPriorityToCompanion(priority));
  }

  @override
  Future<void> updateAcknowledgement(
    String incidentId, {
    required String state,
    bool? canAcknowledge,
    DateTime? acknowledgedAtDevice,
    String? error,
  }) async {
    await _incidentsDao.updateIncident(
      db.IncidentsCompanion(
        id: Value(incidentId),
        acknowledgementState: Value(state),
        canAcknowledge: canAcknowledge == null
            ? const Value.absent()
            : Value(canAcknowledge),
        acknowledgedAtDevice: Value(acknowledgedAtDevice),
        acknowledgementError: Value(error),
      ),
    );
  }

  db.IncidentsCompanion _mapIncidentToCompanion(Incident incident) {
    return db.IncidentsCompanion(
      id: Value(incident.id),
      reportNumber: Value(incident.reportNumber),
      title: Value(incident.title),
      description: Value(incident.description),
      status: Value(incident.status),
      priorityId: Value(incident.priorityId),
      categoryId: Value(incident.categoryId),
      reporterUserId: Value(incident.reporterUserId),
      reporterName: Value(incident.reporterName),
      dutySessionId: Value(incident.dutySessionId),
      patrolSessionId: Value(incident.patrolSessionId),
      checkpointId: Value(incident.checkpointId),
      buildingId: Value(incident.buildingId),
      zoneId: Value(incident.zoneId),
      roomId: Value(incident.roomId),
      occurredAtDevice: Value(incident.occurredAtDevice),
      reportedAtDevice: Value(incident.reportedAtDevice),
      receivedAtServer: Value(incident.receivedAtServer),
      latitude: Value(incident.latitude),
      longitude: Value(incident.longitude),
      gpsAccuracyM: Value(incident.gpsAccuracyM),
      resolvedAt: Value(incident.resolvedAt),
      closedAt: Value(incident.closedAt),
      acknowledgementState: Value(incident.acknowledgementState),
      canAcknowledge: Value(incident.canAcknowledge),
      acknowledgedAtDevice: Value(incident.acknowledgedAtDevice),
      acknowledgementError: Value(incident.acknowledgementError),
    );
  }

  db.IncidentPrioritiesCompanion _mapPriorityToCompanion(
    IncidentPriority priority,
  ) {
    return db.IncidentPrioritiesCompanion(
      id: Value(priority.id),
      code: Value(priority.code),
      name: Value(priority.name),
      color: Value(priority.color),
      sortOrder: Value(priority.sortOrder),
      createdAt: Value(priority.createdAt),
    );
  }

  IncidentPriority _mapPriorityToEntity(db.IncidentPriority dbPriority) {
    return IncidentPriority(
      id: dbPriority.id,
      code: dbPriority.code,
      name: dbPriority.name,
      color: dbPriority.color,
      sortOrder: dbPriority.sortOrder,
      createdAt: dbPriority.createdAt ?? DateTime.now().toUtc(),
    );
  }

  Incident _mapIncidentToEntity(db.Incident dbIncident) {
    return Incident(
      id: dbIncident.id,
      reportNumber: dbIncident.reportNumber,
      title: dbIncident.title,
      description: dbIncident.description,
      status: dbIncident.status,
      priorityId: dbIncident.priorityId,
      categoryId: dbIncident.categoryId,
      reporterUserId: dbIncident.reporterUserId,
      reporterName: dbIncident.reporterName,
      dutySessionId: dbIncident.dutySessionId,
      patrolSessionId: dbIncident.patrolSessionId,
      checkpointId: dbIncident.checkpointId,
      buildingId: dbIncident.buildingId,
      zoneId: dbIncident.zoneId,
      roomId: dbIncident.roomId,
      occurredAtDevice: dbIncident.occurredAtDevice,
      reportedAtDevice: dbIncident.reportedAtDevice,
      receivedAtServer: dbIncident.receivedAtServer,
      latitude: dbIncident.latitude,
      longitude: dbIncident.longitude,
      gpsAccuracyM: dbIncident.gpsAccuracyM,
      resolvedAt: dbIncident.resolvedAt,
      closedAt: dbIncident.closedAt,
      acknowledgementState: dbIncident.acknowledgementState,
      canAcknowledge: dbIncident.canAcknowledge,
      acknowledgedAtDevice: dbIncident.acknowledgedAtDevice,
      acknowledgementError: dbIncident.acknowledgementError,
      idempotencyKey: '', // Will be filled from outbox when needed
    );
  }
}
