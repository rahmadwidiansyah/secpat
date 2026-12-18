import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/incident/data/repositories/sos_repository.dart';

/// Confirms, then sends an SOS that buzzes every guard who is Siaga.
/// If the alert cannot be delivered, the emergency call stays available.
Future<void> showSosAction(BuildContext context) async {
  final repository = context.read<SosRepository>();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Kirim SOS'),
      content: const Text(
        'Alarm SOS akan dikirim ke satpam lain yang sedang Siaga.',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Kirim SOS'),
        ),
      ],
    ),
  );

  if (!context.mounted || confirmed != true) return;

  try {
    await repository.send();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('SOS terkirim ke satpam yang online.')),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('SOS gagal dikirim. Periksa koneksi lalu coba lagi.'),
      ),
    );
  }
}
