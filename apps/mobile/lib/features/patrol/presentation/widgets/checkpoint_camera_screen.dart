import 'dart:io';

import 'package:camera/camera.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:secpat_mobile/core/camera/camera_cover.dart';
import 'package:secpat_mobile/core/camera/geotag_stamp.dart';
import 'package:secpat_mobile/core/location/geotag_snapshot.dart';
import 'package:secpat_mobile/core/widgets/photo_preview.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';

/// Simple checkpoint camera: switch lens, toggle flash, compress captures
/// and optionally keep several photos. No GPS is required to finish.
class CheckpointCameraScreen extends StatefulWidget {
  final CameraLensDirection initialLens;
  final bool multi;
  final String title;

  const CheckpointCameraScreen({
    super.key,
    this.initialLens = CameraLensDirection.back,
    this.multi = true,
    this.title = 'Foto checkpoint',
  });

  @override
  State<CheckpointCameraScreen> createState() => _CheckpointCameraScreenState();
}

class _CheckpointCameraScreenState extends State<CheckpointCameraScreen> {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  CameraDescription? _selected;
  bool _capturing = false;
  bool _cameraError = false;
  FlashMode _flash = FlashMode.off;
  final List<CapturedPhoto> _photos = [];

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) setState(() => _cameraError = true);
        return;
      }
      _selected = _cameras.firstWhere(
        (camera) => camera.lensDirection == widget.initialLens,
        orElse: () => _cameras.first,
      );
      await _startController();
    } catch (_) {
      if (mounted) setState(() => _cameraError = true);
    }
  }

  Future<void> _startController() async {
    final previous = _controller;
    _controller = null;
    await previous?.dispose();

    final controller = CameraController(
      _selected!,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller
          .initialize()
          .timeout(const Duration(seconds: 15));
      await controller.setFlashMode(_flash);
    } catch (_) {
      await controller.dispose();
      if (mounted) setState(() => _cameraError = true);
      return;
    }
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() {
      _cameraError = false;
      _controller = controller;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final current = _selected?.lensDirection;
    final next = _cameras.firstWhere(
      (camera) => camera.lensDirection != current,
      orElse: () => _cameras.first,
    );
    _selected = next;
    await _startController();
  }

  Future<void> _toggleFlash() async {
    setState(() {
      _flash = switch (_flash) {
        FlashMode.off => FlashMode.torch,
        FlashMode.torch => FlashMode.auto,
        _ => FlashMode.off,
      };
    });
    await _controller?.setFlashMode(_flash);
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) {
      return;
    }
    setState(() => _capturing = true);
    try {
      final shot = await controller.takePicture();
      final compressed = await _compress(File(shot.path));
      if (compressed == null) return;

      final geo = await captureGeotag();
      final stamped = stampGeotag(
        await compressed.readAsBytes(),
        title: widget.title,
        at: DateTime.now(),
        address: geo.address,
        latitude: geo.latitude,
        longitude: geo.longitude,
        accuracyM: geo.accuracyM,
        mapTile: geo.mapTile,
      );
      // Tulis balik agar hash dan isi file selalu sama.
      await compressed.writeAsBytes(stamped, flush: true);

      final photo = CapturedPhoto(
        path: compressed.path,
        sha256: sha256.convert(stamped).toString(),
        fileSize: stamped.length,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _photos.add(photo));
      if (!widget.multi) Navigator.pop(context, _photos);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _previewPhoto(CapturedPhoto photo) async {
    try {
      final bytes = await File(photo.path).readAsBytes();
      if (!mounted) return;
      await showPhotoPreview(context, bytes: bytes, title: 'Foto checkpoint');
    } catch (_) {
      // File sementara bisa sudah terhapus; pratinjau tidak boleh memblokir.
    }
  }

  Future<File?> _compress(File file) async {
    final dir = await getTemporaryDirectory();
    final targetPath =
        '${dir.path}/checkpoint_${DateTime.now().microsecondsSinceEpoch}.jpg';

    var result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      quality: 92,
      minWidth: 2560,
      minHeight: 1440,
      format: CompressFormat.jpeg,
    );
    if (result == null) return null;

    var compressed = File(result.path);
    if (await compressed.length() > 3 * 1024 * 1024) {
      final second = await FlutterImageCompress.compressAndGetFile(
        compressed.absolute.path,
        '${dir.path}/checkpoint_${DateTime.now().microsecondsSinceEpoch}_v2.jpg',
        quality: 78,
        minWidth: 1920,
        minHeight: 1080,
        format: CompressFormat.jpeg,
      );
      if (second != null) compressed = File(second.path);
    }
    return compressed;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized;

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: const Color(0xFF0E0E11)),
            if (_cameraError)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Kamera tidak tersedia.',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        setState(() => _cameraError = false);
                        _setup();
                      },
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              )
            else if (!ready)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else
              CameraPreviewCover(controller: controller),
            if (ready)
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white24),
                    ),
                  ),
                ),
              ),
            Positioned(top: 0, left: 0, right: 0, child: _topBar()),
            Positioned(bottom: 0, left: 0, right: 0, child: _bottomDock()),
            if (_capturing)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black54,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        CircularProgressIndicator(color: Colors.white),
                        SizedBox(height: 12),
                        Text(
                          'Memproses geotag…',
                          style: TextStyle(color: Colors.white),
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

  Widget _topBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0C0F).withValues(alpha: 0.72),
        border: const Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          _darkButton(
            Icons.close,
            'Tutup',
            () => Navigator.pop(context, _photos.isEmpty ? null : _photos),
          ),
          const SizedBox(width: 12),
          Text(
            widget.title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          _darkButton(
            switch (_flash) {
              FlashMode.torch => Icons.flash_on,
              FlashMode.auto => Icons.flash_auto,
              _ => Icons.flash_off,
            },
            'Flash',
            _toggleFlash,
          ),
          const SizedBox(width: 8),
          _darkButton(
            Icons.cameraswitch,
            'Ganti kamera',
            _cameras.length < 2 ? null : _switchCamera,
          ),
        ],
      ),
    );
  }

  Widget _darkButton(IconData icon, String tooltip, VoidCallback? onTap) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C22).withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }

  Widget _bottomDock() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0E12).withValues(alpha: 0.82),
        border: const Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_photos.isNotEmpty) ...[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final photo in _photos)
                  _CapturedThumb(
                    key: ValueKey(photo.path),
                    photo: photo,
                    onTap: () => _previewPhoto(photo),
                    onDelete: () =>
                        setState(() => _photos.remove(photo)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Text(
            _photos.isEmpty
                ? 'Ambil satu atau beberapa foto, lalu tekan Selesai.'
                : '${_photos.length} foto siap dilampirkan.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 11.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Color(0xFFA1A1AA)),
                  ),
                ),
              ),
              _ShutterButton(capturing: _capturing, onTap: _capture),
              Expanded(
                child: TextButton(
                  onPressed: _photos.isEmpty
                      ? null
                      : () => Navigator.pop(context, _photos),
                  child: Text(
                    'Selesai (${_photos.length})',
                    style: TextStyle(
                      color: _photos.isEmpty
                          ? Colors.white38
                          : Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CapturedThumb extends StatelessWidget {
  const _CapturedThumb({
    super.key,
    required this.photo,
    required this.onTap,
    required this.onDelete,
  });

  final CapturedPhoto photo;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Semantics(
          button: true,
          label: 'Pratinjau foto',
          child: GestureDetector(
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(photo.path),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 56,
                  height: 56,
                  color: const Color(0xFF1C1C22),
                  child: const Icon(
                    Icons.broken_image,
                    size: 20,
                    color: Color(0xFFA1A1AA),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Semantics(
            button: true,
            label: 'Hapus foto',
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF0E0E12)),
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShutterButton extends StatelessWidget {
  final bool capturing;
  final VoidCallback onTap;

  const _ShutterButton({required this.capturing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ambil foto',
      child: GestureDetector(
        onTap: capturing ? null : onTap,
        child: Container(
          width: 66,
          height: 66,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFAFAFA), width: 3),
            color: Colors.white.withValues(alpha: 0.08),
          ),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFAFAFA),
            ),
            child: capturing
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.camera_alt, color: Colors.black),
          ),
        ),
      ),
    );
  }
}
