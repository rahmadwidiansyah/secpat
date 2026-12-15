import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/map/presentation/screens/map_tab.dart';
import 'package:secpat_mobile/features/map/presentation/site_map_controller.dart';

MapSnapshot _snapshot({bool withNext = true, int unplaced = 0}) => MapSnapshot(
      layout: const SiteLayout(
        id: 'test',
        title: 'Test',
        subtitle: '',
        bounds: PlanBounds(minX: -200, minY: -200, maxX: 200, maxY: 200),
        buildings: [
          SiteBuilding(
            id: 'STUDIO',
            name: 'Gedung Studio Utama',
            x: 0,
            y: 0,
            w: 100,
            d: 100,
            h: 40,
            aliases: ['studio'],
          ),
        ],
      ),
      placements: [
        MapPlacement(
          type: MapMarkerType.checkpoint,
          id: 'c1',
          code: 'CP-POS-UTAMA',
          label: 'CP-POS-UTAMA · Pos Satpam',
          plan: const Offset(10, 20),
          source: PlacementSource.anchor,
          isNext: withNext,
          order: 1,
        ),
        const MapPlacement(
          type: MapMarkerType.checkpoint,
          id: 'c2',
          code: 'CP-GPO',
          label: 'CP-GPO · GPO',
          plan: Offset(-40, -20),
          source: PlacementSource.approximate,
          isDone: true,
          order: 2,
        ),
      ],
      unplaced: [
        for (var i = 0; i < unplaced; i++)
          UnplacedItem(
            id: 'u$i',
            label: 'CP-X$i',
            type: MapMarkerType.checkpoint,
            reason: 'Tanpa lokasi',
          ),
      ],
      totalCheckpoints: 4,
      hasActiveRound: true,
    );

Widget _wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(body: SizedBox(width: 400, height: 700, child: child)),
    );

MapTab _tab(SiteMapController controller) => MapTab(
      controller: controller,
      onScan: (_) {},
      onOpenIncident: (_) {},
      onOpenCheckpointDetail: (_) {},
      onReportIncident: () {},
    );

void main() {
  testWidgets('kontrol utama bisa ditekan dan mengubah kamera', (tester) async {
    final controller = SiteMapController.forTesting(_snapshot());
    await tester.pumpWidget(_wrap(_tab(controller)));

    // Shortcut tersembunyi di balik satu tombol sampai dibuka.
    expect(find.byTooltip('Tampilan 2D'), findsNothing);
    await tester.tap(find.byTooltip('Kontrol peta'));
    await tester.pump();

    await tester.tap(find.byTooltip('Tampilan 2D'));
    await tester.pump();
    expect(controller.camera.is3D, isFalse);

    await tester.tap(find.byTooltip('Sembunyikan titik'));
    await tester.pump();
    expect(controller.showMarkers, isFalse);

    controller.zoomBy(2);
    await tester.pump();
    final zoomed = controller.camera.zoom;

    await tester.tap(find.byTooltip('Atur ulang peta'));
    await tester.pump();
    expect(controller.camera.zoom, isNot(zoomed));
  });

  testWidgets('mengetuk pin membuka inspector, bukan modal', (tester) async {
    final controller = SiteMapController.forTesting(_snapshot());
    await tester.pumpWidget(_wrap(_tab(controller)));

    final hit = controller.debugHits
        .firstWhere((h) => h.type == MapMarkerType.checkpoint && h.id == 'c1');
    await tester.tapAt(hit.screen);
    await tester.pump();

    expect(find.textContaining('CP-POS-UTAMA'), findsWidgets);
    expect(find.text('Scan checkpoint'), findsOneWidget);
    expect(find.byType(ModalBottomSheetRoute), findsNothing);
  });

  testWidgets('legenda tersembunyi secara default dan bisa ditampilkan', (
    tester,
  ) async {
    final controller = SiteMapController.forTesting(_snapshot());
    await tester.pumpWidget(_wrap(_tab(controller)));

    // Legenda tidak menempel di atas peta sampai diminta.
    expect(find.text('Legenda'), findsNothing);
    expect(find.byKey(const ValueKey('map-hud')), findsOneWidget);

    await tester.tap(find.byTooltip('Kontrol peta'));
    await tester.pump();

    await tester.tap(find.byTooltip('Tampilkan legenda'));
    await tester.pump();

    expect(find.text('Legenda'), findsOneWidget);
    expect(find.text('Checkpoint selesai'), findsOneWidget);
    expect(find.byKey(const ValueKey('map-hud')), findsOneWidget);

    await tester.tap(find.byTooltip('Sembunyikan legenda'));
    await tester.pump();
    expect(find.text('Legenda'), findsNothing);
  });

  testWidgets('pin tanpa lokasi muncul di chip belum ada di peta', (tester) async {
    final controller = SiteMapController.forTesting(_snapshot(unplaced: 1));
    await tester.pumpWidget(_wrap(_tab(controller)));

    expect(find.textContaining('1 checkpoint belum ada di peta'), findsOneWidget);

    await tester.tap(find.textContaining('1 checkpoint belum ada di peta'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Atur lokasi checkpoint di dashboard'),
      findsOneWidget,
    );
  });

  testWidgets('tanpa izin GPS tetap merender peta tanpa beacon', (tester) async {
    final controller = SiteMapController.forTesting(_snapshot());
    await tester.pumpWidget(_wrap(_tab(controller)));
    await tester.pump();

    expect(controller.guardPosition, isNull);
    expect(controller.guardPlan, isNull);
    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('HUD menyembunyikan diri saat tidak ada checkpoint berikutnya',
      (tester) async {
    final controller = SiteMapController.forTesting(_snapshot(withNext: false));
    await tester.pumpWidget(_wrap(_tab(controller)));

    expect(find.byKey(const ValueKey('map-hud')), findsNothing);
  });
}
