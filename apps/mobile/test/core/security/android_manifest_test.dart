import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('manifest disables backups of sensitive app data', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('manifest mendeklarasikan izin notifikasi Android 13 dan getaran', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifest, contains('android.permission.VIBRATE'));
  });
}
