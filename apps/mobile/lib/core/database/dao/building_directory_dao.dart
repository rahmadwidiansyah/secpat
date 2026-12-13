import 'package:drift/drift.dart';

import '../app_database.dart';

/// Local projection of the server's building directory (floors + rooms).
class BuildingDirectoryDao {
  final AppDatabase _db;

  BuildingDirectoryDao(this._db);

  Future<void> insertFloor(BuildingFloorsCompanion floor) async {
    await _db.into(_db.buildingFloors).insertOnConflictUpdate(floor);
  }

  Future<void> insertRoom(BuildingRoomsCompanion room) async {
    await _db.into(_db.buildingRooms).insertOnConflictUpdate(room);
  }

  Future<List<BuildingFloor>> getFloorsByBuilding(String buildingId) {
    return (_db.select(_db.buildingFloors)
          ..where((t) => t.buildingId.equals(buildingId))
          ..orderBy([(t) => OrderingTerm.asc(t.floorNumber)]))
        .get();
  }

  Future<List<BuildingRoom>> getRoomsByFloor(String floorId) {
    return (_db.select(_db.buildingRooms)
          ..where((t) => t.floorId.equals(floorId))
          ..orderBy([(t) => OrderingTerm.asc(t.roomCode)]))
        .get();
  }

  Future<void> deleteFloor(String id) async {
    await (_db.delete(_db.buildingFloors)..where((t) => t.id.equals(id))).go();
  }

  Future<void> deleteRoom(String id) async {
    await (_db.delete(_db.buildingRooms)..where((t) => t.id.equals(id))).go();
  }
}
