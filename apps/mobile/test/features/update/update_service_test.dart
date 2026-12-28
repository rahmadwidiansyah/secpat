import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/features/update/data/apk_verifier.dart';
import 'package:secpat_mobile/features/update/data/update_api_service.dart';
import 'package:secpat_mobile/features/update/data/update_download_service.dart';
import 'package:secpat_mobile/features/update/data/update_platform.dart';
import 'package:secpat_mobile/features/update/data/update_preferences.dart';
import 'package:secpat_mobile/features/update/data/update_service.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';
import 'package:secpat_mobile/features/update/domain/app_version_info.dart';
import 'package:secpat_mobile/features/update/domain/update_check_result.dart';

import 'update_test_support.dart';

class _MockUpdateApiService extends Mock implements UpdateApiService {}

class _MockUpdateDownloadService extends Mock
    implements UpdateDownloadService {}

class _MockApkVerifier extends Mock implements ApkVerifier {}

class _FakePreferences implements UpdatePreferences {
  int? lastCheckedAt;
  String? cachedJson;

  @override
  Future<int?> getLastCheckedAt() async => lastCheckedAt;

  @override
  Future<void> setLastCheckedAt(int timestampMs) async {
    lastCheckedAt = timestampMs;
  }

  @override
  Future<String?> getCachedUpdateJson() async => cachedJson;

  @override
  Future<void> setCachedUpdateJson(String? json) async {
    cachedJson = json;
  }
}

class _FakePlatform implements UpdatePlatform {
  AppVersionInfo version = const AppVersionInfo(
    versionName: '0.2.2',
    versionCode: 2002,
  );

  @override
  Future<AppVersionInfo> getCurrentVersion() async => version;

  @override
  Future<UpdateInspection> inspectApk(String path) async =>
      const UpdateInspection(
        packageName: 'com.tvri.security',
        versionCode: 2003,
        versionName: '0.2.3',
        signers: ['aa'],
      );

  @override
  Future<bool> canRequestPackageInstalls() async => true;

  @override
  Future<void> openInstallPermissionSettings() async {}

  @override
  Future<bool> installApk(String path) async => true;

  @override
  Future<DeviceModelInfo> getDeviceModel() async => const DeviceModelInfo(manufacturer: 'Test', model: 'Device');
}

void main() {
  const now = 2000000000;
  late _MockUpdateApiService api;
  late _MockUpdateDownloadService downloader;
  late _MockApkVerifier verifier;
  late _FakePreferences preferences;
  late _FakePlatform platform;
  late UpdateService service;

  UpdateService buildService({int Function()? nowMs}) => UpdateService(
    api: api,
    preferences: preferences,
    downloader: downloader,
    verifier: verifier,
    platform: platform,
    nowMs: nowMs ?? () => now,
  );

  setUp(() {
    api = _MockUpdateApiService();
    downloader = _MockUpdateDownloadService();
    verifier = _MockApkVerifier();
    preferences = _FakePreferences();
    platform = _FakePlatform();
    service = buildService();
  });

  setUpAll(() {
    registerFallbackValue(CancelToken());
  });

  test(
    'first check fetches API, caches update, and stores timestamp',
    () async {
      final info = testUpdateInfo();
      when(() => api.fetchLatest()).thenAnswer((_) async => info);

      final result = await service.checkForUpdate(currentVersionCode: 2002);

      expect(result, isA<UpdateAvailable>());
      final available = result as UpdateAvailable;
      expect(available.info, info);
      expect(available.fromCache, isFalse);
      expect(preferences.lastCheckedAt, now);
      expect(
        AndroidUpdateInfo.fromJson(
          jsonDecode(preferences.cachedJson!) as Map<String, dynamic>,
        ),
        info,
      );
      verify(() => api.fetchLatest()).called(1);
    },
  );

  test('throttles startup checks within 12 hours', () async {
    final info = testUpdateInfo();
    when(() => api.fetchLatest()).thenAnswer((_) async => info);

    await service.checkForUpdate(currentVersionCode: 2002);
    final second = await service.checkForUpdate(currentVersionCode: 2002);

    expect(second, isA<UpdateCheckSkipped>());
    verify(() => api.fetchLatest()).called(1);
  });

  test('cached mandatory update is shown during throttle window', () async {
    preferences
      ..lastCheckedAt = now - const Duration(hours: 1).inMilliseconds
      ..cachedJson = jsonEncode(testUpdateInfo(mandatoryUpdate: true).toJson());

    final result = await service.checkForUpdate(currentVersionCode: 2002);

    expect(result, isA<UpdateAvailable>());
    final available = result as UpdateAvailable;
    expect(available.fromCache, isTrue);
    expect(available.info.mandatoryUpdate, isTrue);
    verifyNever(() => api.fetchLatest());
  });

  test('cached optional update is still throttled', () async {
    preferences
      ..lastCheckedAt = now - const Duration(hours: 1).inMilliseconds
      ..cachedJson = jsonEncode(testUpdateInfo().toJson());

    final result = await service.checkForUpdate(currentVersionCode: 2002);

    expect(result, isA<UpdateCheckSkipped>());
    verifyNever(() => api.fetchLatest());
  });

  test('check runs again after throttle expires', () async {
    preferences.lastCheckedAt = now - const Duration(hours: 13).inMilliseconds;
    final info = testUpdateInfo();
    when(() => api.fetchLatest()).thenAnswer((_) async => info);

    final result = await service.checkForUpdate(currentVersionCode: 2002);

    expect(result, isA<UpdateAvailable>());
    verify(() => api.fetchLatest()).called(1);
  });

  test('manual check with force bypasses throttle', () async {
    preferences.lastCheckedAt = now;
    when(() => api.fetchLatest()).thenAnswer((_) async => testUpdateInfo());

    final result = await service.checkForUpdate(
      currentVersionCode: 2002,
      force: true,
    );

    expect(result, isA<UpdateAvailable>());
    verify(() => api.fetchLatest()).called(1);
  });

  test('compares integer versionCode, not versionName', () async {
    when(() => api.fetchLatest()).thenAnswer(
      (_) async => testUpdateInfo(version: '0.2.10', versionCode: 2010),
    );

    final available = await service.checkForUpdate(currentVersionCode: 2009);
    expect(available, isA<UpdateAvailable>());

    preferences.lastCheckedAt = null;
    final upToDate = await service.checkForUpdate(currentVersionCode: 2010);
    expect(upToDate, isA<UpToDate>());
    expect(preferences.cachedJson, isNull);
  });

  test('older release reported by API is treated as up to date', () async {
    when(() => api.fetchLatest()).thenAnswer(
      (_) async => testUpdateInfo(version: '0.2.2', versionCode: 2002),
    );

    final result = await service.checkForUpdate(currentVersionCode: 2003);

    expect(result, isA<UpToDate>());
    expect((result as UpToDate).latest?.version, '0.2.2');
  });

  test('no release (null) records check and clears cached update', () async {
    preferences.cachedJson = '{}';
    when(() => api.fetchLatest()).thenAnswer((_) async => null);

    final result = await service.checkForUpdate(currentVersionCode: 2002);

    expect(result, isA<UpToDate>());
    expect((result as UpToDate).latest, isNull);
    expect(preferences.cachedJson, isNull);
    expect(preferences.lastCheckedAt, now);
  });

  test(
    'API failure returns failed result and preserves previous check data',
    () async {
      preferences
        ..lastCheckedAt = now - const Duration(days: 1).inMilliseconds
        ..cachedJson = jsonEncode(testUpdateInfo().toJson());
      when(() => api.fetchLatest())
          .thenThrow(const UpdateApiException('Tidak dapat terhubung.'));

      final result = await service.checkForUpdate(currentVersionCode: 2002);

      expect(result, isA<UpdateCheckFailed>());
      expect((result as UpdateCheckFailed).message, 'Tidak dapat terhubung.');
      expect(
        preferences.lastCheckedAt,
        now - const Duration(days: 1).inMilliseconds,
      );
      expect(preferences.cachedJson, isNotNull);
    },
  );

  test('download starts, verifies, and returns final APK path', () async {
    final info = testUpdateInfo();
    const path = '/tmp/update/tvri-security-2003.apk';
    when(
      () => downloader.downloadAndHash(
        info,
        onProgress: any(named: 'onProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((invocation) async {
      final callback =
          invocation.namedArguments[#onProgress]
              as void Function(DownloadProgress);
      callback(const DownloadProgress(receivedBytes: 50, totalBytes: 100));
      callback(const DownloadProgress(receivedBytes: 100, totalBytes: 100));
      return const DownloadedApk(path: path, sizeBytes: 100, sha256: 'aa');
    });
    when(() => verifier.verify(path: path, info: info))
        .thenAnswer((_) async {});

    final progress = <double?>[];
    final handle = service.startDownload(info, onProgress: progress.add);
    final result = await handle.result;

    expect(result, path);
    expect(progress, [0.5, 1.0]);
    verify(() => verifier.verify(path: path, info: info)).called(1);
  });

  test('cancel on active download token maps download to cancelled', () async {
    final info = testUpdateInfo();
    when(
      () => downloader.downloadAndHash(
        info,
        onProgress: any(named: 'onProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((invocation) async {
      final token = invocation.namedArguments[#cancelToken];
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(token.isCancelled, isTrue);
      throw const UpdateDownloadCancelled();
    });

    final handle = service.startDownload(info, onProgress: (_) {});
    handle.cancel();

    await expectLater(handle.result, throwsA(isA<UpdateDownloadCancelled>()));
  });

  test('currentVersion delegates to native platform', () async {
    platform.version = const AppVersionInfo(
      versionName: '0.2.2',
      versionCode: 2002,
    );

    final version = await service.currentVersion();

    expect(version.versionName, '0.2.2');
    expect(version.versionCode, 2002);
  });
}
