import 'package:drift/drift.dart';
import '../app_database.dart';

class UsersDao {
  final AppDatabase _db;

  UsersDao(this._db);

  Future<void> insertUser(UsersCompanion user) async {
    await _db.into(_db.users).insertOnConflictUpdate(user);
  }

  Future<User?> getUser(String id) async {
    return (_db.select(_db.users)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<User?> getUserByUsername(String username) async {
    return (_db.select(_db.users)..where((t) => t.username.equals(username))).getSingleOrNull();
  }

  Future<List<User>> getAllUsers() async {
    return (_db.select(_db.users)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
  }
}

class DevicesDao {
  final AppDatabase _db;

  DevicesDao(this._db);

  Future<void> insertDevice(DevicesCompanion device) async {
    await _db.into(_db.devices).insertOnConflictUpdate(device);
  }

  Future<Device?> getDevice(String id) async {
    return (_db.select(_db.devices)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<Device?> getDeviceByUuid(String deviceUuid) async {
    return (_db.select(_db.devices)..where((t) => t.deviceUuid.equals(deviceUuid))).getSingleOrNull();
  }

  Future<List<Device>> getDevicesByUser(String userId) async {
    return (_db.select(_db.devices)
          ..where((t) => t.userId.equals(userId) & t.status.equals('active')))
        .get();
  }

  Future<void> revokeDevice(String id) async {
    await (_db.update(_db.devices)..where((t) => t.id.equals(id))).write(
      DevicesCompanion(
        status: const Value('revoked'),
        revokedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }
}

class ZonesDao {
  final AppDatabase _db;

  ZonesDao(this._db);

  Future<void> insertZone(ZonesCompanion zone) async {
    await _db.into(_db.zones).insertOnConflictUpdate(zone);
  }

  Future<Zone?> getZone(String id) async {
    return (_db.select(_db.zones)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Zone>> getZonesByBuilding(String buildingId) async {
    return (_db.select(_db.zones)
          ..where((t) => t.buildingId.equals(buildingId))
          ..orderBy([(t) => OrderingTerm.asc(t.code)]))
        .get();
  }

  Future<List<Zone>> getAllZones() async {
    return (_db.select(_db.zones)..orderBy([(t) => OrderingTerm.asc(t.code)])).get();
  }
}

class BuildingsDao {
  final AppDatabase _db;

  BuildingsDao(this._db);

  Future<void> insertBuilding(BuildingsCompanion building) async {
    await _db.into(_db.buildings).insertOnConflictUpdate(building);
  }

  Future<Building?> getBuilding(String id) async {
    return (_db.select(_db.buildings)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Building>> getAllBuildings() async {
    return (_db.select(_db.buildings)..orderBy([(t) => OrderingTerm.asc(t.code)])).get();
  }
}

class ShiftsDao {
  final AppDatabase _db;

  ShiftsDao(this._db);

  Future<void> insertShift(ShiftsCompanion shift) async {
    await _db.into(_db.shifts).insertOnConflictUpdate(shift);
  }

  Future<Shift?> getShift(String id) async {
    return (_db.select(_db.shifts)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Shift>> getAllShifts() async {
    return (_db.select(_db.shifts)..orderBy([(t) => OrderingTerm.asc(t.code)])).get();
  }
}