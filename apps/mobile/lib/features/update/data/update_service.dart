import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:secpat_mobile/features/update/data/apk_verifier.dart';
import 'package:secpat_mobile/features/update/data/update_api_service.dart';
import 'package:secpat_mobile/features/update/data/update_download_service.dart';
import 'package:secpat_mobile/features/update/data/update_platform.dart';
import 'package:secpat_mobile/features/update/data/update_preferences.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';
import 'package:secpat_mobile/features/update/domain/app_version_info.dart';
import 'package:secpat_mobile/features/update/domain/update_check_result.dart';

class UpdateDownloadHandle {
  const UpdateDownloadHandle({required this.result, required this.cancel});

  final Future<String> result;
  final void Function() cancel;
}

/// Kontrak yang dipakai UI dialog dan aksi manual di profil.
abstract interface class UpdateGateway {
  Future<AppVersionInfo> currentVersion();

  Future<UpdateCheckResult> checkForUpdate({
    required int currentVersionCode,
    bool force = false,
  });

  UpdateDownloadHandle startDownload(
    AndroidUpdateInfo info, {
    required void Function(double? fraction) onProgress,
  });

  Future<bool> canRequestPackageInstalls();

  Future<void> openInstallPermissionSettings();

  Future<bool> installApk(String path);
}

class UpdateService implements UpdateGateway {
  UpdateService({
    required UpdateApiService api,
    required UpdatePreferences preferences,
    required UpdateDownloadService downloader,
    required ApkVerifier verifier,
    required UpdatePlatform platform,
    this.channel = 'stable',
    this.throttle = const Duration(hours: 12),
    int Function()? nowMs,
  }) : _api = api,
       _preferences = preferences,
       _downloader = downloader,
       _verifier = verifier,
       _platform = platform,
       _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final UpdateApiService _api;
  final UpdatePreferences _preferences;
  final UpdateDownloadService _downloader;
  final ApkVerifier _verifier;
  final UpdatePlatform _platform;
  final int Function() _nowMs;
  final String channel;
  final Duration throttle;

  @override
  Future<AppVersionInfo> currentVersion() => _platform.getCurrentVersion();

  @override
  Future<UpdateCheckResult> checkForUpdate({
    required int currentVersionCode,
    bool force = false,
  }) async {
    if (currentVersionCode <= 0) {
      return const UpdateCheckFailed(message: 'Versi aplikasi tidak terbaca.');
    }

    final now = _nowMs();
    if (!force) {
      final lastCheckedAt = await _preferences.getLastCheckedAt();
      if (lastCheckedAt != null &&
          now >= lastCheckedAt &&
          now - lastCheckedAt < throttle.inMilliseconds) {
        final cached = await _readCachedUpdate();
        // Pembaruan wajib tetap ditampilkan saat startup walau throttle aktif.
        if (cached != null &&
            cached.isNewerThan(currentVersionCode) &&
            cached.isMandatoryFor(currentVersionCode)) {
          return UpdateAvailable(info: cached, fromCache: true);
        }
        return const UpdateCheckSkipped();
      }
    }

    AndroidUpdateInfo? info;
    try {
      info = await _api.fetchLatest();
    } on UpdateApiException catch (error) {
      return UpdateCheckFailed(message: error.message);
    } catch (_) {
      return const UpdateCheckFailed(message: 'Gagal memeriksa pembaruan.');
    }

    await _preferences.setLastCheckedAt(now);

    if (info == null) {
      await _preferences.setCachedUpdateJson(null);
      return const UpToDate();
    }

    if (info.isNewerThan(currentVersionCode)) {
      await _preferences.setCachedUpdateJson(jsonEncode(info.toJson()));
      return UpdateAvailable(info: info, fromCache: false);
    }

    await _preferences.setCachedUpdateJson(null);
    return UpToDate(latest: info);
  }

  @override
  UpdateDownloadHandle startDownload(
    AndroidUpdateInfo info, {
    required void Function(double? fraction) onProgress,
  }) {
    final cancelToken = CancelToken();
    final result = () async {
      try {
        final downloaded = await _downloader.downloadAndHash(
          info,
          onProgress: (progress) => onProgress(progress.fraction),
          cancelToken: cancelToken,
        );
        await _verifier.verify(path: downloaded.path, info: info);
        return downloaded.path;
      } on UpdateDownloadCancelled {
        rethrow;
      } on UpdateDownloadException {
        rethrow;
      } on ApkVerificationException {
        rethrow;
      } on DioException catch (error) {
        if (CancelToken.isCancel(error)) {
          throw const UpdateDownloadCancelled();
        }
        throw const UpdateDownloadException('Unduhan pembaruan terputus.');
      }
    }();

    return UpdateDownloadHandle(
      result: result,
      cancel: () {
        if (!cancelToken.isCancelled) {
          cancelToken.cancel('Dibatalkan oleh pengguna');
        }
      },
    );
  }

  @override
  Future<bool> canRequestPackageInstalls() =>
      _platform.canRequestPackageInstalls();

  @override
  Future<void> openInstallPermissionSettings() =>
      _platform.openInstallPermissionSettings();

  @override
  Future<bool> installApk(String path) => _platform.installApk(path);

  Future<AndroidUpdateInfo?> _readCachedUpdate() async {
    final raw = await _preferences.getCachedUpdateJson();
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return AndroidUpdateInfo.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }
}
