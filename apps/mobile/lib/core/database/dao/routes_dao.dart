import 'package:drift/drift.dart';
import '../app_database.dart';

class RoutesDao {
  final AppDatabase _db;

  RoutesDao(this._db);

  Future<void> insertRoute(RoutesCompanion route) async {
    await _db.into(_db.routes).insertOnConflictUpdate(route);
  }

  Future<Route?> getRoute(String id) async {
    return (_db.select(_db.routes)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Route>> getAllRoutes() async {
    return (_db.select(_db.routes)..orderBy([(t) => OrderingTerm.asc(t.code)])).get();
  }
}

class RouteCheckpointsDao {
  final AppDatabase _db;

  RouteCheckpointsDao(this._db);

  Future<void> insertRouteCheckpoint(RouteCheckpointsCompanion rc) async {
    await _db.into(_db.routeCheckpoints).insertOnConflictUpdate(rc);
  }

  Future<List<RouteCheckpoint>> getRouteCheckpoints(String routeId) async {
    return (_db.select(_db.routeCheckpoints)
          ..where((t) => t.routeId.equals(routeId))
          ..orderBy([(t) => OrderingTerm.asc(t.sequenceOrder)]))
        .get();
  }

  Future<RouteCheckpoint?> getRouteCheckpoint(String routeId, String checkpointId) async {
    return (_db.select(_db.routeCheckpoints)
          ..where((t) => t.routeId.equals(routeId) & t.checkpointId.equals(checkpointId)))
        .getSingleOrNull();
  }

  Future<List<RouteCheckpoint>> getRequiredCheckpoints(String routeId) async {
    return (_db.select(_db.routeCheckpoints)
          ..where((t) => t.routeId.equals(routeId) & t.isRequired.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.sequenceOrder)]))
        .get();
  }
}