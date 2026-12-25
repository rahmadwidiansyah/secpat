import 'package:shared_preferences/shared_preferences.dart';

abstract interface class UpdatePreferences {
  Future<int?> getLastCheckedAt();
  Future<void> setLastCheckedAt(int timestampMs);
  Future<String?> getCachedUpdateJson();
  Future<void> setCachedUpdateJson(String? json);
}

class SharedPreferencesUpdatePreferences implements UpdatePreferences {
  SharedPreferencesUpdatePreferences({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String lastCheckedKey = 'update.android.last_checked_at';
  static const String cachedUpdateKey = 'update.android.cached_info';

  final Future<SharedPreferences> Function() _preferencesProvider;

  @override
  Future<int?> getLastCheckedAt() async {
    final prefs = await _preferencesProvider();
    return prefs.getInt(lastCheckedKey);
  }

  @override
  Future<void> setLastCheckedAt(int timestampMs) async {
    final prefs = await _preferencesProvider();
    await prefs.setInt(lastCheckedKey, timestampMs);
  }

  @override
  Future<String?> getCachedUpdateJson() async {
    final prefs = await _preferencesProvider();
    return prefs.getString(cachedUpdateKey);
  }

  @override
  Future<void> setCachedUpdateJson(String? json) async {
    final prefs = await _preferencesProvider();
    if (json == null) {
      await prefs.remove(cachedUpdateKey);
    } else {
      await prefs.setString(cachedUpdateKey, json);
    }
  }
}
