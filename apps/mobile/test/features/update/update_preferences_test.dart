import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/update/data/update_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('persists last check timestamp and cached update JSON', () async {
    final prefs = SharedPreferencesUpdatePreferences();

    expect(await prefs.getLastCheckedAt(), isNull);
    expect(await prefs.getCachedUpdateJson(), isNull);

    await prefs.setLastCheckedAt(1234567890);
    await prefs.setCachedUpdateJson('{"version":"0.2.3"}');

    expect(await prefs.getLastCheckedAt(), 1234567890);
    expect(await prefs.getCachedUpdateJson(), '{"version":"0.2.3"}');

    await prefs.setCachedUpdateJson(null);
    expect(await prefs.getCachedUpdateJson(), isNull);
  });
}
