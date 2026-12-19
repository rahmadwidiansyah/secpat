import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';

import '../../patrol/presentation/bloc/patrol_state.dart';
import '../data/satellite_tile_loader.dart';
import '../data/site_map_repository.dart';
import '../domain/map_models.dart';
import '../domain/map_projection.dart';

/// Background style for the map: the drawn scheme or cached satellite imagery.
enum MapLayer { schematic, satellite, terrain }

/// Holds map camera, selection, and snapshot state so switching tabs does not
/// reset the map. Writes nothing: all data comes from [SiteMapRepository].
class SiteMapController extends ChangeNotifier {
  SiteMapController({
    required SiteMapRepository repository,
    PatrolState? Function()? readPatrolState,
    String? Function()? readGuardUserId,
    SatelliteTileLoader? tileLoader,
    SatelliteTileLoader? streetTileLoader,
  }) : _repository = repository,
       _readPatrolState = readPatrolState,
       _readGuardUserId = readGuardUserId,
       _tileLoader = tileLoader,
       _streetTileLoader = streetTileLoader;

  SiteMapController.forTesting(MapSnapshot snapshot)
    : _repository = null,
      _readPatrolState = null,
      _readGuardUserId = null,
      _tileLoader = null,
      _streetTileLoader = null,
      _snapshot = snapshot;

  final SiteMapRepository? _repository;
  final PatrolState? Function()? _readPatrolState;
  final String? Function()? _readGuardUserId;
  final SatelliteTileLoader? _tileLoader;
  final SatelliteTileLoader? _streetTileLoader;

  SatelliteTileLoader? get _activeTileLoader =>
      _layer == MapLayer.terrain ? (_streetTileLoader ?? _tileLoader) : _tileLoader;

  MapSnapshot? _snapshot;
  MapCamera _camera = mapCamera3D;
  Position? _guardPosition;
  Offset? _guardPlan;
  MapPlacement? _selected;
  Size? _viewport;
  bool _userAdjusted = false;
  StreamSubscription<Position>? _positionSub;

  bool _loading = false;
  bool _showLabels = true;
  bool _showDesign = false;
  bool _showMarkers = true;
  bool _showLegend = false;
  String? _error;
  MapLayer _layer = MapLayer.satellite;
  double _minZoom = 0.1;

  MapCamera _clampCamera(MapCamera camera) =>
      clampCamera(camera, size: _viewport, minZoom: _minZoom);
  bool _gestureHintVisible = true;
  List<SatelliteTile> _satelliteTiles = const [];
  List<SatelliteTile> _contextTiles = const [];
  List<SatelliteTile> _visibleTiles = const [];
  bool _satelliteLoading = false;
  bool _satelliteUnavailable = false;
  bool _contextLoading = false;

  /// Zoom terendah agar latar konteks kota bisa dijangkau.
  static const double _contextMinZoom = 0.006;

  /// Ambang zoom untuk mulai memuat latar konteks.
  static const double _contextLoadZoom = 0.15;

  MapSnapshot? get snapshot => _snapshot;
  MapCamera get camera => _camera;
  Position? get guardPosition => _guardPosition;
  Offset? get guardPlan => _guardPlan;
  MapPlacement? get selected => _selected;
  bool get loading => _loading;
  bool get showLabels => _showLabels;
  bool get showDesign => _showDesign;
  bool get showMarkers => _showMarkers;
  bool get showLegend => _showLegend;
  String? get error => _error;
  bool get hasData => _snapshot != null;
  MapLayer get layer => _layer;
  List<SatelliteTile> get satelliteTiles => _visibleTiles;
  bool get satelliteLoading => _satelliteLoading;
  bool get satelliteUnavailable => _satelliteUnavailable;
  bool get gestureHintVisible => _gestureHintVisible;
  String get satelliteAttribution =>
      _activeTileLoader?.attribution ?? '© OpenStreetMap contributors';

  /// Pins as currently projected. Rebuilt on demand so gestures never need a
  /// repaint to update hit targets.
  List<MapHit> get hits {
    final snapshot = _snapshot;
    final size = _viewport;
    if (snapshot == null || size == null || !_showMarkers) return const [];
    return [
      for (final placement in snapshot.placements)
        MapHit(
          type: placement.type,
          id: placement.id,
          screen: projectPoint(
            plan: placement.plan,
            camera: _camera,
            size: size,
          ),
          radius: 22,
          label: placement.label,
        ),
    ];
  }

  List<MapHit> get debugHits => hits;

  void updateViewport(Size size) {
    if (_viewport == size) return;
    _viewport = size;
    if (_snapshot != null && !_userAdjusted) _fitToBounds();
  }

  /// Frames the whole compound on first load (and after reset) so the map is
  /// not half off-screen on a phone.
  void _fitToBounds() {
    final snapshot = _snapshot;
    final viewport = _viewport;
    if (snapshot == null || viewport == null) return;
    final bounds = snapshot.layout.bounds;
    final spanX = math.max(1.0, bounds.maxX - bounds.minX);
    final spanY = math.max(1.0, bounds.maxY - bounds.minY);
    final zoom = math.min(
      viewport.width / (spanX * 1.15),
      viewport.height / (spanY * 1.15),
    );
    _minZoom = math.min(zoom, _contextMinZoom);
    _camera = _clampCamera(_camera.copyWith(zoom: zoom, panX: 0, panY: 0));
  }

  MapHit? hitAt(Offset point) => hitTest(hits, point);

  Future<void> refresh() async {
    final repository = _repository;
    if (repository == null) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _snapshot = await repository.load(
        patrolState: _readPatrolState?.call(),
        guardUserId: _readGuardUserId?.call(),
      );
      if (!_userAdjusted) _fitToBounds();
      if (_layer != MapLayer.schematic && _satelliteTiles.isEmpty) {
        unawaited(loadSatelliteTiles());
      }
      _maybeLoadContext();
      if (_selected != null) {
        final match = _snapshot!.placements.where((p) => p.id == _selected!.id);
        _selected = match.isEmpty ? null : match.first;
      }
    } catch (e) {
      _error = 'Peta belum bisa dimuat: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void dismissGestureHint() {
    if (!_gestureHintVisible) return;
    _gestureHintVisible = false;
    notifyListeners();
  }

  void panBy(Offset delta) {
    _userAdjusted = true;
    _gestureHintVisible = false;
    _camera = _clampCamera(
      _camera.copyWith(
        panX: _camera.panX + delta.dx,
        panY: _camera.panY + delta.dy,
      ),
    );
    notifyListeners();
  }

  void zoomBy(double factor) => setZoom(_camera.zoom * factor);

  void setZoom(double zoom) {
    _userAdjusted = true;
    _gestureHintVisible = false;
    _camera = _clampCamera(_camera.copyWith(zoom: zoom));
    _maybeLoadContext();
    notifyListeners();
  }

  void toggleProjection() {
    final next = _camera.is3D ? mapCamera2D : mapCamera3D;
    _camera = _camera.copyWith(
      is3D: next.is3D,
      yaw: next.yaw,
      pitch: next.pitch,
    );
    notifyListeners();
  }

  /// Two-finger vertical drag tilts between the flat 2D view and the 3D view.
  void tiltBy(double delta) {
    _userAdjusted = true;
    _gestureHintVisible = false;
    final pitch = (_camera.pitch + delta).clamp(0.62, 1.54);
    _camera = _clampCamera(
      _camera.copyWith(pitch: pitch, is3D: pitch < 1.2),
    );
    notifyListeners();
  }

  /// Two-finger twist rotates the plan; the angle is absolute from gesture start.
  void setYaw(double yaw) {
    _userAdjusted = true;
    _camera = _clampCamera(_camera.copyWith(yaw: yaw));
    notifyListeners();
  }

  void setLayer(MapLayer layer) {
    if (_layer == layer) return;
    _layer = layer;
    _satelliteTiles = const [];
    _contextTiles = const [];
    _visibleTiles = const [];
    _satelliteUnavailable = false;
    notifyListeners();
    if (layer != MapLayer.schematic) {
      unawaited(loadSatelliteTiles());
    }
    _maybeLoadContext();
  }

  void toggleLayer() => setLayer(switch (_layer) {
        MapLayer.schematic => MapLayer.satellite,
        MapLayer.satellite => MapLayer.terrain,
        MapLayer.terrain => MapLayer.schematic,
      });

  /// Downloads (or reuses cached) satellite tiles for the current layout.
  Future<void> loadSatelliteTiles() async {
    final loader = _activeTileLoader;
    final snapshot = _snapshot;
    if (loader == null || snapshot == null || _satelliteLoading) return;
    if (_satelliteTiles.isNotEmpty) return;

    _satelliteLoading = true;
    _satelliteUnavailable = false;
    notifyListeners();
    try {
      final tiles = await loader.load(snapshot.layout);
      _satelliteTiles = tiles;
      _visibleTiles = [..._contextTiles, ..._satelliteTiles];
      _satelliteUnavailable = tiles.isEmpty;
    } catch (_) {
      _satelliteUnavailable = true;
    } finally {
      _satelliteLoading = false;
      notifyListeners();
    }
  }

  void _maybeLoadContext() {
    if (_layer == MapLayer.schematic) return;
    if (_camera.zoom > _contextLoadZoom) return;
    unawaited(loadContextTiles());
  }

  /// Latar konteks kota (zoom rendah) dimuat saat kamera di-zoom out jauh.
  Future<void> loadContextTiles() async {
    final loader = _activeTileLoader;
    final snapshot = _snapshot;
    if (loader == null || snapshot == null || _contextLoading) return;
    if (_contextTiles.isNotEmpty) return;

    _contextLoading = true;
    try {
      _contextTiles = await loader.loadContext(snapshot.layout);
      _visibleTiles = [..._contextTiles, ..._satelliteTiles];
    } catch (_) {
      _contextTiles = const [];
    } finally {
      _contextLoading = false;
      notifyListeners();
    }
  }

  /// Plan point currently drawn under a viewport-local [point]. Gesture
  /// handlers capture this at gesture start so zoom/rotate/tilt stay anchored
  /// under the fingers rather than drifting around the center.
  Offset? planAtScreen(Offset point) {
    final size = _viewport;
    if (size == null) return null;
    return planForScreen(screen: point, camera: _camera, size: size);
  }

  /// Applies one gesture frame in a single camera update so pinch, twist,
  /// pan, and tilt do not each rebuild the map separately.
  ///
  /// When [anchorPlan] and [anchorScreen] are given, the plan point that was
  /// under the fingers at gesture start is projected onto the current finger
  /// position [anchorScreen], keeping the map attached to the gesture.
  void applyGesture({
    double? zoom,
    double? yaw,
    double? pitch,
    double? tiltDelta,
    Offset? pan,
    Offset? anchorPlan,
    Offset? anchorScreen,
  }) {
    _userAdjusted = true;
    _gestureHintVisible = false;
    var next = _camera;
    if (zoom != null) next = next.copyWith(zoom: zoom);
    if (yaw != null) next = next.copyWith(yaw: yaw);
    if (pitch != null) {
      final clampedPitch = pitch.clamp(0.62, 1.54);
      next = next.copyWith(pitch: clampedPitch, is3D: clampedPitch < 1.2);
    } else if (tiltDelta != null) {
      final clampedPitch = (next.pitch + tiltDelta).clamp(0.62, 1.54);
      next = next.copyWith(pitch: clampedPitch, is3D: clampedPitch < 1.2);
    }
    if (pan != null) {
      next = next.copyWith(
        panX: next.panX + pan.dx,
        panY: next.panY + pan.dy,
      );
    }
    next = _clampCamera(next);
    final size = _viewport;
    if (anchorPlan != null && anchorScreen != null && size != null) {
      next = cameraAnchoredAt(
        camera: next,
        plan: anchorPlan,
        screen: anchorScreen,
        size: size,
      );
    }
    _camera = _clampCamera(next);
    _maybeLoadContext();
    notifyListeners();
  }

  void resetCamera() {
    _userAdjusted = false;
    _camera = _camera.is3D ? mapCamera3D : mapCamera2D;
    _fitToBounds();
    notifyListeners();
  }

  void toggleLabels() {
    _showLabels = !_showLabels;
    notifyListeners();
  }

  void toggleDesign() {
    _showDesign = !_showDesign;
    notifyListeners();
  }

  void toggleMarkers() {
    _showMarkers = !_showMarkers;
    // A hidden pin must not stay selectable.
    if (!_showMarkers) _selected = null;
    notifyListeners();
  }

  void toggleLegend() {
    _showLegend = !_showLegend;
    notifyListeners();
  }

  /// Centers the camera on the guard's own position, requesting GPS first when
  /// no fix is available yet.
  void focusOnGuard() {
    final plan = _guardPlan;
    if (plan == null) {
      unawaited(startPositionUpdates());
      return;
    }
    focusPlan(plan);
  }

  /// Centers the camera on an arbitrary plan point; used by "my location" and
  /// by visual tests that need a known target.
  void focusPlan(Offset plan, {double? zoom}) {
    final targetZoom = zoom ?? math.max(_camera.zoom, 1.8);

    _userAdjusted = true;
    // Fokus eksplisit boleh memusatkan titik di luar batas pan gesture,
    // selain itu titik jauh (mis. ujung kompleks) tidak pernah bisa di tengah.
    final clamped = _clampCamera(_camera.copyWith(zoom: targetZoom));
    final size = _viewport ?? Size.zero;
    _camera = cameraAnchoredAt(
      camera: clamped,
      plan: plan,
      screen: size.center(Offset.zero),
      size: size,
    );
    notifyListeners();
  }

  void selectMarker(MapPlacement? placement) {
    _selected = placement;
    notifyListeners();
  }

  void selectAt(Offset point) {
    final hit = hitAt(point);
    if (hit == null) {
      selectMarker(null);
      return;
    }
    final snapshot = _snapshot;
    if (snapshot == null) return;
    final matches = snapshot.placements.where((p) => p.id == hit.id);
    selectMarker(matches.isEmpty ? null : matches.first);
  }

  Future<void> startPositionUpdates() async {
    final repository = _repository;
    if (repository == null || _positionSub != null) return;
    _positionSub = repository.guardPositions().listen((position) {
      _guardPosition = position;
      _guardPlan = _planFor(position);
      notifyListeners();
    }, onError: (_) {});
  }

  Offset? _planFor(Position position) {
    final geo = _snapshot?.layout.geo;
    if (geo == null) return null;
    try {
      final plan = geo.planFromGeo(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      return _snapshot!.layout.bounds.contains(plan) ? plan : null;
    } on StateError {
      return null;
    }
  }

  void stopPositionUpdates() {
    _positionSub?.cancel();
    _positionSub = null;
  }

  @override
  void dispose() {
    stopPositionUpdates();
    super.dispose();
  }
}
