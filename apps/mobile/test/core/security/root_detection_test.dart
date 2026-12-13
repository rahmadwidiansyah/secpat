import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/security/root_detection.dart';

void main() {
  test('flags a known su binary path', () {
    final detection = RootDetection(
      pathExists: (path) => path == '/system/xbin/su',
      readLines: (_) => const [],
    );

    expect(detection.isRooted, isTrue);
  });

  test('flags a hooking framework in the process maps', () {
    final detection = RootDetection(
      pathExists: (_) => false,
      readLines: (path) => path == '/proc/self/maps'
          ? const ['7f00 r-xp /data/local/tmp/frida-server']
          : const [],
    );

    expect(detection.hasHookingFramework, isTrue);
    expect(detection.isRooted, isTrue);
  });

  test('reports clean when nothing is found', () {
    final detection = RootDetection(
      pathExists: (_) => false,
      readLines: (_) => const ['7f00 r-xp /system/lib64/libc.so'],
    );

    expect(detection.hasHookingFramework, isFalse);
    expect(detection.isRooted, isFalse);
  });
}
