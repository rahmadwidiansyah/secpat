import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/incident/data/repositories/sos_repository.dart';
import '../../features/incident/presentation/sos_cooldown.dart';
import 'emergency_call_helper.dart';

/// Confirms, then sends an SOS that buzzes guards who are Siaga.
/// If the alert cannot be delivered, the emergency call stays available.
Future<void> showSosAction(BuildContext context) async {
  final repository = context.read<SosRepository>();

  final remaining = SosCooldown.remaining;
  if (remaining > Duration.zero) {
    final seconds = remaining.inSeconds.clamp(1, 9999);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('SOS sudah terkirim'),
        content: Text('Kirim ulang dalam $seconds detik.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              EmergencyCallHelper().showAndCall(context);
            },
            icon: const Icon(Icons.phone_in_talk, size: 18),
            label: const Text('Telepon darurat'),
          ),
        ],
      ),
    );
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      var sending = false;
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Panggil Posko (SOS)'),
          content: const Text(
            'Alarm SOS akan dikirim ke posko dan petugas lain yang sedang siaga.',
          ),
          actions: [
            TextButton(
              onPressed: sending
                  ? null
                  : () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: sending
                  ? null
                  : () async {
                      setDialogState(() => sending = true);
                      try {
                        await repository.send();
                        SosCooldown.markSent();
                        if (!dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop(true);
                      } catch (_) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() => sending = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'SOS gagal dikirim. Periksa koneksi lalu coba lagi.',
                            ),
                          ),
                        );
                      }
                    },
              child: Text(sending ? 'Mengirim...' : 'Kirim SOS'),
            ),
          ],
        ),
      );
    },
  );

  if (!context.mounted || confirmed != true) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('SOS terkirim ke petugas yang siaga.')),
  );
}
