import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../domain/map_models.dart';
import '../site_map_controller.dart';
import '../widgets/map_hud.dart';
import '../widgets/map_inspector_card.dart';
import '../widgets/map_legend.dart';
import '../widgets/site_map_view.dart';

/// Map tab shell: the painted map, camera controls, legend, next-checkpoint
/// HUD, unplaced chip, and the inspector for a tapped pin.
class MapTab extends StatelessWidget {
  const MapTab({
    super.key,
    required this.controller,
    required this.onScan,
    required this.onOpenIncident,
    required this.onOpenCheckpointDetail,
    required this.onReportIncident,
  });

  final SiteMapController controller;
  final ValueChanged<MapPlacement> onScan;
  final ValueChanged<MapPlacement> onOpenIncident;
  final ValueChanged<MapPlacement> onOpenCheckpointDetail;
  final VoidCallback onReportIncident;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final snapshot = controller.snapshot;
        final next = snapshot?.nextPlacement;
        final unplacedCheckpoints = snapshot?.unplaced
                .where((u) => u.type == MapMarkerType.checkpoint)
                .length ??
            0;

        return Stack(
          children: [
            Positioned.fill(child: SiteMapView(controller: controller)),

            // All top overlays live in one column so the HUD can never be
            // covered by the control panel, whatever its height.
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (next != null) ...[
                    MapHud(
                      key: const ValueKey('map-hud'),
                      placement: next,
                      done: snapshot?.doneCount ?? 0,
                      total: snapshot?.totalCheckpoints ?? 0,
                      onScan: onScan,
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _LocationChip(controller: controller),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _MapControls(controller: controller),
                    ],
                  ),
                  if (controller.satelliteLoading) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GlassCard(
                        blurSigma: 6,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Memuat citra…',
                              style: TextStyle(
                                color: glass.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (controller.layer != MapLayer.schematic &&
                      controller.satelliteUnavailable &&
                      !controller.satelliteLoading) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GlassCard(
                        blurSigma: 6,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cloud_off_outlined,
                              size: 13,
                              color: glass.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Citra tidak tersedia · memakai skema',
                              style: TextStyle(
                                color: glass.textMuted,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (controller.showLegend) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: const MapLegend(),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (unplacedCheckpoints > 0)
              Positioned(
                left: 12,
                bottom: controller.selected != null ? 190 : 12,
                child: ActionChip(
                  avatar: Icon(Icons.location_off_outlined,
                      size: 16, color: glass.warning),
                  label: Text(
                    '$unplacedCheckpoints checkpoint belum ada di peta',
                    style: TextStyle(color: glass.textSecondary, fontSize: 11),
                  ),
                  onPressed: () => _showUnplaced(context, snapshot!),
                ),
              ),

            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: controller.selected == null
                  ? const SizedBox.shrink()
                  : MapInspectorCard(
                      placement: controller.selected!,
                      hasActiveRound: snapshot?.hasActiveRound ?? false,
                      onScan: onScan,
                      onOpenIncident: onOpenIncident,
                      onOpenCheckpointDetail: onOpenCheckpointDetail,
                      onClose: () => controller.selectMarker(null),
                    ),
            ),

            Positioned(
              left: 60,
              right: 12,
              bottom: (controller.selected != null ? 190 : 12) +
                  (unplacedCheckpoints > 0 ? 56 : 0),
              child: controller.gestureHintVisible
                  ? _GestureHint(controller: controller)
                  : const SizedBox.shrink(),
            ),

            Positioned(
              left: 12,
              bottom: (controller.selected != null ? 190 : 12) +
                  (unplacedCheckpoints > 0 ? 56 : 0),
              child: FloatingActionButton.small(
                heroTag: 'report-incident',
                tooltip: 'Laporkan insiden',
                onPressed: onReportIncident,
                backgroundColor: glass.dangerBg,
                foregroundColor: glass.danger,
                child: const Icon(Icons.add_alert_outlined),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showUnplaced(BuildContext context, MapSnapshot snapshot) {
    final glass = GlassColors.of(context);
    final items = snapshot.unplaced
        .where((u) => u.type == MapMarkerType.checkpoint)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: glass.sheet,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Checkpoint tanpa lokasi peta',
                style: TextStyle(
                  color: glass.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${item.label}',
                    style: TextStyle(color: glass.textSecondary, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Atur lokasi checkpoint di dashboard agar muncul di peta.',
                style: TextStyle(color: glass.textMuted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GestureHint extends StatelessWidget {
  const _GestureHint({required this.controller});

  final SiteMapController controller;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return GlassCard(
      blurSigma: 6,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(
        children: [
          Icon(Icons.gesture, size: 15, color: glass.accentText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Geser 1 jari: pindah · Cubit/putar 2 jari: zoom & rotasi · '
              'Geser vertikal 2 jari: 2D–3D',
              style: TextStyle(color: glass.textMuted, fontSize: 10.5),
            ),
          ),
          IconButton(
            tooltip: 'Tutup panduan',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: EdgeInsets.zero,
            onPressed: controller.dismissGestureHint,
            icon: Icon(Icons.close, size: 14, color: glass.textMuted),
          ),
        ],
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({required this.controller});

  final SiteMapController controller;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final hasPosition = controller.guardPosition != null;
    final hasPlan = controller.guardPlan != null;
    final label = hasPosition
        ? hasPlan
            ? 'Lokasi aktif'
            : 'Di luar area peta'
        : 'Lokasi belum aktif';
    final color = hasPlan
        ? glass.success
        : hasPosition
            ? glass.warning
            : glass.textMuted;

    return ActionChip(
      avatar: Icon(
        hasPlan ? Icons.my_location : Icons.location_off_outlined,
        size: 16,
        color: color,
      ),
      label: Text(
        label,
        style: TextStyle(color: color, fontSize: 10.5),
      ),
      onPressed: controller.focusOnGuard,
    );
  }
}

class _MapControls extends StatefulWidget {
  const _MapControls({required this.controller});

  final SiteMapController controller;

  @override
  State<_MapControls> createState() => _MapControlsState();
}

class _MapControlsState extends State<_MapControls> {
  // Di layar hanya satu tombol; panel penuh baru muncul saat ditekan.
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final controller = widget.controller;

    Widget button({
      required String tooltip,
      required IconData icon,
      required VoidCallback onPressed,
      bool active = true,
    }) =>
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 18),
          color: active ? glass.accentText : glass.textMuted,
          visualDensity: VisualDensity.compact,
        );

    if (!_expanded) {
      return GlassCard(
        padding: const EdgeInsets.all(4),
        blurSigma: 6,
        child: IconButton(
          tooltip: 'Kontrol peta',
          onPressed: () => setState(() => _expanded = true),
          icon: const Icon(Icons.tune, size: 18),
          color: glass.accentText,
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    final layerIcon = switch (controller.layer) {
      MapLayer.schematic => Icons.map_outlined,
      MapLayer.satellite => Icons.satellite_alt_outlined,
      MapLayer.terrain => Icons.map_outlined,
    };
    final layerName = switch (controller.layer) {
      MapLayer.schematic => 'Skema',
      MapLayer.satellite => 'Satelit',
      MapLayer.terrain => 'Transport',
    };

    return GlassCard(
      padding: const EdgeInsets.all(4),
      blurSigma: 6,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            tooltip: 'Tutup kontrol',
            icon: Icons.tune,
            onPressed: () => setState(() => _expanded = false),
          ),
          button(
            tooltip: controller.camera.is3D ? 'Tampilan 2D' : 'Tampilan 3D',
            icon: controller.camera.is3D ? Icons.map_outlined : Icons.view_in_ar,
            onPressed: controller.toggleProjection,
          ),
          button(
            tooltip: 'Lapisan: $layerName',
            icon: layerIcon,
            onPressed: controller.toggleLayer,
            active: controller.layer != MapLayer.schematic,
          ),
          if (controller.layer != MapLayer.schematic)
            button(
              tooltip:
                  controller.showDesign ? 'Sembunyikan skema' : 'Tampilkan skema',
              icon: controller.showDesign
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              onPressed: controller.toggleDesign,
              active: controller.showDesign,
            ),
          button(
            tooltip:
                controller.showMarkers ? 'Sembunyikan titik' : 'Tampilkan titik',
            icon:
                controller.showMarkers ? Icons.place : Icons.place_outlined,
            onPressed: controller.toggleMarkers,
            active: controller.showMarkers,
          ),
          button(
            tooltip: controller.showLegend
                ? 'Sembunyikan legenda'
                : 'Tampilkan legenda',
            icon: Icons.legend_toggle,
            onPressed: controller.toggleLegend,
            active: controller.showLegend,
          ),
          button(
            tooltip: 'Fokus ke lokasi saya',
            icon: Icons.my_location,
            onPressed: controller.focusOnGuard,
          ),
          button(
            tooltip: 'Atur ulang peta',
            icon: Icons.center_focus_strong,
            onPressed: controller.resetCamera,
          ),
        ],
      ),
    );
  }
}
