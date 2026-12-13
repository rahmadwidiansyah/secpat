import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('layout TVRI lengkap dan sesuai desain', () async {
    final raw = await rootBundle.loadString('assets/map/tvri_jateng_site.json');
    final layout = SiteLayout.parse(raw);

    expect(layout.id, 'tvri-jateng');
    expect(layout.buildings.length, 14);
    expect(layout.checkpointAnchors.length, 8);
    expect(layout.roads.length, 7);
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
  });

  test('lobi Studio dan GPO menyatu sebagai sayap gedung induk', () async {
    final layout = SiteLayout.parse(
      await rootBundle.loadString('assets/map/tvri_jateng_site.json'),
    );
    final studio = layout.buildings.firstWhere((b) => b.id == 'STUDIO');
    final gpo = layout.buildings.firstWhere((b) => b.id == 'GPO');

    expect(studio.parts, hasLength(1));
    expect(gpo.parts, hasLength(1));
    expect(studio.parts.single.h, 20);
    expect(studio.parts.single.footprint.width, 36);
    expect(studio.parts.single.footprint.height, 18);
    expect(gpo.parts.single.h, 20);
    expect(gpo.parts.single.footprint.width, 11);
    expect(gpo.parts.single.footprint.height, 20);

    final lobby = layout.checkpointAnchors.firstWhere(
      (a) => a.code == 'CP-STD-LOBBY',
    );
    expect(studio.parts.single.footprint.contains(lobby.plan), isTrue);
    final gpoLobby = layout.checkpointAnchors.firstWhere(
      (a) => a.code == 'CP-GPO-LOBBY',
    );
    expect(gpo.parts.single.footprint.contains(gpoLobby.plan), isTrue);
    expect(gpo.w, 28);
    expect(gpo.d, 94);

    final gor = layout.buildings.firstWhere((b) => b.id == 'BADMINTON');
    expect(gor.parts, hasLength(1));
    expect(gor.parts.single.footprint.width, 40);
    expect(gor.parts.single.footprint.height, 24);
    expect(gor.w, 62);
    expect(gor.d, 56);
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
