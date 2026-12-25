import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('manifest disables backups of sensitive app data', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('manifest mendeklarasikan izin notifikasi Android 13 dan getaran', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifest, contains('android.permission.VIBRATE'));
  });

  test(
    'manifest mengizinkan pemasangan APK pembaruan hanya lewat FileProvider',
    () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      final filePaths = File('android/app/src/main/res/xml/file_paths.xml')
          .readAsStringSync();

      expect(manifest, contains('android.permission.REQUEST_INSTALL_PACKAGES'));
      expect(manifest, contains('androidx.core.content.FileProvider'));
      expect(
        manifest,
        contains(r'android:authorities="${applicationId}.fileprovider"'),
      );
      expect(manifest, contains('android:exported="false"'));
      expect(manifest, contains('android:grantUriPermissions="true"'));
      expect(manifest, contains('@xml/file_paths'));
      expect(filePaths, contains('<cache-path'));
      expect(filePaths, contains('path="update/"'));
    },
  );

  test('MainActivity menyediakan channel native app_update', () {
    final activity = File(
      'android/app/src/main/kotlin/com/tvri/security/MainActivity.kt',
    ).readAsStringSync();

    expect(activity, contains('com.tvri.security/app_update'));
    for (final method in [
      'getCurrentVersion',
      'inspectApk',
      'canRequestPackageInstalls',
      'openInstallPermissionSettings',
      'installApk',
    ]) {
      expect(activity, contains('"$method"'), reason: method);
    }
    expect(activity, contains('GET_SIGNING_CERTIFICATES'));
    expect(activity, contains('FileProvider.getUriForFile'));
    expect(activity, contains('ACTION_MANAGE_UNKNOWN_APP_SOURCES'));
  });
}
