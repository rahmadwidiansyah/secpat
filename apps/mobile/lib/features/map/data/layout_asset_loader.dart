import 'package:flutter/services.dart';

/// Loads the bundled site layout assets. Fixed keys, no directory globbing:
/// Flutter's asset manifest is not a filesystem.
class LayoutAssetLoader {
  static const tvriAsset = 'assets/map/tvri_jateng_site.json';
  static const demoAsset = 'assets/map/demo_utama_site.json';

  static Future<List<String>> defaultLoader() async => [
        await rootBundle.loadString(tvriAsset),
        await rootBundle.loadString(demoAsset),
      ];
}
