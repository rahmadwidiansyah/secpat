import 'dart:math' as math;
import 'dart:ui';

import 'map_models.dart';

const double _minZoom = 0.1;
const double _maxZoom = 4.0;
const double _minPitch = 0.62;
const double _maxPitch = 1.54;
const double _pi = math.pi;

const MapCamera mapCamera3D =
    MapCamera(yaw: 0.32, pitch: 0.8, zoom: 1, is3D: true);
const MapCamera mapCamera2D =
    MapCamera(yaw: 0, pitch: 1.54, zoom: 1, is3D: false);

/// Projects a plan-space point (optionally at height [z]) to screen pixels.
Offset projectPoint({
  required Offset plan,
  double z = 0,
  required MapCamera camera,
  required Size size,
}) {
  final cosYaw = math.cos(camera.yaw);
  final sinYaw = math.sin(camera.yaw);
  final rx = plan.dx * cosYaw - plan.dy * sinYaw;
  final ry = plan.dx * sinYaw + plan.dy * cosYaw;
  final screenX = size.width / 2 + camera.panX + rx * camera.zoom;
  final screenY = size.height / 2 +
      camera.panY +
      (ry * math.sin(camera.pitch) - z * math.cos(camera.pitch)) *
          camera.zoom;
  return Offset(screenX, screenY);
}

/// Inverse of [projectPoint] on the ground plane (z = 0): the plan-space
/// point currently drawn under [screen]. Used to anchor gestures at the
/// fingers instead of the viewport center.
Offset planForScreen({
  required Offset screen,
  required MapCamera camera,
  required Size size,
}) {
  final zoom = camera.zoom == 0 ? 1.0 : camera.zoom;
  final sinPitch = math.sin(camera.pitch);
  final safeSinPitch = sinPitch.abs() < 1e-6 ? 1e-6 : sinPitch;
  final rx = (screen.dx - size.width / 2 - camera.panX) / zoom;
  final ry = (screen.dy - size.height / 2 - camera.panY) / (zoom * safeSinPitch);
  final cosYaw = math.cos(camera.yaw);
  final sinYaw = math.sin(camera.yaw);
  return Offset(rx * cosYaw + ry * sinYaw, -rx * sinYaw + ry * cosYaw);
}

/// Returns [camera] with its pan adjusted so [plan] projects onto [screen].
/// Callers clamp the camera afterwards when pan boundaries should apply.
MapCamera cameraAnchoredAt({
  required MapCamera camera,
  required Offset plan,
  required Offset screen,
  required Size size,
}) {
  final cosYaw = math.cos(camera.yaw);
  final sinYaw = math.sin(camera.yaw);
  final rx = plan.dx * cosYaw - plan.dy * sinYaw;
  final ry = plan.dx * sinYaw + plan.dy * cosYaw;
  final panX = screen.dx - size.width / 2 - rx * camera.zoom;
  final panY = screen.dy -
      size.height / 2 -
      ry * math.sin(camera.pitch) * camera.zoom;
  return camera.copyWith(panX: panX, panY: panY);
}

/// Painter sort key: larger means nearer the viewer.
double depthOf({required Offset plan, required MapCamera camera}) =>
    plan.dx * math.sin(camera.yaw) + plan.dy * math.cos(camera.yaw);

MapCamera clampCamera(MapCamera camera, {Size? size, double minZoom = _minZoom}) {
  var yaw = camera.yaw % (2 * _pi);
  if (yaw > _pi) yaw -= 2 * _pi;

  final zoom = camera.zoom.clamp(minZoom, _maxZoom);
  final pitch = camera.pitch.clamp(_minPitch, _maxPitch);

  var panX = camera.panX;
  var panY = camera.panY;
  if (size != null) {
    // Batas pan ikut membesar bersama zoom: saat diperbesar, titik di tepi
    // kompleks tetap bisa digeser ke tengah layar.
    final reach = math.max(1.0, zoom);
    final maxX = size.width / 2 * reach;
    final maxY = size.height / 2 * reach;
    panX = panX.clamp(-maxX, maxX);
    panY = panY.clamp(-maxY, maxY);
  }

  return camera.copyWith(
    yaw: yaw,
    pitch: pitch,
    zoom: zoom,
    panX: panX,
    panY: panY,
  );
}

const int _priorityIncident = 0;
const int _priorityCheckpoint = 1;
const int _priorityBuilding = 2;

int _priority(MapMarkerType type) => switch (type) {
      MapMarkerType.incident => _priorityIncident,
      MapMarkerType.checkpoint => _priorityCheckpoint,
      MapMarkerType.building => _priorityBuilding,
    };

/// Nearest pin under [point], preferring incidents over checkpoints over
/// buildings. Returns null when nothing is within its radius.
MapHit? hitTest(List<MapHit> hits, Offset point) {
  MapHit? best;
  var bestPriority = 1 << 30;
  var bestDistance = double.infinity;

  for (final hit in hits) {
    final distance = (hit.screen - point).distance;
    if (distance > hit.radius) continue;

    final priority = _priority(hit.type);
    final better = priority < bestPriority ||
        (priority == bestPriority && distance < bestDistance);
    if (best == null || better) {
      best = hit;
      bestPriority = priority;
      bestDistance = distance;
    }
  }

  return best;
}
