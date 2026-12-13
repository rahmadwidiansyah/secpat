import 'dart:io';

/// Heuristic root and hooking-framework detection.
///
/// This is a signal for a warning or telemetry, not a security boundary: a
/// determined attacker can hide both. Native attestation (Play Integrity) is
/// still required for a real decision.
class RootDetection {
  final bool Function(String path) pathExists;
  final List<String> Function(String path) readLines;

  RootDetection({
    bool Function(String path)? pathExists,
    List<String> Function(String path)? readLines,
  })  : pathExists = pathExists ?? ((path) => File(path).existsSync()),
        readLines = readLines ??
            ((path) {
              final file = File(path);
              return file.existsSync() ? file.readAsLinesSync() : const [];
            });

  static const suPaths = [
    '/system/bin/su',
    '/system/xbin/su',
    '/sbin/su',
    '/su/bin/su',
    '/data/local/su',
    '/data/local/bin/su',
    '/data/local/xbin/su',
    '/system/sd/xbin/su',
    '/system/bin/failsafe/su',
  ];

  bool get isRooted => suPaths.any(pathExists) || hasHookingFramework;

  bool get hasHookingFramework {
    final markers = ['frida', 'substrate', 'xposed'];
    return readLines('/proc/self/maps').any((line) {
      final lower = line.toLowerCase();
      return markers.any(lower.contains);
    });
  }
}
