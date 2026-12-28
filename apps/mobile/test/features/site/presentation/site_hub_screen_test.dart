import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';
import 'package:secpat_mobile/features/site/presentation/screens/site_hub_screen.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('hub menampilkan judul lokasi dan zona per gedung',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: const SiteHubScreen(
        layout: SiteLayout(
          id: 'tvri-jateng',
          title: 'TVRI Stasiun Jawa Tengah',
          subtitle: 'Jl. Pucanggading',
          bounds: PlanBounds(minX: -1, minY: -1, maxX: 1, maxY: 1),
        ),
        buildings: [
          SiteHubBuilding(
            name: 'Gedung Studio Utama',
            zones: [
              SiteHubZone(name: 'Lantai 1', checkpointCount: 2),
              SiteHubZone(name: 'Lantai 2', checkpointCount: 1),
            ],
          ),
        ],
      ),
    ));

    expect(find.text('TVRI Stasiun Jawa Tengah'), findsOneWidget);
    expect(find.text('Lantai 1 · 2 checkpoint'), findsOneWidget);
    expect(find.text('Lantai 2 · 1 checkpoint'), findsOneWidget);
    expect(find.text('Lantai 1'), findsNothing);
    expect(find.text('2 checkpoint'), findsNothing);
    expect(find.text('Adat istiadat'), findsNothing);
  });
}
