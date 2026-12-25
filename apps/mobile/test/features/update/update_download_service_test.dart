import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/update/data/update_download_service.dart';

import 'update_test_support.dart';

typedef _Fetch = Future<ResponseBody> Function(
  RequestOptions options,
  Future<void>? cancelFuture,
);

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.onFetch);

  final _Fetch onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return onFetch(options, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('secpat-update-test-');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  UpdateDownloadService buildService(_Fetch fetch) {
    final dio = Dio(
      BaseOptions(
        followRedirects: true,
        maxRedirects: 5,
        validateStatus: (status) =>
            status != null && status >= 200 && status < 300,
      ),
    );
    dio.httpClientAdapter = _FakeAdapter(fetch);
    return UpdateDownloadService(
      dio: dio,
      tempDirectoryProvider: () async => tempDir,
      urlValidator: (uri) =>
          (uri.scheme == 'http' && uri.host == '127.0.0.1') ||
          (uri.scheme == 'https' && uri.host == 'github.com'),
    );
  }

  test(
    'downloads, streams SHA-256 and progress, then renames final APK',
    () async {
      final bytes = List<int>.generate(64 * 1024, (index) => index % 251);
      final expectedSha = sha256.convert(bytes).toString();
      final chunks = [
        bytes.sublist(0, 20000),
        bytes.sublist(20000, 40000),
        bytes.sublist(40000),
      ];
      final service = buildService((options, _) async {
        return ResponseBody(
          Stream<Uint8List>.fromIterable(chunks.map(Uint8List.fromList)),
          200,
          headers: {
            Headers.contentLengthHeader: ['${bytes.length}'],
            Headers.contentTypeHeader: [
              'application/vnd.android.package-archive',
            ],
          },
        );
      });

      final info = testUpdateInfo(fileSize: bytes.length, sha256: expectedSha);
      final progress = <DownloadProgress>[];
      final result = await service.downloadAndHash(
        info,
        cancelToken: CancelToken(),
        onProgress: progress.add,
      );

      expect(result.sizeBytes, bytes.length);
      expect(result.sha256, expectedSha);
      expect(result.path, endsWith('tvri-security-2003.apk'));
      expect(await File(result.path).readAsBytes(), bytes);
      expect(progress.map((p) => p.receivedBytes), [
        20000,
        40000,
        bytes.length,
      ]);
      expect(progress.last.fraction, 1.0);

      final updateDir = Directory('${tempDir.path}/update');
      final names = updateDir
          .listSync()
          .map((entity) => entity.uri.pathSegments.last)
          .toList();
      expect(names, ['tvri-security-2003.apk']);
    },
  );

  test(
    'removes old APK files in update directory before downloading',
    () async {
      final updateDir = Directory('${tempDir.path}/update');
      await updateDir.create(recursive: true);
      final oldApk = File('${updateDir.path}/tvri-security-1999.apk');
      final oldPart = File('${updateDir.path}/tvri-security-1999.apk.part');
      await oldApk.writeAsBytes([1, 2, 3]);
      await oldPart.writeAsBytes([4, 5, 6]);

      final bytes = [1, 2, 3, 4, 5];
      final service = buildService((options, _) async {
        return ResponseBody.fromBytes(
          bytes,
          200,
          headers: {
            Headers.contentLengthHeader: ['${bytes.length}'],
          },
        );
      });
      final info = testUpdateInfo(
        fileSize: bytes.length,
        sha256: sha256.convert(bytes).toString(),
      );

      final result = await service.downloadAndHash(
        info,
        cancelToken: CancelToken(),
        onProgress: (_) {},
      );

      expect(await oldApk.exists(), isFalse);
      expect(await oldPart.exists(), isFalse);
      expect(await File(result.path).exists(), isTrue);
    },
  );

  test('rejects content-length mismatch and leaves no partial file', () async {
    final bytes = List<int>.filled(1000, 7);
    final service = buildService((options, _) async {
      return ResponseBody.fromBytes(
        bytes,
        200,
        headers: {
          Headers.contentLengthHeader: ['${bytes.length}'],
        },
      );
    });
    final info = testUpdateInfo(
      fileSize: bytes.length - 1,
      sha256: sha256.convert(bytes).toString(),
    );

    await expectLater(
      service.downloadAndHash(
        info,
        cancelToken: CancelToken(),
        onProgress: (_) {},
      ),
      throwsA(
        isA<UpdateDownloadException>().having(
          (error) => error.message,
          'message',
          contains('tidak sesuai manifest'),
        ),
      ),
    );

    expect(_filesInUpdateDir(tempDir), isEmpty);
  });

  test('rejects response without Content-Length', () async {
    final bytes = List<int>.filled(1000, 7);
    final service = buildService((options, _) async {
      return ResponseBody.fromBytes(bytes, 200);
    });
    final info = testUpdateInfo(
      fileSize: bytes.length,
      sha256: sha256.convert(bytes).toString(),
    );

    await expectLater(
      service.downloadAndHash(
        info,
        cancelToken: CancelToken(),
        onProgress: (_) {},
      ),
      throwsA(
        isA<UpdateDownloadException>().having(
          (error) => error.message,
          'message',
          contains('Content-Length'),
        ),
      ),
    );
    expect(_filesInUpdateDir(tempDir), isEmpty);
  });

  test('rejects SHA-256 mismatch and deletes partial download', () async {
    final bytes = List<int>.filled(2048, 9);
    final service = buildService((options, _) async {
      return ResponseBody.fromBytes(
        bytes,
        200,
        headers: {
          Headers.contentLengthHeader: ['${bytes.length}'],
        },
      );
    });
    final info = testUpdateInfo(fileSize: bytes.length, sha256: 'b' * 64);

    await expectLater(
      service.downloadAndHash(
        info,
        cancelToken: CancelToken(),
        onProgress: (_) {},
      ),
      throwsA(
        isA<UpdateDownloadException>().having(
          (error) => error.message,
          'message',
          contains('SHA-256'),
        ),
      ),
    );
    expect(_filesInUpdateDir(tempDir), isEmpty);
  });

  test('rejects too many bytes compared to manifest size', () async {
    final bytes = List<int>.filled(500, 3);
    final service = buildService((options, _) async {
      return ResponseBody.fromBytes(
        bytes,
        200,
        headers: {
          Headers.contentLengthHeader: ['${bytes.length}'],
        },
      );
    });
    final info = testUpdateInfo(
      fileSize: 400,
      sha256: sha256.convert(bytes).toString(),
    );

    await expectLater(
      service.downloadAndHash(
        info,
        cancelToken: CancelToken(),
        onProgress: (_) {},
      ),
      throwsA(isA<UpdateDownloadException>()),
    );
  });

  test('supports cancellation mid-download and removes partial file', () async {
    final bytes = List<int>.filled(300, 5);
    final controller = StreamController<Uint8List>();
    Timer? timer;
    final service = buildService((options, cancelFuture) async {
      var offset = 0;
      timer = Timer.periodic(const Duration(milliseconds: 10), (active) {
        if (controller.isClosed) {
          active.cancel();
          return;
        }
        if (offset >= bytes.length) {
          active.cancel();
          controller.close();
          return;
        }
        final end = min(offset + 30, bytes.length);
        controller.add(Uint8List.fromList(bytes.sublist(offset, end)));
        offset = end;
      });
      cancelFuture?.then((_) {
        timer?.cancel();
        if (!controller.isClosed) {
          controller.addError(
            DioException(
              requestOptions: options,
              type: DioExceptionType.cancel,
            ),
          );
          controller.close();
        }
      });
      return ResponseBody(
        controller.stream,
        200,
        headers: {
          Headers.contentLengthHeader: ['${bytes.length}'],
        },
      );
    });
    addTearDown(() async {
      timer?.cancel();
      await controller.close();
    });

    final info = testUpdateInfo(
      fileSize: bytes.length,
      sha256: sha256.convert(bytes).toString(),
    );
    final token = CancelToken();

    await expectLater(
      service.downloadAndHash(
        info,
        cancelToken: token,
        onProgress: (progress) {
          if (progress.receivedBytes >= 30) {
            token.cancel('dibatalkan test');
          }
        },
      ),
      throwsA(isA<UpdateDownloadCancelled>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(_filesInUpdateDir(tempDir), isEmpty);
  });

  test('rejects non-2xx response status', () async {
    final service = buildService((options, _) async {
      return ResponseBody.fromBytes([1, 2, 3], 404);
    });
    final info = testUpdateInfo(fileSize: 3, sha256: 'a' * 64);

    await expectLater(
      service.downloadAndHash(
        info,
        cancelToken: CancelToken(),
        onProgress: (_) {},
      ),
      throwsA(isA<UpdateDownloadException>()),
    );
    expect(_filesInUpdateDir(tempDir), isEmpty);
  });

  test('default URL validator only allows HTTPS github.com', () async {
    var fetchCalled = false;
    final dio = Dio();
    dio.httpClientAdapter = _FakeAdapter((options, _) async {
      fetchCalled = true;
      return ResponseBody.fromBytes([], 200);
    });
    final service = UpdateDownloadService(
      dio: dio,
      tempDirectoryProvider: () async => tempDir,
    );

    for (final url in [
      'http://github.com/rahmadwidiansyah/secpat/releases/download/mobile-v0.2.3/app.apk',
      'https://evil.example/app.apk',
      'https://github.com.evil.example/app.apk',
    ]) {
      final info = testUpdateInfo(downloadUrl: url);
      await expectLater(
        service.downloadAndHash(
          info,
          cancelToken: CancelToken(),
          onProgress: (_) {},
        ),
        throwsA(isA<UpdateDownloadException>()),
        reason: url,
      );
    }
    expect(fetchCalled, isFalse);
  });
}

List<String> _filesInUpdateDir(Directory tempDir) {
  final dir = Directory('${tempDir.path}/update');
  if (!dir.existsSync()) return const [];
  return dir
      .listSync()
      .whereType<File>()
      .map((file) => file.uri.pathSegments.last)
      .toList();
}
