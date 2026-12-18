import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:secpat_mobile/core/emergency/emergency_call_helper.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/presentation/widgets/incident_photo_section.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/take_checkpoint_photo_usecase.dart';

Uint8List _tinyJpeg() =>
    Uint8List.fromList(img.encodeJpg(img.Image(width: 2, height: 2)));

/// Fake [TakeCheckpointPhotoUseCase] tanpa I/O, mengembalikan [CapturedMedia]
/// siap pakai. Menghindari I/O file asli di zona fake-async widget test.
class _FakeTakePhoto extends TakeCheckpointPhotoUseCase {
  final CapturedMedia result;

  _FakeTakePhoto(this.result);

  @override
  Future<CapturedMedia> call({
    required Uint8List bytes,
    required double latitude,
    required double longitude,
    double? accuracy,
    DateTime? capturedAt,
    String subdirectory = 'media',
  }) async {
    return result;
  }
}

CapturedMedia _capturedMedia() => CapturedMedia(
      path: '/tmp/secpat_fake_incident_photo.jpg',
      sha256: 'fake-sha256',
      sizeBytes: 2048,
    );

void main() {
  late List<IncidentPhotoParams> lastChanged;

  setUp(() {
    lastChanged = [];
  });

  group('IncidentPhotoSection', () {
    testWidgets('ambil foto menghasilkan IncidentPhotoParams via onPhotosChanged',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: IncidentPhotoSection(
            onPhotosChanged: (photos) => lastChanged = photos,
            capturePhoto: (context) async => _tinyJpeg(),
            getGps: () async =>
                const IncidentGpsInfo(latitude: -6.2, longitude: 106.8),
            takePhoto: _FakeTakePhoto(_capturedMedia()),
          ),
        ),
      ));

      expect(find.text('Ambil Foto'), findsOneWidget);

      await tester.tap(find.text('Ambil Foto'));
      await tester.pump();
      await tester.pump();

      expect(lastChanged, hasLength(1));
      final photo = lastChanged.single;
      expect(photo.fileSize, greaterThan(0));
      expect(photo.sha256, 'fake-sha256');
      expect(photo.filePath, '/tmp/secpat_fake_incident_photo.jpg');
    });

    testWidgets('hapus foto mengurangi daftar', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: IncidentPhotoSection(
            onPhotosChanged: (photos) => lastChanged = photos,
            capturePhoto: (context) async => _tinyJpeg(),
            getGps: () async =>
                const IncidentGpsInfo(latitude: -6.2, longitude: 106.8),
            takePhoto: _FakeTakePhoto(_capturedMedia()),
          ),
        ),
      ));

      await tester.tap(find.text('Ambil Foto'));
      await tester.pump();
      await tester.pump();
      expect(lastChanged, hasLength(1));
      expect(find.byIcon(Icons.delete), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pump();

      expect(lastChanged, isEmpty);
    });

    testWidgets('maks foto: tombol ambil nonaktif saat mencapai maxPhotos',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: IncidentPhotoSection(
            onPhotosChanged: (photos) => lastChanged = photos,
            maxPhotos: 1,
            initialPhotos: [
              IncidentPhotoParams(
                filePath: '/tmp/x.jpg',
                sha256: 'abc',
                fileSize: 10,
              ),
            ],
            capturePhoto: (context) async => _tinyJpeg(),
            getGps: () async =>
                const IncidentGpsInfo(latitude: -6.2, longitude: 106.8),
            takePhoto: _FakeTakePhoto(_capturedMedia()),
          ),
        ),
      ));

      final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(button.onPressed, isNull);
    });

  testWidgets('busy kembali false setelah foto berhasil diproses',
      (tester) async {
    final busy = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: IncidentPhotoSection(
          onPhotosChanged: (photos) => lastChanged = photos,
          onBusyChanged: busy.add,
          capturePhoto: (context) async => _tinyJpeg(),
          getGps: () async =>
              const IncidentGpsInfo(latitude: -6.2, longitude: 106.8),
          takePhoto: _FakeTakePhoto(_capturedMedia()),
        ),
      ),
    ));

    await tester.tap(find.text('Ambil Foto'));
    await tester.pump();
    await tester.pump();

    expect(busy.first, isTrue);
    expect(busy.last, isFalse,
        reason: 'form tidak boleh terkunci setelah foto selesai');
  });

  testWidgets('batal ambil foto juga membuka kembali form', (tester) async {
    final busy = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: IncidentPhotoSection(
          onPhotosChanged: (photos) => lastChanged = photos,
          onBusyChanged: busy.add,
          capturePhoto: (context) async => null,
          getGps: () async => null,
          takePhoto: _FakeTakePhoto(_capturedMedia()),
        ),
      ),
    ));

    await tester.tap(find.text('Ambil Foto'));
    await tester.pump();

    expect(busy.first, isTrue);
    expect(busy.last, isFalse,
        reason: 'membatalkan kamera tidak boleh mengunci form');
  });
  });

  group('EmergencyCallHelper', () {
    testWidgets('dialog muncul dan tombol Panggil memicu launch tel:',
        (tester) async {
      String? launched;
      final helper =
          EmergencyCallHelper(launch: (uri) async => launched = uri);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => helper.showAndCall(context),
              child: const Text('darurat'),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('darurat'));
      await tester.pumpAndSettle();

      expect(find.text('Panggil Darurat'), findsOneWidget);
      expect(find.textContaining('110'), findsOneWidget);

      await tester.tap(find.text('Panggil'));
      await tester.pumpAndSettle();

      expect(launched, 'tel:110');
    });

    test('nomor default 110', () {
      expect(EmergencyCallHelper().number, '110');
    });
  });
}
