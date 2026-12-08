import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FaceVerificationSetupScreen extends StatefulWidget {
  const FaceVerificationSetupScreen({super.key});

  @override
  State<FaceVerificationSetupScreen> createState() =>
      _FaceVerificationSetupScreenState();
}

class _FaceVerificationSetupScreenState
    extends State<FaceVerificationSetupScreen> {
  static const _modelAsset =
      'assets/ml/face_embedding/mobilefacenet.tflite';
  bool _checking = true;
  bool _modelAvailable = false;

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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
                  : _modelAvailable
                      ? 'Model tersedia'
                      : 'Verifikasi belum tersedia',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _modelAvailable
                  ? 'Model terdeteksi. Proses enrollment dan matching tetap perlu validasi kompatibilitas sebelum diaktifkan.'
                  : 'Model face embedding yang tervalidasi belum disertakan. Enrollment dan matching dinonaktifkan agar aplikasi tidak memberi hasil biometrik palsu.',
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
                      'Template hanya disimpan terenkripsi di penyimpanan privat perangkat. Embedding, template, dan skor kemiripan tidak dikirim ke server.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.face_retouching_natural),
              label: const Text('Mulai enrollment'),
            ),
            const SizedBox(height: 8),
            Text(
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
