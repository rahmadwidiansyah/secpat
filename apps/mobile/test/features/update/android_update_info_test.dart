import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';

import 'update_test_support.dart';

void main() {
  test('parses normalized manifest and round-trips JSON', () {
    final info = AndroidUpdateInfo.fromJson(testUpdateJson());

    expect(info.appId, 'com.tvri.security');
    expect(info.platform, 'android');
    expect(info.channel, 'stable');
    expect(info.version, '0.2.3');
    expect(info.versionCode, 2003);
    expect(info.sha256, hasLength(64));
    expect(info.downloadUrl, startsWith('https://github.com/'));
    expect(info.toJson(), testUpdateJson());
  });

  test('compares integer versionCode and evaluates mandatory rules', () {
    final info = testUpdateInfo(
      version: '0.2.10',
      versionCode: 2010,
      minimumSupportedVersionCode: 2002,
    );

    expect(info.isNewerThan(2009), isTrue);
    expect(info.isNewerThan(2010), isFalse);
    expect(info.isNewerThan(2011), isFalse);
    expect(info.isMandatoryFor(2001), isTrue);
    expect(info.isMandatoryFor(2002), isFalse);
    expect(info.isMandatoryFor(2010), isFalse);

    final mandatory = testUpdateInfo(mandatoryUpdate: true);
    expect(mandatory.isMandatoryFor(2003), isTrue);
  });

  test('rejects non-HTTPS or non-GitHub download URLs', () {
    expect(
      () => AndroidUpdateInfo.fromJson(
        testUpdateJson(
          downloadUrl: 'http://github.com/rahmadwidiansyah/secpat/releases/download/x.apk',
        ),
      ),
      throwsFormatException,
    );
    expect(
      () => AndroidUpdateInfo.fromJson(
        testUpdateJson(
          downloadUrl: 'https://evil.example/releases/download/x.apk',
        ),
      ),
      throwsFormatException,
    );
    expect(
      () => AndroidUpdateInfo.fromJson(
        testUpdateJson(
          downloadUrl:
              'https://user:pass@github.com/rahmadwidiansyah/secpat/x.apk',
        ),
      ),
      throwsFormatException,
    );
  });

  test('rejects invalid manifest fields', () {
    final invalid = <Map<String, dynamic>>[
      testUpdateJson(version: '0.2'),
      testUpdateJson(versionCode: 0),
      testUpdateJson(versionCode: 500, minimumSupportedVersionCode: 2003),
      {...testUpdateJson(), 'version_code': '2003'},
      {...testUpdateJson(), 'mandatory_update': 'yes'},
      {...testUpdateJson(), 'sha256': 'abc'},
      {...testUpdateJson(), 'signer_cert_sha256': 'zzz'},
      {...testUpdateJson(), 'file_size': 0},
    ];

    for (final json in invalid) {
      expect(
        () => AndroidUpdateInfo.fromJson(json),
        throwsFormatException,
        reason: 'Should reject $json',
      );
    }
  });
}
