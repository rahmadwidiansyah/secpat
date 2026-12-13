import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/database/app_database.dart';
import '../../incident/data/datasources/incident_local_datasource.dart';
import '../../incident/domain/entities/incident.dart' as incident_entity;
import '../../patrol/domain/entities/patrol_event.dart' as patrol;
import '../../patrol/domain/entities/route_checkpoint.dart' as patrol;
import '../../patrol/presentation/bloc/patrol_state.dart';
import '../domain/layout_selector.dart';
import '../domain/map_models.dart';
import '../domain/placement_engine.dart';
import '../domain/site_layout.dart';
import 'layout_asset_loader.dart';

typedef LayoutJsonLoader = Future<List<String>> Function();
typedef PositionStreamFactory = Stream<Position> Function();

/// Reads the map's inputs from SQLite and the bundled layouts. Read-only: it
/// never writes and never calls the network.
class SiteMapRepository {
  SiteMapRepository(
    this._db, {
    LayoutJsonLoader? jsonLoader,
    PositionStreamFactory? positions,
  })  : _jsonLoader = jsonLoader ?? LayoutAssetLoader.defaultLoader,
        _positions = positions;

  final AppDatabase _db;
  final LayoutJsonLoader _jsonLoader;
  final PositionStreamFactory? _positions;

  SiteLayout? _cachedLayout;
  Set<String>? _cachedNames;

  Future<SiteLayout> layout() async {
    final buildings = await _db.buildingsDao.getAllBuildings();
    final zones = await _db.zonesDao.getAllZones();
    final checkpoints = await _db.checkpointsDao.getActiveCheckpoints();

    final names = <String>{
      for (final building in buildings) building.name,
      for (final zone in zones) zone.name,
      for (final checkpoint in checkpoints) ...[checkpoint.code, checkpoint.name],
    };

    if (_cachedLayout != null && setEquals(names, _cachedNames)) {
      return _cachedLayout!;
    }

    final sources = await _jsonLoader();
    final layouts = sources.map(SiteLayout.parse).toList(growable: false);
    final nodes = buildings
        .map((b) => BuildingNode(id: b.id, name: b.name))
        .toList(growable: false);

    final picked = selectLayout(
      layouts: layouts,
      buildings: nodes,
      knownNames: names,
    );

    _cachedLayout = picked;
    _cachedNames = names;
    return picked;
  }

  Future<MapSnapshot> load({
    required PatrolState? patrolState,
    String? guardUserId,
  }) async {
    final siteLayout = await layout();
    final zoneNames = {for (final z in await _db.zonesDao.getAllZones()) z.id: z.name};
    final buildings = await _db.buildingsDao.getAllBuildings();
    final buildingNames = {for (final b in buildings) b.id: b.name};
    final zones = await _db.zonesDao.getAllZones();
    final zoneBuilding = {for (final z in zones) z.id: z.buildingId};

    String? buildingForZone(String zoneId) {
      final buildingId = zoneBuilding[zoneId];
      return buildingId == null ? null : buildingNames[buildingId];
    }

    final active = patrolState is PatrolActive ? patrolState : null;
    final orderByCheckpoint = <String, int>{
      for (final rc in active?.routeCheckpoints ?? const <patrol.RouteCheckpoint>[])
        rc.checkpointId: rc.sequenceOrder,
    };
    final done = <String>{
      for (final event in active?.completedEvents ?? const <patrol.PatrolEvent>[])
        event.checkpointId,
    };
    final next = active?.getNextRequiredCheckpoint()?.checkpointId;

    final checkpoints = await _db.checkpointsDao.getActiveCheckpoints();
    final checkpointRows = checkpoints
        .map(
          (c) => CheckpointMapRow(
            id: c.id,
            code: c.code,
            name: c.name,
            latitude: c.latitude,
            longitude: c.longitude,
            zoneName: zoneNames[c.zoneId],
            buildingName: buildingForZone(c.zoneId),
            sequence: orderByCheckpoint[c.id],
          ),
        )
        .toList(growable: false);

    final incidentSource = IncidentLocalDataSourceImpl(
      _db.incidentsDao,
      _db.incidentPrioritiesDao,
    );
    final openIncidents = await incidentSource.getOpenIncidents();
    final priorities = await incidentSource.getPriorities();
    final urgentIds = {
      for (final priority in priorities)
        if (priority.code.toLowerCase() == 'urgent') priority.id,
    };

    final incidentRows = openIncidents
        .map((i) =>
            _incidentRow(i, zoneNames, buildingNames, urgentIds))
        .toList(growable: false);

    final placement = placeMarkers(
      checkpoints: checkpointRows,
      incidents: incidentRows,
      layout: siteLayout,
      doneCheckpointIds: done,
      nextCheckpointId: next,
    );

    final requiredCount = active == null
        ? 0
        : active.routeCheckpoints.where((rc) => rc.isRequired).length;

    return MapSnapshot(
      layout: siteLayout,
      placements: placement.placed,
      unplaced: placement.unplaced,
      totalCheckpoints: requiredCount,
      hasActiveRound: active != null,
    );
  }

  IncidentMapRow _incidentRow(
    incident_entity.Incident incident,
    Map<String, String> zoneNames,
    Map<String, String> buildingNames,
    Set<String> urgentPriorityIds,
  ) =>
      IncidentMapRow(
        id: incident.id,
        title: incident.title,
        status: incident.status,
        checkpointId: incident.checkpointId,
        latitude: incident.latitude,
        longitude: incident.longitude,
        zoneName: incident.zoneId == null ? null : zoneNames[incident.zoneId],
        buildingName:
            incident.buildingId == null ? null : buildingNames[incident.buildingId],
        isUrgent: urgentPriorityIds.contains(incident.priorityId),
      );

  /// Best-effort guard position. Missing service or permission yields an empty
  /// stream: the map keeps working without a beacon.
  Stream<Position> guardPositions() async* {
    final injected = _positions;
    if (injected != null) {
      yield* injected();
      return;
    }
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      yield* Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 5,
        ),
      );
    } catch (_) {
      return;
    }
  }
}
