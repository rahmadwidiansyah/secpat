import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shared_preferences_android tetap di jalur MethodChannel (2.4.x)', () {
    final lock = File('pubspec.lock').readAsStringSync();
    final match = RegExp(
      r'^  shared_preferences_android:\n(?:    .+\n)*?    version: "([^"]+)"',
      multiLine: true,
    ).firstMatch(lock);

    expect(
      match,
      isNotNull,
      reason: 'shared_preferences_android harus ada di pubspec.lock',
    );
    final version = match!.group(1)!;
    expect(
      version.startsWith('2.4.'),
      isTrue,
      reason:
          'shared_preferences_android 2.5.x memakai Pigeon JNI multi-engine yang '
          'salah memilih registrar saat Flutter 3.47 menjalankan engine kedua '
          '(WorkManager), sehingga SharedPreferences gagal dengan '
          'unregistered-instance. Pertahankan 2.4.x sampai resolusi engine '
          'diperbaiki di Flutter/plugin.',
    );
  });
}
