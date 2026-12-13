import 'dart:ui';

import 'site_layout.dart';

/// Where a pin's position came from. Shown in the inspector so a guard never
/// mistakes a guess for a measurement.
enum PlacementSource { gps, anchor, approximate }

enum MapMarkerType { checkpoint, incident, building }

/// A checkpoint row joined with its zone/building names, as the map needs it.
class CheckpointMapRow {
  final String id;
  final String code;
  final String name;
  final double? latitude;
  final double? longitude;
  final String? zoneName;
  final String? buildingName;
  final int? sequence;

  const CheckpointMapRow({
    required this.id,
    required this.code,
    required this.name,
    this.latitude,
    this.longitude,
    this.zoneName,
    this.buildingName,
    this.sequence,
  });
}

/// An open incident row joined with its zone/building names.
class IncidentMapRow {
  final String id;
  final String title;
  final String status;
  final String? checkpointId;
  final double? latitude;
  final double? longitude;
  final String? zoneName;
  final String? buildingName;
  final bool isUrgent;

  const IncidentMapRow({
    required this.id,
    required this.title,
    required this.status,
    this.checkpointId,
    this.latitude,
    this.longitude,
    this.zoneName,
    this.buildingName,
    this.isUrgent = false,
  });
}

class MapPlacement {
  final MapMarkerType type;
  final String id;
  final String code;
  final String label;
  final String? subtitle;
  final Offset plan;
  final PlacementSource source;
  final bool isDone;
  final bool isNext;
  final bool isUrgent;
  final int? order;
  final String? zoneName;
  final String? buildingName;

  const MapPlacement({
    required this.type,
    required this.id,
    required this.label,
    required this.plan,
    required this.source,
    this.code = '',
    this.subtitle,
    this.isDone = false,
    this.isNext = false,
    this.isUrgent = false,
    this.order,
    this.zoneName,
    this.buildingName,
  });

  bool get isCheckpoint => type == MapMarkerType.checkpoint;
}

class UnplacedItem {
  final String id;
  final String label;
  final MapMarkerType type;
  final String reason;

  const UnplacedItem({
    required this.id,
    required this.label,
    required this.type,
    required this.reason,
  });
}

class PlacementResult {
  final List<MapPlacement> placed;
  final List<UnplacedItem> unplaced;

  const PlacementResult({required this.placed, required this.unplaced});

  MapPlacement? get nextPlacement {
    for (final placement in placed) {
      if (placement.isNext) return placement;
    }
    return null;
  }

  int get doneCount => placed.where((p) => p.isDone).length;
}

/// Camera for the isometric map. [is3D] only drives the UI toggle and
/// animation target; the projection always uses [pitch] and [yaw].
class MapCamera {
  final double yaw;
  final double pitch;
  final double zoom;
  final double panX;
  final double panY;
  final bool is3D;

  const MapCamera({
    this.yaw = 0,
    this.pitch = 1.54,
    this.zoom = 1,
    this.panX = 0,
    this.panY = 0,
    this.is3D = false,
  });

  MapCamera copyWith({
    double? yaw,
    double? pitch,
    double? zoom,
    double? panX,
    double? panY,
    bool? is3D,
  }) =>
      MapCamera(
        yaw: yaw ?? this.yaw,
        pitch: pitch ?? this.pitch,
        zoom: zoom ?? this.zoom,
        panX: panX ?? this.panX,
        panY: panY ?? this.panY,
        is3D: is3D ?? this.is3D,
      );

  @override
  bool operator ==(Object other) =>
      other is MapCamera &&
      other.yaw == yaw &&
      other.pitch == pitch &&
      other.zoom == zoom &&
      other.panX == panX &&
      other.panY == panY &&
      other.is3D == is3D;

  @override
  int get hashCode => Object.hash(yaw, pitch, zoom, panX, panY, is3D);
}

/// A tappable pin as painted, used for hit testing without repainting.
class MapHit {
  final MapMarkerType type;
  final String id;
  final Offset screen;
  final double radius;
  final String label;

  const MapHit({
    required this.type,
    required this.id,
    required this.screen,
    required this.radius,
    required this.label,
  });
}

/// Everything the painter needs for one frame.
class MapSnapshot {
  final SiteLayout layout;
  final List<MapPlacement> placements;
  final List<UnplacedItem> unplaced;
  final int totalCheckpoints;
  final bool hasActiveRound;

  const MapSnapshot({
    required this.layout,
    this.placements = const [],
    this.unplaced = const [],
    this.totalCheckpoints = 0,
    this.hasActiveRound = false,
  });

  MapPlacement? get nextPlacement {
    for (final placement in placements) {
      if (placement.isNext) return placement;
    }
    return null;
  }

  int get doneCount => placements.where((p) => p.isDone).length;
}
