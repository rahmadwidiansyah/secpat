import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraCompressScreen extends StatefulWidget {
  const CameraCompressScreen({super.key});

  @override
  State<CameraCompressScreen> createState() => _CameraCompressScreenState();
}

class _CameraCompressScreenState extends State<CameraCompressScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraCtrl;
  List<CameraDescription> _cameras = [];

  final List<_CaptureResult> _results = [];
  bool _cameraReady = false;
  bool _capturing = false;
  int _attempt = 0;

  // Preset kandidat yang diuji
  static const _presets = [
    _Preset(ResolutionPreset.high, 80, 'high/80%'),
    _Preset(ResolutionPreset.high, 70, 'high/70%'),
    _Preset(ResolutionPreset.medium, 80, 'medium/80%'),
    _Preset(ResolutionPreset.medium, 70, 'medium/70%'),
  ];
  int _selectedPreset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  Future<void> _initCamera() async {
    final perm = await Permission.camera.request();
    if (!perm.isGranted) return;

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;

      await _startCamera(_cameras.first);
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  Future<void> _startCamera(CameraDescription cam) async {
    final preset = _presets[_selectedPreset];
    final ctrl = CameraController(
      cam,
      preset.resolution,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await ctrl.initialize();
    if (!mounted) return;
    setState(() {
      _cameraCtrl = ctrl;
      _cameraReady = true;
    });
  }

  Future<void> _capture() async {
    if (_cameraCtrl == null || !_cameraReady || _capturing) return;
    setState(() => _capturing = true);

    final preset = _presets[_selectedPreset];
    final totalStart = DateTime.now();

    try {
      // Ambil foto
      final xFile = await _cameraCtrl!.takePicture();
      final captureMs = DateTime.now().difference(totalStart).inMilliseconds;
      final originalBytes = await File(xFile.path).readAsBytes();
      final originalKb = (originalBytes.length / 1024).round();

      // Kompresi di isolate
      final compressStart = DateTime.now();
      final dir = await getTemporaryDirectory();
      final outPath = '${dir.path}/poc_compress_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final Uint8List? compressed = await FlutterImageCompress.compressWithFile(
        xFile.path,
        quality: preset.quality,
        format: CompressFormat.jpeg,
      );

      final compressMs = DateTime.now().difference(compressStart).inMilliseconds;

      if (compressed == null) {
        setState(() => _capturing = false);
        return;
      }

      // Simpan ke temp
      await File(outPath).writeAsBytes(compressed);
      final compressedKb = (compressed.length / 1024).round();

      // SHA-256 dari file final (post-kompresi)
      final sha256hash = sha256.convert(compressed).toString().substring(0, 16);

      _attempt++;
      setState(() {
        _results.insert(
          0,
          _CaptureResult(
            index: _attempt,
            presetLabel: preset.label,
            originalKb: originalKb,
            compressedKb: compressedKb,
            captureMs: captureMs,
            compressMs: compressMs,
            sha256prefix: sha256hash,
            imagePath: outPath,
          ),
        );
        _capturing = false;
      });

      // Cleanup source
      await File(xFile.path).delete();
    } catch (e) {
      debugPrint('Capture error: $e');
      setState(() => _capturing = false);
    }
  }

  Future<void> _changePreset(int idx) async {
    if (idx == _selectedPreset) return;
    setState(() {
      _selectedPreset = idx;
      _cameraReady = false;
    });
    await _cameraCtrl?.dispose();
    await _startCamera(_cameras.first);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraCtrl?.dispose();
    super.dispose();
  }

  int get _avgCompressMs {
    if (_results.isEmpty) return 0;
    return (_results.map((r) => r.compressMs).reduce((a, b) => a + b) /
            _results.length)
        .round();
  }

  int get _avgCompressedKb {
    if (_results.isEmpty) return 0;
    return (_results.map((r) => r.compressedKb).reduce((a, b) => a + b) /
            _results.length)
        .round();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen 3 — Camera + Kompresi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _results.clear()),
            tooltip: 'Reset',
          ),
        ],
      ),
      body: Column(
        children: [
          // Camera preview
          if (_cameraReady && _cameraCtrl != null)
            SizedBox(
              height: 200,
              child: CameraPreview(_cameraCtrl!),
            )
          else
            Container(
              height: 200,
              color: Colors.black,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),

          // Preset selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 8,
              children: List.generate(_presets.length, (i) {
                final p = _presets[i];
                return FilterChip(
                  label: Text(p.label, style: const TextStyle(fontSize: 11)),
                  selected: _selectedPreset == i,
                  onSelected: (_) => _changePreset(i),
                );
              }),
            ),
          ),

          // Stats
          Container(
            color: Colors.orange.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Stat('Captures', '${_results.length}'),
                _Stat('Avg size', '${_avgCompressedKb}KB'),
                _Stat('Avg compress', '${_avgCompressMs}ms'),
                _Stat(
                  'Target ≤500KB',
                  _avgCompressedKb > 0
                      ? (_avgCompressedKb <= 500 ? '✓ PASS' : '✗ FAIL')
                      : '—',
                ),
              ],
            ),
          ),

          // Capture button
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: (_cameraReady && !_capturing) ? _capture : null,
              icon: _capturing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.camera_alt),
              label: Text(_capturing ? 'Memproses…' : 'Ambil Foto & Compress'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.orange.shade700,
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ),

          // Results
          Expanded(
            child: _results.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada foto.\nCoba semua preset secara bergantian.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _results.length,
                    itemBuilder: (ctx, i) {
                      final r = _results[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          leading: SizedBox(
                            width: 48,
                            height: 48,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.file(
                                File(r.imagePath),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.broken_image),
                              ),
                            ),
                          ),
                          title: Text(
                            '${r.presetLabel}  •  ${r.compressedKb}KB',
                            style: TextStyle(
                              fontSize: 13,
                              color: r.compressedKb > 500
                                  ? Colors.red.shade700
                                  : Colors.green.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Original: ${r.originalKb}KB  |  '
                            'Compress: ${r.compressMs}ms  |  '
                            'SHA256: ${r.sha256prefix}…',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Summary
          if (_results.isNotEmpty)
            Container(
              color: Colors.grey.shade100,
              padding: const EdgeInsets.all(10),
              child: Text(
                'PARAMETER KANDIDAT\n'
                'Preset: ${_presets[_selectedPreset].label}  |  '
                'Avg size: ${_avgCompressedKb}KB  |  Avg compress: ${_avgCompressMs}ms\n'
                'Target ≤ 500KB: ${_avgCompressedKb <= 500 ? "✓ PASS" : "✗ FAIL"}  |  '
                'Target ≤ 800ms: ${_avgCompressMs <= 800 ? "✓ PASS" : "✗ FAIL"}',
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

class _Preset {
  final ResolutionPreset resolution;
  final int quality;
  final String label;
  const _Preset(this.resolution, this.quality, this.label);
}

class _CaptureResult {
  final int index;
  final String presetLabel;
  final int originalKb;
  final int compressedKb;
  final int captureMs;
  final int compressMs;
  final String sha256prefix;
  final String imagePath;

  _CaptureResult({
    required this.index,
    required this.presetLabel,
    required this.originalKb,
    required this.compressedKb,
    required this.captureMs,
    required this.compressMs,
    required this.sha256prefix,
    required this.imagePath,
  });
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}
