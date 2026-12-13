import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/layout_selector.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';

SiteLayout _layout(
  String id,
  List<SiteBuilding> buildings, {
  List<CheckpointAnchor> anchors = const [],
}) =>
    SiteLayout(
      id: id,
      title: id,
      subtitle: '',
      bounds: const PlanBounds(minX: -300, minY: -300, maxX: 300, maxY: 300),
      buildings: buildings,
      checkpointAnchors: anchors,
    );

SiteBuilding _building(String id, List<String> aliases) => SiteBuilding(
      id: id,
      name: id,
      x: 0,
      y: 0,
      w: 10,
      d: 10,
      h: 10,
      aliases: aliases,
    );

CheckpointAnchor _anchor(String code, String name) =>
    CheckpointAnchor(code: code, name: name, x: 0, y: 0);

void main() {
  final tvri = _layout(
    'tvri-jateng',
    [
      _building('STUDIO', ['studio utama', 'studio', 'lobby utama']),
      _building('GPO', ['gpo']),
    ],
    anchors: [_anchor('CP-POS-UTAMA', 'Pos Satpam & Gerbang')],
  );
  final demo = _layout(
    'demo-utama',
    [
      _building('UTAMA', ['gedung utama', 'lantai 1']),
      _building('PARKIR', ['gedung parkir', 'parkir 1']),
    ],
    anchors: [_anchor('CP-U1-LOBBY', 'Lobby Utama')],
  );

  test('nama TVRI memilih layout TVRI', () {
    final picked = selectLayout(
      layouts: [demo, tvri],
      buildings: const [],
      knownNames: {'Studio Utama', 'Gedung GPO', 'CP-POS-UTAMA'},
    );

    expect(picked.id, 'tvri-jateng');
  });

  test('nama seeder memilih layout demo', () {
    final picked = selectLayout(
      layouts: [demo, tvri],
      buildings: const [],
      knownNames: {'Gedung Utama', 'Lantai 1', 'Parkir 1', 'CP-U1-LOBBY'},
    );

    expect(picked.id, 'demo-utama');
  });

  test('nama asing jatuh ke skematik otomatis', () {
    final picked = selectLayout(
      layouts: [demo, tvri],
      buildings: const [BuildingNode(id: 'b1', name: 'Gedung X')],
      knownNames: {'Gedung X'},
    );

    expect(picked.isSchematic, isTrue);
    expect(picked.buildings.single.name, 'Gedung X');
    expect(picked.geo, isNull);
  });

  test('satu kecocokan tidak cukup untuk memilih layout', () {
    final picked = selectLayout(
      layouts: [tvri],
      buildings: const [],
      knownNames: {'Gedung GPO'},
    );

    expect(picked.isSchematic, isTrue);
  });

  test('skematik menata gedung di grid tanpa tumpang tindih', () {
    final picked = buildSchematicLayout(const [
      BuildingNode(id: 'a', name: 'A'),
      BuildingNode(id: 'b', name: 'B'),
      BuildingNode(id: 'c', name: 'C'),
      BuildingNode(id: 'd', name: 'D'),
      BuildingNode(id: 'e', name: 'E'),
    ]);

    final rects = picked.buildings.map((b) => b.footprint).toList();
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i vs $j');
      }
    }
  });

  test('normalisasi nama menyatukan ejaan', () {
    expect(normalizeSiteName('Gedung  Pos Satpam & Gerbang!'), 'gedung pos satpam dan gerbang');
    expect(normalizeSiteName('CP-U1-LOBBY'), 'cp u1 lobby');
  });

  test('skematik menghormati bounds untuk jumlah gedung besar', () {
    final picked = buildSchematicLayout([
      for (var i = 0; i < 9; i++) BuildingNode(id: '$i', name: 'Gedung $i'),
    ]);

    for (final building in picked.buildings) {
      expect(
        picked.bounds.contains(building.center),
        isTrue,
        reason: building.id,
      );
    }
  });
}
