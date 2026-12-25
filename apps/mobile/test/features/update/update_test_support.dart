import 'dart:async';

import 'package:secpat_mobile/features/update/data/update_download_service.dart';
import 'package:secpat_mobile/features/update/data/update_service.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';
import 'package:secpat_mobile/features/update/domain/app_version_info.dart';
import 'package:secpat_mobile/features/update/domain/update_check_result.dart';

class FakeUpdateGateway implements UpdateGateway {
  FakeUpdateGateway({
    this.version = const AppVersionInfo(
      versionName: '0.2.2',
      versionCode: 2002,
    ),
  });

  AppVersionInfo version;
  UpdateCheckResult checkResult = const UpToDate();
  Object? checkError;
  int checkCalls = 0;
  bool? lastForce;

  int startDownloadCalls = 0;
  bool cancelCalled = false;
  Completer<String>? _downloadCompleter;
  void Function(double?)? progressCallback;

  bool canInstall = true;
  bool installResult = true;
  int openSettingsCalls = 0;
  final List<String> installedPaths = [];

  @override
  Future<AppVersionInfo> currentVersion() async => version;

  @override
  Future<UpdateCheckResult> checkForUpdate({
    required int currentVersionCode,
    bool force = false,
  }) async {
    checkCalls++;
    lastForce = force;
    final error = checkError;
    if (error != null) throw error;
    return checkResult;
  }

  @override
  UpdateDownloadHandle startDownload(
    AndroidUpdateInfo info, {
    required void Function(double? fraction) onProgress,
  }) {
    startDownloadCalls++;
    progressCallback = onProgress;
    final completer = Completer<String>();
    _downloadCompleter = completer;
    return UpdateDownloadHandle(
      result: completer.future,
      cancel: () {
        cancelCalled = true;
        if (!completer.isCompleted) {
          completer.completeError(const UpdateDownloadCancelled());
        }
      },
    );
  }

  void completeDownload(String path) {
    final completer = _downloadCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(path);
    }
  }

  void failDownload(Object error) {
    final completer = _downloadCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(error);
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<void> openInstallPermissionSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<bool> installApk(String path) async {
    installedPaths.add(path);
    return installResult;
  }
}

AndroidUpdateInfo testUpdateInfo({
  String version = '0.2.3',
  int versionCode = 2003,
  int minimumSupportedVersionCode = 0,
  bool mandatoryUpdate = false,
  String sha256 =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  String signerCertSha256 =
      'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
  int fileSize = 123456,
  String? downloadUrl,
  String? releaseNotes,
}) {
  return AndroidUpdateInfo(
    appId: updateAppId,
    platform: updatePlatform,
    channel: 'stable',
    version: version,
    versionCode: versionCode,
    minimumSupportedVersionCode: minimumSupportedVersionCode,
    mandatoryUpdate: mandatoryUpdate,
    apkAsset: 'tvri-security-android-universal.apk',
    downloadUrl:
        downloadUrl ??
        'https://github.com/rahmadwidiansyah/secpat/releases/download/'
            'mobile-v$version/tvri-security-android-universal.apk',
    sha256: sha256,
    fileSize: fileSize,
    signerCertSha256: signerCertSha256,
    publishedAt: '2026-12-24T10:00:00Z',
    releaseNotes: releaseNotes ?? 'Perbaikan updater.',
    releaseUrl:
        'https://github.com/rahmadwidiansyah/secpat/releases/tag/mobile-v$version',
  );
}

Map<String, dynamic> testUpdateJson({
  String version = '0.2.3',
  int versionCode = 2003,
  int minimumSupportedVersionCode = 0,
  bool mandatoryUpdate = false,
  String appId = updateAppId,
  String platform = updatePlatform,
  String channel = 'stable',
  String? downloadUrl,
}) {
  return {
    'app_id': appId,
    'platform': platform,
    'channel': channel,
    'version': version,
    'version_code': versionCode,
    'minimum_supported_version_code': minimumSupportedVersionCode,
    'mandatory_update': mandatoryUpdate,
    'apk_asset': 'tvri-security-android-universal.apk',
    'download_url':
        downloadUrl ??
        'https://github.com/rahmadwidiansyah/secpat/releases/download/'
            'mobile-v$version/tvri-security-android-universal.apk',
    'sha256':
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    'file_size': 123456,
    'signer_cert_sha256':
        'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
    'published_at': '2026-12-24T10:00:00Z',
    'release_notes': 'Perbaikan updater.',
    'release_url':
        'https://github.com/rahmadwidiansyah/secpat/releases/tag/mobile-v$version',
  };
}
