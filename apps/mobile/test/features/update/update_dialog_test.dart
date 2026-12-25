import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/update/data/apk_verifier.dart';
import 'package:secpat_mobile/features/update/data/update_download_service.dart';
import 'package:secpat_mobile/features/update/presentation/update_dialog.dart';

import 'update_test_support.dart';

Widget _host(Widget child) {
  return MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );
}

Widget _dialogHost({
  required FakeUpdateGateway gateway,
  required dynamic info,
  required int currentVersionCode,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => showUpdateAvailableDialog(
              context: context,
              gateway: gateway,
              info: info,
              currentVersionCode: currentVersionCode,
            ),
            child: const Text('Buka Dialog'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('optional update shows release info and can be dismissed', (
    tester,
  ) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo(version: '0.2.3', versionCode: 2003);

    await tester.pumpWidget(
      _host(
        UpdateDialog(gateway: gateway, info: info, currentVersionCode: 2002),
      ),
    );
    await tester.pump();

    expect(find.text('Pembaruan Tersedia'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);
    expect(find.text('Unduh Pembaruan'), findsOneWidget);
    expect(find.textContaining('Versi 0.2.3 (kode 2003)'), findsOneWidget);
    expect(find.textContaining('Perbaikan updater.'), findsOneWidget);
    expect(find.textContaining('120.6 KB'), findsOneWidget);
  });

  testWidgets('optional dialog barrier tap dismisses it', (tester) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo();

    await tester.pumpWidget(
      _dialogHost(gateway: gateway, info: info, currentVersionCode: 2002),
    );
    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();
    expect(find.text('Pembaruan Tersedia'), findsOneWidget);

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Pembaruan Tersedia'), findsNothing);
  });

  testWidgets('download shows progress, verification, and install action', (
    tester,
  ) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo();

    await tester.pumpWidget(
      _host(
        UpdateDialog(gateway: gateway, info: info, currentVersionCode: 2002),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Unduh Pembaruan'));
    await tester.pump();
    expect(gateway.startDownloadCalls, 1);
    expect(find.text('Batal'), findsOneWidget);

    gateway.progressCallback?.call(0.42);
    await tester.pump();
    expect(find.textContaining('42%'), findsOneWidget);

    gateway.progressCallback?.call(1.0);
    await tester.pump();
    expect(
      find.textContaining('Memverifikasi ukuran, SHA-256'),
      findsOneWidget,
    );

    gateway.completeDownload('/cache/update/tvri-security-2003.apk');
    await tester.pumpAndSettle();
    expect(find.text('APK terverifikasi dan siap dipasang.'), findsOneWidget);
    expect(find.text('Pasang Pembaruan'), findsOneWidget);

    await tester.tap(find.text('Pasang Pembaruan'));
    await tester.pumpAndSettle();
    expect(gateway.installedPaths, ['/cache/update/tvri-security-2003.apk']);
    expect(find.textContaining('Lanjutkan pemasangan'), findsOneWidget);
  });

  testWidgets('install requests permission settings when not allowed', (
    tester,
  ) async {
    final gateway = FakeUpdateGateway()..canInstall = false;
    final info = testUpdateInfo();

    await tester.pumpWidget(
      _host(
        UpdateDialog(gateway: gateway, info: info, currentVersionCode: 2002),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Unduh Pembaruan'));
    await tester.pump();
    gateway.completeDownload('/cache/update/tvri-security-2003.apk');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pasang Pembaruan'));
    await tester.pumpAndSettle();

    expect(gateway.openSettingsCalls, 1);
    expect(gateway.installedPaths, isEmpty);
    expect(
      find.textContaining('Izinkan pemasangan aplikasi dari TVRI Security'),
      findsOneWidget,
    );

    // Setelah pengguna memberi izin di pengaturan, tap berikutnya memasang.
    gateway.canInstall = true;
    await tester.tap(find.text('Pasang Pembaruan'));
    await tester.pumpAndSettle();
    expect(gateway.installedPaths, ['/cache/update/tvri-security-2003.apk']);
  });

  testWidgets('cancel download resets to prompt without showing error', (
    tester,
  ) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo();

    await tester.pumpWidget(
      _host(
        UpdateDialog(gateway: gateway, info: info, currentVersionCode: 2002),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Unduh Pembaruan'));
    await tester.pump();
    gateway.progressCallback?.call(0.2);
    await tester.pump();

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(gateway.cancelCalled, isTrue);
    expect(find.text('Unduh Pembaruan'), findsOneWidget);
    expect(find.textContaining('Checksum'), findsNothing);
  });

  testWidgets('download failure deletes invalid APK and offers retry', (
    tester,
  ) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo();

    await tester.pumpWidget(
      _host(
        UpdateDialog(gateway: gateway, info: info, currentVersionCode: 2002),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Unduh Pembaruan'));
    await tester.pump();
    gateway.failDownload(
      const UpdateDownloadException(
        'Checksum SHA-256 APK tidak cocok dengan manifest.',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Checksum SHA-256 APK tidak cocok dengan manifest.'),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    expect(gateway.startDownloadCalls, 2);
  });

  testWidgets('verification failure message is shown', (tester) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo();

    await tester.pumpWidget(
      _host(
        UpdateDialog(gateway: gateway, info: info, currentVersionCode: 2002),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Unduh Pembaruan'));
    await tester.pump();
    gateway.failDownload(
      const ApkVerificationException(
        'Sertifikat penandatangan APK tidak sesuai dengan rilis resmi.',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Sertifikat penandatangan APK tidak sesuai dengan rilis resmi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets('mandatory update cannot be dismissed and has no Nanti', (
    tester,
  ) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo(mandatoryUpdate: true);

    await tester.pumpWidget(
      _dialogHost(gateway: gateway, info: info, currentVersionCode: 2002),
    );
    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Pembaruan Wajib'), findsOneWidget);
    expect(find.text('Nanti'), findsNothing);
    expect(find.text('Tutup'), findsNothing);
    expect(find.text('Unduh Sekarang'), findsOneWidget);

    // Barrier tap tidak menutup dialog wajib.
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Pembaruan Wajib'), findsOneWidget);

    // Tombol back sistem juga tidak menutup dialog wajib.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Pembaruan Wajib'), findsOneWidget);
  });

  testWidgets('minimum_supported_version_code forces mandatory dialog', (
    tester,
  ) async {
    final gateway = FakeUpdateGateway();
    final info = testUpdateInfo(
      version: '0.3.0',
      versionCode: 3000,
      minimumSupportedVersionCode: 2500,
    );

    await tester.pumpWidget(
      _host(
        UpdateDialog(gateway: gateway, info: info, currentVersionCode: 2002),
      ),
    );
    await tester.pump();

    expect(find.text('Pembaruan Wajib'), findsOneWidget);
    expect(find.text('Nanti'), findsNothing);
    expect(find.text('Unduh Sekarang'), findsOneWidget);
  });
}
