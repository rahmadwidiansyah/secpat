import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('layout TVRI lengkap dan sesuai desain', () async {
    final raw = await rootBundle.loadString('assets/map/tvri_jateng_site.json');
    final layout = SiteLayout.parse(raw);

    expect(layout.id, 'tvri-jateng');
    expect(layout.buildings.length, 22);
    expect(layout.checkpointAnchors.length, 8);
    expect(layout.roads.length, 5);
    expect(layout.plazas.length, 1);
    expect(layout.flag, isNotNull);
    expect(layout.tower, isNotNull);
    expect(layout.geo, isNotNull);
    expect(layout.bounds.minX, lessThan(0));
    expect(
      layout.buildings.map((b) => b.id),
      containsAll(['STUDIO', 'GPO', 'MUSEUM', 'BADMINTON']),
    );
    expect(layout.buildings.map((b) => b.id), isNot(contains('STUDIO_LOBBY')));
    expect(layout.buildings.map((b) => b.id), isNot(contains('GPO_LOBBY')));

    final panggung = layout.buildings.firstWhere((b) => b.id == 'PANGGUNG');
    expect(panggung.rotation, closeTo(-math.pi / 6, 0.001));
  });

  test('lobi Studio dan GPO berada di dalam footprint gedung induk', () async {
    final layout = SiteLayout.parse(
      await rootBundle.loadString('assets/map/tvri_jateng_site.json'),
    );
    final studio = layout.buildings.firstWhere((b) => b.id == 'STUDIO');
    final gpo = layout.buildings.firstWhere((b) => b.id == 'GPO');

    expect(studio.parts, isEmpty);
    expect(gpo.parts, isEmpty);

    final lobby = layout.checkpointAnchors.firstWhere(
      (a) => a.code == 'CP-STD-LOBBY',
    );
    expect(studio.footprint.contains(lobby.plan), isTrue);
    final gpoLobby = layout.checkpointAnchors.firstWhere(
      (a) => a.code == 'CP-GPO-LOBBY',
    );
    expect(gpo.footprint.contains(gpoLobby.plan), isTrue);
    expect(gpo.w, 50.2);
    expect(gpo.d, 87.1);

    final gor = layout.buildings.firstWhere((b) => b.id == 'BADMINTON');
    expect(gor.parts, isEmpty);
    expect(gor.w, 52.9);
    expect(gor.d, 62.2);
    final gorAnchor = layout.checkpointAnchors.firstWhere(
      (a) => a.code == 'CP-GOR-INDOOR',
    );
    expect(gor.footprint.contains(gorAnchor.plan), isTrue);
  });

  test('pos satpam punya dua bangunan di kiri-kanan jalan', () async {
    final layout = SiteLayout.parse(
      await rootBundle.loadString('assets/map/tvri_jateng_site.json'),
    );
    final pos = layout.buildings.firstWhere((b) => b.id == 'POS_SATPAM');

    expect(pos.parts, hasLength(1));
    expect(pos.parts.single.x, isNot(closeTo(pos.x, 1)));
    expect(pos.parts.single.w, pos.w);
    expect(pos.parts.single.d, pos.d);
  });

  test('semua bangunan TVRI punya alias yang bisa dicocokkan', () async {
    final layout = SiteLayout.parse(
      await rootBundle.loadString('assets/map/tvri_jateng_site.json'),
    );

    for (final building in layout.buildings) {
      expect(building.aliases, isNotEmpty, reason: building.id);
      expect(building.w, greaterThan(0), reason: building.id);
      expect(building.d, greaterThan(0), reason: building.id);
    }
  });

  test('layout demo mencakup 8 kode checkpoint seeder', () async {
    final raw = await rootBundle.loadString('assets/map/demo_utama_site.json');
    final layout = SiteLayout.parse(raw);

    expect(layout.id, 'demo-utama');
    expect(layout.buildings.length, 2);
    expect(
      layout.checkpointAnchors.map((a) => a.code).toSet(),
      {
        'CP-U1-LOBBY',
        'CP-U1-PINTU',
        'CP-U2-LIFT',
        'CP-U2-ATAP',
        'CP-P1-GERBANG',
        'CP-P1-RAMP',
        'CP-P2-BASEMENT',
        'CP-P2-POS',
      },
    );
  });
}
