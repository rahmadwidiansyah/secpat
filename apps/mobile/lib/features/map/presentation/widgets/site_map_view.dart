import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../site_map_controller.dart';
import '../site_map_painter.dart';

/// What a two-finger gesture is doing once it has left the dead zone. Locking
/// the mode prevents a pinch from accidentally tilting the camera, or a tilt
/// from also zooming, while the fingers stay down.
enum _TwoFingerMode { undecided, pinchRotate, tilt, pan }

/// Scale recognizer that accepts a two-finger gesture as soon as the second
/// finger lands and a one-finger pan after the normal touch slop. The stock
/// recognizer waits for scale/pan slop before accepting, which made pure
/// rotation and quick tilts feel unresponsive.
class _ResponsiveScaleGestureRecognizer extends ScaleGestureRecognizer {
  Offset? _firstPointerDown;

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerDownEvent && pointerCount == 0) {
      _firstPointerDown = event.position;
    }
    super.handleEvent(event);
    if (event is PointerDownEvent && pointerCount == 2) {
      _firstPointerDown = null;
      resolve(GestureDisposition.accepted);
    } else if (event is PointerMoveEvent &&
        pointerCount == 1 &&
        _firstPointerDown != null &&
        (event.position - _firstPointerDown!).distance > kTouchSlop) {
      _firstPointerDown = null;
      resolve(GestureDisposition.accepted);
    }
    if ((event is PointerUpEvent || event is PointerCancelEvent) &&
        pointerCount <= 1) {
      _firstPointerDown = null;
    }
  }
}

/// The painted map plus its gestures: one finger pans; two fingers pinch to
/// zoom, twist to rotate, swipe horizontally to pan, and swipe vertically to
/// tilt between 2D and 3D. A tap selects a pin.
class SiteMapView extends StatefulWidget {
  const SiteMapView({super.key, required this.controller});

  final SiteMapController controller;

  @override
  State<SiteMapView> createState() => _SiteMapViewState();
}

class _SiteMapViewState extends State<SiteMapView> {
  static const double _scaleThreshold = 0.08;
  static const double _rotationThreshold = 0.18;
  static const double _tiltDeadZone = 16;
  static const double _panDeadZone = 8;
  static const double _tiltGain = 0.003;

  double _startZoom = 1;
  double _startYaw = 0;
  double _startPitch = 1.54;
  Offset _startFocalPoint = Offset.zero;
  Offset? _anchorPlan;
  int _pointerCount = 0;
  int _transformFrames = 0;
  _TwoFingerMode _twoFingerMode = _TwoFingerMode.undecided;

  void _beginGesture(Offset focalPoint, int pointerCount) {
    final camera = widget.controller.camera;
    _startZoom = camera.zoom;
    _startYaw = camera.yaw;
    _startPitch = camera.pitch;
    _startFocalPoint = focalPoint;
    _pointerCount = pointerCount;
    _transformFrames = 0;
    _twoFingerMode = _TwoFingerMode.undecided;
    _anchorPlan = widget.controller.planAtScreen(focalPoint);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _beginGesture(details.localFocalPoint, details.pointerCount);
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final controller = widget.controller;
    // Flutter reports a fresh span/rotation baseline after pointer counts
    // change, but rebase explicitly so a finger lift can never glitch zoom.
    if (details.pointerCount != _pointerCount) {
      _beginGesture(details.localFocalPoint, details.pointerCount);
    }
    if (details.pointerCount >= 2) {
      _updateTwoFinger(details);
    } else {
      controller.applyGesture(
        anchorPlan: _anchorPlan,
        anchorScreen: details.localFocalPoint,
        pan: _anchorPlan == null ? details.focalPointDelta : null,
      );
    }
  }

  void _updateTwoFinger(ScaleUpdateDetails details) {
    final controller = widget.controller;
    final delta = details.localFocalPoint - _startFocalPoint;
    final scaleDelta = (details.scale - 1).abs();
    final rotationDelta = details.rotation.abs();
    final strongTransform = scaleDelta > _scaleThreshold ||
        rotationDelta > _rotationThreshold;
    final verticalDominant = delta.dy.abs() > delta.dx.abs() * 1.15;
    final verticalTilt = verticalDominant && delta.dy.abs() > _tiltDeadZone;

    if (_twoFingerMode == _TwoFingerMode.undecided) {
      if (strongTransform) {
        // One pointer event moving before the other briefly looks like scale
        // or rotation during a vertical two-finger drag. Wait for a second
        // strong frame, unless the drag is clearly vertical (tilt).
        _transformFrames++;
        if (_transformFrames >= 2) {
          _twoFingerMode = _TwoFingerMode.pinchRotate;
        } else if (verticalTilt) {
          _twoFingerMode = _TwoFingerMode.tilt;
        } else {
          return;
        }
      } else {
        _transformFrames = 0;
        if (verticalTilt) {
          _twoFingerMode = _TwoFingerMode.tilt;
        } else if (!verticalDominant && delta.distance > _panDeadZone) {
          _twoFingerMode = _TwoFingerMode.pan;
        } else {
          return;
        }
      }
    } else if (_twoFingerMode == _TwoFingerMode.pan &&
        (scaleDelta > 0.12 || rotationDelta > 0.2)) {
      // A pan can still turn into a pinch/rotate if the user keeps both
      // fingers down and starts scaling.
      _twoFingerMode = _TwoFingerMode.pinchRotate;
    }

    switch (_twoFingerMode) {
      case _TwoFingerMode.pinchRotate:
        controller.applyGesture(
          zoom: _startZoom * (details.scale > 0 ? details.scale : 1),
          yaw: _startYaw + details.rotation,
          anchorPlan: _anchorPlan,
          anchorScreen: details.localFocalPoint,
        );
      case _TwoFingerMode.tilt:
        final pitch = (_startPitch - delta.dy * _tiltGain).clamp(0.62, 1.54);
        controller.applyGesture(
          pitch: pitch,
          anchorPlan: _anchorPlan,
          anchorScreen: _startFocalPoint,
        );
      case _TwoFingerMode.pan:
        controller.applyGesture(
          anchorPlan: _anchorPlan,
          anchorScreen: details.localFocalPoint,
          pan: _anchorPlan == null ? details.focalPointDelta : null,
        );
      case _TwoFingerMode.undecided:
        break;
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _pointerCount = 0;
    _anchorPlan = null;
    _transformFrames = 0;
    _twoFingerMode = _TwoFingerMode.undecided;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final glass = GlassColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        controller.updateViewport(size);

        return RepaintBoundary(
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: <Type, GestureRecognizerFactory>{
              TapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                TapGestureRecognizer.new,
                (recognizer) {
                  recognizer.onTapUp =
                      (details) => controller.selectAt(details.localPosition);
                },
              ),
              _ResponsiveScaleGestureRecognizer: GestureRecognizerFactoryWithHandlers<
                  _ResponsiveScaleGestureRecognizer>(
                _ResponsiveScaleGestureRecognizer.new,
                (recognizer) {
                  recognizer
                    ..onStart = _onScaleStart
                    ..onUpdate = _onScaleUpdate
                    ..onEnd = _onScaleEnd;
                },
              ),
            },
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final snapshot = controller.snapshot;
                if (snapshot == null) {
                  return Center(
                    child: Text(
                      controller.loading
                          ? 'Memuat peta…'
                          : controller.error ?? 'Peta belum tersedia.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: glass.textMuted),
                    ),
                  );
                }

                return ClipRect(
                  child: CustomPaint(
                    size: size,
                    painter: SiteMapPainter(
                      snapshot: snapshot,
                      camera: controller.camera,
                      palette: MapPalette.fromGlass(
                        glass,
                        isDark: Theme.of(context).brightness == Brightness.dark,
                      ),
                      showLabels: controller.showLabels,
                      showDesignOverlay: controller.showDesign,
                      showMarkers: controller.showMarkers,
                      guardPlan: controller.guardPlan,
                      satelliteTiles: controller.satelliteTiles,
                      showSatellite: controller.layer != MapLayer.schematic,
                      terrainTint: false,
                      satelliteAttribution: controller.satelliteAttribution,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
