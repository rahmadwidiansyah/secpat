import 'dart:math' as math;
import 'dart:ui';

import 'layout_selector.dart';
import 'map_models.dart';
import 'site_layout.dart';

/// Places every checkpoint and open incident on the plan, in priority order:
/// GPS inside the compound → named anchor → building/zone estimate → unplaced.
///
/// Nothing is ever guessed silently: a row that cannot be matched is returned
/// in [PlacementResult.unplaced] instead of being drawn somewhere plausible.
PlacementResult placeMarkers({
  required List<CheckpointMapRow> checkpoints,
  required List<IncidentMapRow> incidents,
  required SiteLayout layout,
  required Set<String> doneCheckpointIds,
  String? nextCheckpointId,
}) {
  final placed = <MapPlacement>[];
  final unplaced = <UnplacedItem>[];
  final ringCounters = <String, int>{};
  final checkpointPlans = <String, MapPlacement>{};

  Offset? gpsPlan(double? latitude, double? longitude) {
    final geo = layout.geo;
    if (geo == null || latitude == null || longitude == null) return null;
    try {
      final plan = geo.planFromGeo(latitude: latitude, longitude: longitude);
      return layout.bounds.contains(plan) ? plan : null;
    } on StateError {
      return null;
    }
  }

  CheckpointAnchor? anchorFor(String code, String name) {
    final wantedCode = normalizeSiteName(code);
    final wantedName = normalizeSiteName(name);
    for (final anchor in layout.checkpointAnchors) {
      if (wantedCode.isNotEmpty &&
          normalizeSiteName(anchor.code) == wantedCode) {
        return anchor;
      }
      if (wantedName.isNotEmpty &&
          normalizeSiteName(anchor.name) == wantedName) {
        return anchor;
      }
    }
    return null;
  }

  SiteBuilding? buildingFor(String? buildingName, String? zoneName) {
    final wantedBuilding = normalizeSiteName(buildingName ?? '');
    final wantedZone = normalizeSiteName(zoneName ?? '');

    for (final building in layout.buildings) {
      if (wantedBuilding.isEmpty) continue;
      if (normalizeSiteName(building.name) == wantedBuilding) return building;
      for (final alias in building.aliases) {
        if (normalizeSiteName(alias) == wantedBuilding) return building;
      }
    }
    for (final building in layout.buildings) {
      if (wantedZone.isEmpty) continue;
      for (final zone in building.zones) {
        if (normalizeSiteName(zone) == wantedZone) return building;
      }
    }
    return null;
  }

  Offset approximatePlan(SiteBuilding building) {
    final index = ringCounters[building.id] ?? 0;
    ringCounters[building.id] = index + 1;
    final radius = math.min(building.w, building.d) * 0.28;
    final angle = index * 0.9;
    return building.center +
        Offset(math.cos(angle) * radius, math.sin(angle) * radius);
  }

  for (final row in checkpoints) {
    final gps = gpsPlan(row.latitude, row.longitude);
    if (gps != null) {
      final placement = MapPlacement(
        type: MapMarkerType.checkpoint,
        id: row.id,
        code: row.code,
        label: _checkpointLabel(row.code, row.name),
        subtitle: row.zoneName ?? row.buildingName,
        plan: gps,
        source: PlacementSource.gps,
        isDone: doneCheckpointIds.contains(row.id),
        isNext: nextCheckpointId == row.id,
        order: row.sequence,
        zoneName: row.zoneName,
        buildingName: row.buildingName,
      );
      placed.add(placement);
      checkpointPlans[row.id] = placement;
      continue;
    }

    final anchor = anchorFor(row.code, row.name);
    if (anchor != null) {
      final placement = MapPlacement(
        type: MapMarkerType.checkpoint,
        id: row.id,
        code: row.code,
        label: _checkpointLabel(row.code, row.name),
        subtitle: row.zoneName ?? row.buildingName,
        plan: anchor.plan,
        source: PlacementSource.anchor,
        isDone: doneCheckpointIds.contains(row.id),
        isNext: nextCheckpointId == row.id,
        order: row.sequence,
        zoneName: row.zoneName,
        buildingName: row.buildingName,
      );
      placed.add(placement);
      checkpointPlans[row.id] = placement;
      continue;
    }

    final building = buildingFor(row.buildingName, row.zoneName);
    if (building != null) {
      final placement = MapPlacement(
        type: MapMarkerType.checkpoint,
        id: row.id,
        code: row.code,
        label: _checkpointLabel(row.code, row.name),
        subtitle: row.zoneName ?? row.buildingName,
        plan: approximatePlan(building),
        source: PlacementSource.approximate,
        isDone: doneCheckpointIds.contains(row.id),
        isNext: nextCheckpointId == row.id,
        order: row.sequence,
        zoneName: row.zoneName,
        buildingName: row.buildingName,
      );
      placed.add(placement);
      checkpointPlans[row.id] = placement;
      continue;
    }

    unplaced.add(
      UnplacedItem(
        id: row.id,
        label: _checkpointLabel(row.code, row.name),
        type: MapMarkerType.checkpoint,
        reason: 'Tanpa lokasi',
      ),
    );
  }

  for (final incident in incidents) {
    final gps = gpsPlan(incident.latitude, incident.longitude);
    final fromCheckpoint =
        incident.checkpointId == null ? null : checkpointPlans[incident.checkpointId];

    MapPlacement? placement;
    if (gps != null) {
      placement = _incidentPlacement(
        incident,
        plan: gps,
        source: PlacementSource.gps,
      );
    } else if (fromCheckpoint != null) {
      placement = _incidentPlacement(
        incident,
        plan: fromCheckpoint.plan,
        source: fromCheckpoint.source,
      );
    } else {
      final building =
          buildingFor(incident.buildingName, incident.zoneName);
      if (building != null) {
        placement = _incidentPlacement(
          incident,
          plan: approximatePlan(building),
          source: PlacementSource.approximate,
        );
      }
    }

    if (placement != null) {
      placed.add(placement);
      continue;
    }

    unplaced.add(
      UnplacedItem(
        id: incident.id,
        label: incident.title,
        type: MapMarkerType.incident,
        reason: 'Tanpa lokasi',
      ),
    );
  }

  return PlacementResult(placed: placed, unplaced: unplaced);
}

MapPlacement _incidentPlacement(
  IncidentMapRow incident, {
  required Offset plan,
  required PlacementSource source,
}) =>
    MapPlacement(
      type: MapMarkerType.incident,
      id: incident.id,
      label: incident.title,
      subtitle: incident.zoneName ?? incident.buildingName,
      plan: plan,
      source: source,
      isUrgent: incident.isUrgent,
      zoneName: incident.zoneName,
      buildingName: incident.buildingName,
    );

String _checkpointLabel(String code, String name) {
  if (code.isEmpty) return name;
  if (name.isEmpty) return code;
  return '$code · $name';
}
