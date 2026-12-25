import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/update/data/update_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.tvri.security/app_update');
  final platform = MethodChannelUpdatePlatform(channel: channel);

  void mockHandler(Future<Object?>? Function(MethodCall)? handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('reads current version from native PackageManager', () async {
    mockHandler((call) async {
      expect(call.method, 'getCurrentVersion');
      return {'versionName': '0.2.2', 'versionCode': 2002};
    });

    final version = await platform.getCurrentVersion();

    expect(version.versionName, '0.2.2');
    expect(version.versionCode, 2002);
  });

  test('rejects malformed current version payload', () async {
    mockHandler((call) async => {'versionName': '0.2.2', 'versionCode': 'x'});

    await expectLater(
      platform.getCurrentVersion(),
      throwsA(isA<UpdatePlatformException>()),
    );
  });

  test('inspects APK and normalizes signer fingerprints', () async {
    mockHandler((call) async {
      expect(call.method, 'inspectApk');
      expect(call.arguments, {'path': '/cache/update/app.apk'});
      return {
        'packageName': 'com.tvri.security',
        'versionCode': 2003,
        'versionName': '0.2.3',
        'signers': ['FA:B8:F6:5A', 'AB:CD'],
      };
    });

    final inspection = await platform.inspectApk('/cache/update/app.apk');

    expect(inspection.packageName, 'com.tvri.security');
    expect(inspection.versionCode, 2003);
    expect(inspection.versionName, '0.2.3');
    expect(inspection.signers, ['fab8f65a', 'abcd']);
  });

  test('inspection accepts legacy single signer field', () {
    final inspection = UpdateInspection.fromMap({
      'packageName': 'com.tvri.security',
      'versionCode': 2003,
      'versionName': '0.2.3',
      'signerSha256': 'AA:BB',
    });

    expect(inspection.signers, ['aabb']);
  });

  test('checks install permission, opens settings, and installs APK', () async {
    final calls = <MethodCall>[];
    mockHandler((call) async {
      calls.add(call);
      switch (call.method) {
        case 'canRequestPackageInstalls':
          return false;
        case 'openInstallPermissionSettings':
          return null;
        case 'installApk':
          expect(call.arguments, {'path': '/cache/update/app.apk'});
          return true;
      }
      return null;
    });

    expect(await platform.canRequestPackageInstalls(), isFalse);
    await platform.openInstallPermissionSettings();
    expect(await platform.installApk('/cache/update/app.apk'), isTrue);
    expect(calls.map((call) => call.method), [
      'canRequestPackageInstalls',
      'openInstallPermissionSettings',
      'installApk',
    ]);
  });

  test('missing native channel raises MissingPluginException', () async {
    mockHandler(null);

    await expectLater(
      platform.getCurrentVersion(),
      throwsA(isA<MissingPluginException>()),
    );
  });
}
