import 'package:drift/drift.dart';
import '../../../features/incident/domain/incident_status.dart';
import '../app_database.dart';

class IncidentsDao {
  final AppDatabase _db;

  IncidentsDao(this._db);

  Future<void> insertIncident(IncidentsCompanion incident) async {
    await _db.into(_db.incidents).insert(incident);
  }

  Future<Incident?> getIncident(String id) async {
    return (_db.select(_db.incidents)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Incident>> getIncidentsByReporter(String reporterUserId) async {
    return (_db.select(_db.incidents)
          ..where((t) => t.reporterUserId.equals(reporterUserId))
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAtServer)]))
        .get();
  }

  Future<List<Incident>> getUnsyncedIncidents() async {
    return (_db.select(_db.incidents)
          ..where((t) => t.receivedAtServer.isNull()))
        .get();
  }

  Future<void> markSynced(String id, DateTime receivedAtServer) async {
    await (_db.update(_db.incidents)..where((t) => t.id.equals(id))).write(
      IncidentsCompanion(
        receivedAtServer: Value(receivedAtServer),
      ),
    );
  }

  Future<void> updateIncident(IncidentsCompanion incident) async {
    await (_db.update(_db.incidents)..where((t) => t.id.equals(incident.id.value))).write(incident);
  }

  Future<List<Incident>> getOpenIncidentsForPriority(String priorityId) async {
    return (_db.select(_db.incidents)
          ..where((t) =>
              t.priorityId.equals(priorityId) & t.status.isIn(IncidentStatus.openWireValues))
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAtServer)]))
        .get();
  }

  Future<List<Incident>> getOpenIncidents() async {
    return (_db.select(_db.incidents)
          ..where((t) => t.status.isIn(IncidentStatus.openWireValues))
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAtServer)]))
        .get();
  }
}