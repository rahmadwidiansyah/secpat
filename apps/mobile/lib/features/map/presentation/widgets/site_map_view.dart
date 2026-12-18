import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../site_map_controller.dart';
import '../site_map_painter.dart';

/// The painted map plus its gestures: one finger pans; two fingers pinch to
/// zoom, twist to rotate, and swipe vertically to tilt between 2D and 3D. A tap
/// selects a pin.
class SiteMapView extends StatefulWidget {
  const SiteMapView({super.key, required this.controller});

  final SiteMapController controller;

  @override
  State<SiteMapView> createState() => _SiteMapViewState();
}

class _SiteMapViewState extends State<SiteMapView> {
  double _startZoom = 1;
  double _startYaw = 0;

  void _onScaleStart(ScaleStartDetails details) {
    _startZoom = widget.controller.camera.zoom;
    _startYaw = widget.controller.camera.yaw;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final controller = widget.controller;
    if (details.pointerCount >= 2) {
      final dy = details.focalPointDelta.dy;
      controller.applyGesture(
        zoom: details.scale > 0 ? _startZoom * details.scale : null,
        yaw: _startYaw + details.rotation,
        tiltDelta: dy.abs() > 0.5 ? -dy * 0.0025 : null,
        pan: Offset(details.focalPointDelta.dx, 0),
      );
    } else {
      controller.applyGesture(pan: details.focalPointDelta);
    }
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
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _onScaleStart,
            onScaleUpdate: _onScaleUpdate,
            onTapUp: (details) => controller.selectAt(details.localPosition),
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
