import 'package:drift/drift.dart';
import '../app_database.dart';

class IncidentPrioritiesDao {
  final AppDatabase _db;

  IncidentPrioritiesDao(this._db);

  Future<void> insertPriority(IncidentPrioritiesCompanion priority) async {
    await _db.into(_db.incidentPriorities).insertOnConflictUpdate(priority);
  }

  Future<IncidentPriority?> getPriority(String id) async {
    return (_db.select(_db.incidentPriorities)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<IncidentPriority>> getAllPriorities() async {
    return (_db.select(_db.incidentPriorities)
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  Future<void> deleteAllPriorities() async {
    await _db.delete(_db.incidentPriorities).go();
  }
}