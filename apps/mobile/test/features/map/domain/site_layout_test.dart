import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';

void main() {
  const json = '''
  {"id":"t","title":"T","subtitle":"S",
   "geo":{"lat0":-7.0,"latPerX":0,"latPerY":-0.000004,"lng0":110.0,"lngPerX":0.000004,"lngPerY":0},
   "bounds":{"minX":-10,"minY":-10,"maxX":10,"maxY":10},
   "buildings":[{"id":"B","name":"Gedung B","sub":"x","x":1,"y":2,"w":4,"d":6,"h":8,
                 "style":"office","aliases":["b"],"zones":["Z1"]}],
   "tower":{"x":0,"y":0,"h":10,"name":"Tower"},
   "plazas":[[[0,0],[1,0],[1,1]]],
   "roads":[[[0,0],[2,2]]],
   "flag":{"x":1,"y":1},
   "checkpointAnchors":[{"code":"CP-1","name":"Pos","x":3,"y":4}]}''';

  test('mem-parse semua bagian layout', () {
    final layout = SiteLayout.parse(json);

    expect(layout.id, 't');
    expect(layout.title, 'T');
    expect(layout.subtitle, 'S');
    expect(layout.buildings.single.footprint, const Rect.fromLTRB(-1, -1, 3, 5));
    expect(layout.buildings.single.zones, ['Z1']);
    expect(layout.checkpointAnchors.single.plan, const Offset(3, 4));
    expect(layout.roads.single.length, 2);
    expect(layout.plazas.single.length, 3);
    expect(layout.tower?.name, 'Tower');
    expect(layout.flag, const Offset(1, 1));
    expect(layout.isSchematic, isFalse);
  });

  test('menolak JSON tanpa id atau bounds', () {
    expect(() => SiteLayout.parse('{"title":"T"}'), throwsFormatException);
    expect(
      () => SiteLayout.parse('{"id":"t","title":"T"}'),
      throwsFormatException,
    );
  });

  test('koleksi opsional menjadi daftar kosong', () {
    final layout = SiteLayout.parse(
      '{"id":"t","title":"T","bounds":{"minX":0,"minY":0,"maxX":1,"maxY":1}}',
    );

    expect(layout.plazas, isEmpty);
    expect(layout.roads, isEmpty);
    expect(layout.buildings, isEmpty);
    expect(layout.checkpointAnchors, isEmpty);
    expect(layout.tower, isNull);
    expect(layout.flag, isNull);
    expect(layout.geo, isNull);
  });

  test('bounds tahu apakah titik rencana berada di dalam kompleks', () {
    final layout = SiteLayout.parse(
      '{"id":"t","title":"T","bounds":{"minX":-1,"minY":-2,"maxX":3,"maxY":4}}',
    );

    expect(layout.bounds.contains(const Offset(0, 0)), isTrue);
    expect(layout.bounds.contains(const Offset(-1, 4)), isTrue);
    expect(layout.bounds.contains(const Offset(5, 0)), isFalse);
  });
}
