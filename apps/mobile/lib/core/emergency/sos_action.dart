import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/incident/data/repositories/sos_repository.dart';
import 'emergency_call_helper.dart';

/// Confirms, then sends an SOS that buzzes every guard who is On Duty.
/// If the alert cannot be delivered, the emergency call stays available.
Future<void> showSosAction(BuildContext context) async {
  final repository = context.read<SosRepository>();

  final choice = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Kirim SOS'),
      content: const Text(
        'Alarm SOS akan dikirim ke satpam lain yang sedang On Duty.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop('call'),
          child: Text('Telepon ${defaultEmergencyNumber()}'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop('send'),
          child: const Text('Kirim SOS'),
        ),
      ],
    ),
  );

  if (!context.mounted || choice == null) return;

  if (choice == 'call') {
    await EmergencyCallHelper().showAndCall(context);
    return;
  }

  try {
    await repository.send();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('SOS terkirim ke satpam yang online.')),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'SOS gagal dikirim. Periksa koneksi atau telepon posko.',
        ),
        action: SnackBarAction(
          label: 'Telepon',
          onPressed: () => EmergencyCallHelper().showAndCall(context),
        ),
      ),
    );
  }
}
