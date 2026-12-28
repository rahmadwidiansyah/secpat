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

  final result = await showDialog<_SosSendResult>(
    context: context,
    builder: (dialogContext) {
      var sending = false;
      String? error;
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Panggil Posko (SOS)'),
          content: Text(
            error ??
                'Alarm SOS akan dikirim ke posko dan petugas lain yang sedang siaga.',
          ),
          actions: [
            if (error != null)
              OutlinedButton.icon(
                onPressed: sending
                    ? null
                    : () {
                        Navigator.of(dialogContext).pop(
                          _SosSendResult.callEmergency,
                        );
                      },
                icon: const Icon(Icons.phone_in_talk, size: 18),
                label: const Text('Telepon darurat'),
              ),
            TextButton(
              onPressed:
                  sending ? null : () => Navigator.of(dialogContext).pop(null),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: sending
                  ? null
                  : () async {
                      setDialogState(() {
                        sending = true;
                        error = null;
                      });
                      try {
                        final recipientCount = await repository.send();
                        if (!dialogContext.mounted) return;
                        if (recipientCount == 0) {
                          Navigator.of(dialogContext)
                              .pop(_SosSendResult.noRecipients);
                          return;
                        }
                        SosCooldown.markSent();
                        Navigator.of(dialogContext).pop(
                          recipientCount == null
                              ? _SosSendResult.sentLegacy
                              : _SosSendResult.sentWithRecipients(
                                  recipientCount,
                                ),
                        );
                      } catch (_) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          sending = false;
                          error =
                              'SOS gagal dikirim. Periksa koneksi lalu coba lagi.';
                        });
                      }
                    },
              child: Text(sending ? 'Mengirim...' : 'Kirim SOS'),
            ),
          ],
        ),
      );
    },
  );

  if (!context.mounted || result == null) return;

  if (result.isCallEmergency) {
    await EmergencyCallHelper().showAndCall(context);
    return;
  }

  if (result.isNoRecipients) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tidak ada petugas yang menerima SOS'),
        content: const Text(
          'Tidak ada petugas siaga yang dapat menerima SOS saat ini. Hubungi darurat secara langsung.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
          FilledButton.icon(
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

  final message = result.recipientCount != null
      ? 'SOS dikirim ke ${result.recipientCount} petugas.'
      : 'SOS terkirim ke petugas yang siaga.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _SosSendResult {
  const _SosSendResult._({
    this.recipientCount,
    this.isNoRecipients = false,
    this.isCallEmergency = false,
  });

  const _SosSendResult.sentWithRecipients(int count)
      : this._(recipientCount: count);
  static const sentLegacy = _SosSendResult._();
  static const noRecipients = _SosSendResult._(isNoRecipients: true);
  static const callEmergency = _SosSendResult._(isCallEmergency: true);

  final int? recipientCount;
  final bool isNoRecipients;
  final bool isCallEmergency;
}
