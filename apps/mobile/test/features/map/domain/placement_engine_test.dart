import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/domain/map_models.dart';
import 'package:secpat_mobile/features/map/domain/placement_engine.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';

const _geo = GeoTransform(
  lat0: -7.0388978,
  latPerX: 9.7144e-8,
  latPerY: -3.69379e-6,
  lng0: 110.487450,
  lngPerX: 3.81368e-6,
  lngPerY: -6.14977e-8,
);

SiteLayout _layout({bool withGeo = true}) => SiteLayout(
      id: 'test',
      title: 'Test',
      subtitle: '',
      geo: withGeo ? _geo : null,
      bounds: const PlanBounds(minX: -200, minY: -200, maxX: 200, maxY: 200),
      buildings: const [
        SiteBuilding(
          id: 'STUDIO',
          name: 'Gedung Studio Utama',
          x: 0,
          y: 0,
          w: 100,
          d: 100,
          h: 40,
          aliases: ['studio', 'gedung studio utama'],
          zones: ['Lantai 1'],
        ),
      ],
      checkpointAnchors: const [
        CheckpointAnchor(
          code: 'CP-POS-UTAMA',
          name: 'Pos Satpam & Gerbang',
          x: 10,
          y: 20,
        ),
      ],
    );

PlacementResult _place({
  List<CheckpointMapRow> checkpoints = const [],
  List<IncidentMapRow> incidents = const [],
  SiteLayout? layout,
  Set<String> done = const {},
  String? next,
}) =>
    placeMarkers(
      checkpoints: checkpoints,
      incidents: incidents,
      layout: layout ?? _layout(),
      doneCheckpointIds: done,
      nextCheckpointId: next,
    );

void main() {
  test('GPS di dalam kompleks dipakai lebih dulu', () {
    final result = _place(
      checkpoints: [
        const CheckpointMapRow(
          id: 'c1',
          code: 'CP-X',
          name: 'X',
          latitude: -7.0388978,
          longitude: 110.487450,
        ),
      ],
    );

    expect(result.placed.single.source, PlacementSource.gps);
    expect(result.placed.single.plan.dx, closeTo(0, 0.5));
    expect(result.placed.single.plan.dy, closeTo(0, 0.5));
  });

  test('GPS di luar batas kompleks diabaikan', () {
    final result = _place(
      checkpoints: [
        const CheckpointMapRow(
          id: 'c1',
          code: 'ZZ',
          name: 'ZZ',
          latitude: -7.0,
          longitude: 110.5,
        ),
      ],
    );

    expect(result.placed, isEmpty);
    expect(result.unplaced.single.id, 'c1');
  });

  test('anchor dipakai saat GPS kosong, berdasarkan kode', () {
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(id: 'c1', code: 'cp-pos-utama', name: 'Apa saja'),
      ],
    );

    expect(result.placed.single.source, PlacementSource.anchor);
    expect(result.placed.single.plan, const Offset(10, 20));
  });

  test('anchor juga dicocokkan lewat nama', () {
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(
          id: 'c1',
          code: 'CP-Z',
          name: 'pos satpam & gerbang',
        ),
      ],
    );

    expect(result.placed.single.source, PlacementSource.anchor);
    expect(result.placed.single.plan, const Offset(10, 20));
  });

  test('gedung cocok menaruh pin di dalam footprint dengan offset berbeda', () {
    final layout = _layout();
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(
          id: 'c1',
          code: 'A',
          name: 'A',
          buildingName: 'Gedung Studio Utama',
        ),
        CheckpointMapRow(
          id: 'c2',
          code: 'B',
          name: 'B',
          buildingName: 'Gedung Studio Utama',
        ),
      ],
      layout: layout,
    );

    expect(result.placed.every((p) => p.source == PlacementSource.approximate), isTrue);
    expect(
      result.placed.every((p) => layout.buildings.single.footprint.contains(p.plan)),
      isTrue,
    );
    expect(result.placed[0].plan, isNot(result.placed[1].plan));
  });

  test('nama zona juga menaruh pin di gedungnya', () {
    final layout = _layout();
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(id: 'c1', code: 'A', name: 'A', zoneName: 'Lantai 1'),
      ],
      layout: layout,
    );

    expect(result.placed.single.source, PlacementSource.approximate);
    expect(layout.buildings.single.footprint.contains(result.placed.single.plan), isTrue);
  });

  test('tanpa GPS, anchor, atau gedung: tidak digambar', () {
    final result = _place(
      checkpoints: const [CheckpointMapRow(id: 'c1', code: 'ZZ', name: 'ZZ')],
    );

    expect(result.placed, isEmpty);
    expect(result.unplaced.single.id, 'c1');
    expect(result.unplaced.single.reason, 'Tanpa lokasi');
  });

  test('insiden memakai lokasi checkpoint-nya', () {
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(id: 'c1', code: 'CP-POS-UTAMA', name: 'Pos'),
      ],
      incidents: const [
        IncidentMapRow(
          id: 'i1',
          title: 'Lampu mati',
          status: 'submitted',
          checkpointId: 'c1',
        ),
      ],
    );

    final incident = result.placed.singleWhere((p) => p.type == MapMarkerType.incident);
    expect(incident.plan, const Offset(10, 20));
    expect(incident.source, PlacementSource.anchor);
  });

  test('insiden memakai zonanya sendiri saat tanpa GPS dan checkpoint', () {
    final layout = _layout();
    final result = _place(
      incidents: const [
        IncidentMapRow(
          id: 'i1',
          title: 'Pintu rusak',
          status: 'submitted',
          zoneName: 'Lantai 1',
        ),
      ],
      layout: layout,
    );

    expect(result.placed.single.source, PlacementSource.approximate);
    expect(layout.buildings.single.footprint.contains(result.placed.single.plan), isTrue);
  });

  test('layout skematik tidak memakai GPS', () {
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(
          id: 'c1',
          code: 'ZZ',
          name: 'ZZ',
          latitude: -7.0388978,
          longitude: 110.487450,
        ),
      ],
      layout: _layout(withGeo: false),
    );

    expect(result.placed, isEmpty);
    expect(result.unplaced.single.id, 'c1');
  });

  test('selesai dan berikutnya ditandai dari status putaran', () {
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(id: 'c1', code: 'CP-POS-UTAMA', name: 'Pos'),
        CheckpointMapRow(id: 'c2', code: 'CP-X', name: 'X', buildingName: 'studio'),
      ],
      done: const {'c1'},
      next: 'c2',
    );

    expect(result.placed[0].isDone, isTrue);
    expect(result.placed[0].isNext, isFalse);
    expect(result.placed[1].isNext, isTrue);
  });

  test('insiden darurat ditandai urgent', () {
    final result = _place(
      incidents: const [
        IncidentMapRow(
          id: 'i1',
          title: 'Kebakaran',
          status: 'submitted',
          isUrgent: true,
          buildingName: 'studio',
        ),
      ],
    );

    expect(result.placed.single.isUrgent, isTrue);
  });

  test('urutan placed stabil: checkpoint dulu, lalu insiden', () {
    final result = _place(
      checkpoints: const [
        CheckpointMapRow(id: 'c1', code: 'CP-POS-UTAMA', name: 'Pos'),
      ],
      incidents: const [
        IncidentMapRow(
          id: 'i1',
          title: 'T',
          status: 'submitted',
          buildingName: 'studio',
        ),
      ],
    );

    expect(
      result.placed.map((p) => p.type),
      [MapMarkerType.checkpoint, MapMarkerType.incident],
    );
  });
}
