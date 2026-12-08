import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Nomor darurat default 110, bisa di-override dengan
/// `dart-define SECPAT_EMERGENCY_NUMBER`.
const String _envOverride = String.fromEnvironment('SECPAT_EMERGENCY_NUMBER');

/// Nomor telepon darurat yang dipakai tombol panggil.
String defaultEmergencyNumber() =>
    _envOverride.isEmpty ? '110' : _envOverride;

/// Membungkus alur "konfirmasi lalu telepon" agar bisa diuji tanpa
/// menyentuh [launchUrl] sungguhan.
class EmergencyCallHelper {
  /// Nomor tujuan (tanpa skema).
  final String number;

  /// Fungsi peluncur URI `tel:`; default memakai [launchUrl].
  final Future<void> Function(String uri) launch;

  EmergencyCallHelper({String? number, Future<void> Function(String uri)? launch})
      : number = number ?? defaultEmergencyNumber(),
        launch = launch ?? _defaultLaunch;

  static Future<void> _defaultLaunch(String uri) async {
    final uriValue = Uri.parse(uri);
    final canLaunch = await canLaunchUrl(uriValue);
    if (canLaunch) {
      await launchUrl(uriValue, mode: LaunchMode.externalApplication);
    }
  }

  /// Menampilkan dialog konfirmasi nomor, lalu meluncurkannya bila
  /// pengguna memilih "Panggil".
  Future<void> showAndCall(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) =>
          _EmergencyCallDialog(number: number, launch: launch),
    );
  }
}

class _EmergencyCallDialog extends StatelessWidget {
  final String number;
  final Future<void> Function(String uri) launch;

  const _EmergencyCallDialog({required this.number, required this.launch});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Panggil Darurat'),
      content: Text('Telepon ke $number sekarang?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () async {
            await launch('tel:$number');
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          child: const Text('Panggil'),
        ),
      ],
    );
  }
}
