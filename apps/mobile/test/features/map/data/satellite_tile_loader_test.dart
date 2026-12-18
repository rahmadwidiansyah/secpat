import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/map/data/satellite_tile_loader.dart';
import 'package:secpat_mobile/features/map/domain/site_layout.dart';

const _pngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

class _FakeTileAdapter implements HttpClientAdapter {
  _FakeTileAdapter(this.bytes);

  final Uint8List bytes;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: {Headers.contentTypeHeader: ['image/png']},
    );
  }

  @override
  void close({bool force = false}) {}
}

SiteLayout _layout() => SiteLayout(
      id: 'geo',
      title: 'Geo',
      subtitle: '',
      bounds: const PlanBounds(minX: -50, minY: -50, maxX: 50, maxY: 50),
      geo: const GeoTransform(
        lat0: -7.0389,
        latPerX: 9.7e-8,
        latPerY: 9.7e-8,
        lng0: 110.4875,
        lngPerX: 9.7e-8,
        lngPerY: -9.7e-8,
      ),
      tower: const SiteTower(x: 0, y: 0, h: 10, name: 'Tower'),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tile citra yang diterima di-decode dan dipetakan ke ruang denah', () async {
    final adapter = _FakeTileAdapter(base64Decode(_pngBase64));
    final dio = Dio()..httpClientAdapter = adapter;
    final loader = SatelliteTileLoader(dio: dio, maxTiles: 2);

    final tiles = await loader.load(_layout());

    expect(adapter.calls, greaterThan(0));
    expect(tiles, isNotEmpty);
    expect(loader.hasTiles, isTrue);
    expect(tiles.first.image.width, 1);
    expect(tiles.first.topLeft, isNot(tiles.first.topRight));
  });

  test('latar konteks kota dimuat terpisah dan berada di luar compound', () async {
    final adapter = _FakeTileAdapter(base64Decode(_pngBase64));
    final dio = Dio()..httpClientAdapter = adapter;
    final loader = SatelliteTileLoader(
      dio: dio,
      maxTiles: 2,
      contextMaxTiles: 4,
    );

    final compound = await loader.load(_layout());
    final context = await loader.loadContext(_layout());

    expect(compound, isNotEmpty);
    expect(context, isNotEmpty);
    expect(context.length, lessThanOrEqualTo(4));

    final compoundCorners = compound.map((t) => t.topLeft).toSet();
    expect(context.any((t) => !compoundCorners.contains(t.topLeft)), isTrue);
    // Tile konteks memakai zoom lebih rendah, jadi menutupi area yang jauh
    // lebih luas daripada compound kecil di _layout().
    expect(
      context.any((t) => t.planBounds.center.distance > 500),
      isTrue,
    );
    expect(loader.tiles.length, compound.length + context.length);
  });
}
