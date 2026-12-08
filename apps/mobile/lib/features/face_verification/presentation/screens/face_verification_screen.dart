import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';
import 'package:secpat_mobile/features/face_verification/domain/usecases/record_face_verification_usecase.dart';

/// Layar produksi verifikasi wajah (slice tanpa model).
///
/// Menampilkan status ketersediaan model dengan jujur, kartu perlindungan
/// data, dan aksi "Catat pemeriksaan wajah" yang mencatat hasil
/// `unavailable` ke outbox (offline-first). Delivery ke server dilakukan
/// dispatcher sinkron. Enrollment tetap nonaktif selama model belum ada.
class FaceVerificationScreen extends StatefulWidget {
  const FaceVerificationScreen({super.key});

  @override
  State<FaceVerificationScreen> createState() => _FaceVerificationScreenState();
}

class _FaceVerificationScreenState extends State<FaceVerificationScreen> {
  static const _modelAsset =
      'assets/ml/face_embedding/mobilefacenet.tflite';
  bool _checking = true;
  bool _modelAvailable = false;
  bool _submitting = false;
  bool _queued = false;

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  Future<void> _checkModel() async {
    try {
      await rootBundle.load(_modelAsset);
      if (mounted) setState(() {
        _modelAvailable = true;
        _checking = false;
      });
    } on FlutterError {
      if (mounted) setState(() {
        _modelAvailable = false;
        _checking = false;
      });
    }
  }

  Future<void> _record(RecordFaceVerificationUseCase useCase) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await useCase(
        FaceVerificationParams(
          purpose: 'manual',
          result: 'unavailable',
          performedAtDevice: DateTime.now().toUtc(),
        ),
      );
      if (mounted) setState(() => _queued = true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final recordUseCase = context.read<RecordFaceVerificationUseCase>();
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi wajah')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(
              _modelAvailable ? Icons.verified_user : Icons.lock_person,
              size: 52,
              color: _modelAvailable
                  ? colorScheme.primary
                  : colorScheme.tertiary,
            ),
            const SizedBox(height: 16),
            Text(
              _checking
                  ? 'Memeriksa model perangkat'
                  : 'Model perangkat belum tersedia',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Model face embedding yang tervalidasi belum disertakan. '
              'Enrollment dan matching dinonaktifkan agar aplikasi tidak '
              'memberi hasil biometrik palsu.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Perlindungan data',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Template hanya disimpan terenkripsi di penyimpanan '
                      'privat perangkat. Embedding, template, dan skor '
                      'kemiripan tidak dikirim ke server.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_queued)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Chip(
                  label: const Text('Terkirim (antre)'),
                  avatar: const Icon(Icons.check_circle, size: 18),
                ),
              ),
            FilledButton.icon(
              onPressed: _submitting ? null : () => _record(recordUseCase),
              icon: const Icon(Icons.event_note),
              label: const Text('Catat pemeriksaan wajah'),
            ),
            const SizedBox(height: 8),
            Text(
              'Hasil dicatat sebagai "unavailable" dan ditinjau supervisor '
              'setelah dikirim saat sinkronisasi.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.face_retouching_natural),
              label: const Text('Mulai enrollment'),
            ),
            const SizedBox(height: 8),
            Text(
              'Enrollment menunggu model tervalidasi. '
              'Asset yang dibutuhkan: $_modelAsset',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
