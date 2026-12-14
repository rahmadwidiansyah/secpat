import 'package:flutter/material.dart';

/// Shows a friendly, retryable failure for incident detail loads instead of
/// exposing the raw exception text to the guard.
void showIncidentDetailError(BuildContext context, {required VoidCallback onRetry}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: const Text(
        'Detail insiden belum bisa dimuat. Periksa koneksi lalu coba lagi.',
      ),
      action: SnackBarAction(label: 'Coba lagi', onPressed: onRetry),
    ),
  );
}
