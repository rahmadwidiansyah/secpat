import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Menampilkan foto hasil jepretan layar penuh dengan zoom & geser.
Future<void> showPhotoPreview(
  BuildContext context, {
  required Uint8List bytes,
  String title = 'Pratinjau foto',
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  semanticLabel: title,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup pratinjau',
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Same full-screen preview, but for a photo already stored on disk.
Future<void> showPhotoFilePreview(
  BuildContext context, {
  required String path,
  String title = 'Pratinjau foto',
}) async {
  try {
    final bytes = await File(path).readAsBytes();
    if (!context.mounted) return;
    await showPhotoPreview(context, bytes: bytes, title: title);
  } catch (_) {
    // A temporary file may be gone; a missing preview must never block.
  }
}
