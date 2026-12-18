import 'package:secpat_mobile/core/navigation/slide_page_route.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:secpat_mobile/core/camera/camera_cover.dart';
import 'package:secpat_mobile/core/camera/geotag_stamp.dart';
import 'package:secpat_mobile/core/location/geotag_snapshot.dart';
import 'package:secpat_mobile/core/widgets/photo_preview.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';import 'package:secpat_mobile/features/patrol/domain/usecases/take_checkpoint_photo_usecase.dart';

/// Posisi GPS sederhana untuk lampiran foto, menghindari dependensi
/// [Position] geolocator pada widget test.
class IncidentGpsInfo {
  final double latitude;
  final double longitude;
  final double? accuracyM;

  const IncidentGpsInfo({
    required this.latitude,
    required this.longitude,
    this.accuracyM,
  });
}

/// Mengambil byte JPEG dari kamera (hasil kompresi ≤1MB).
typedef IncidentPhotoCaptureFn = Future<Uint8List?> Function(BuildContext);

/// Menyediakan posisi GPS untuk EXIF.
typedef IncidentGpsProviderFn = Future<IncidentGpsInfo?> Function();

/// Bagian form untuk melampirkan foto insiden: tombol ambil foto,
/// thumbnail, dan hapus. Foto dipersist via [TakeCheckpointPhotoUseCase]
/// (EXIF GPS + SHA-256) lalu diteruskan sebagai [IncidentPhotoParams].
class IncidentPhotoSection extends StatefulWidget {
  final ValueChanged<List<IncidentPhotoParams>> onPhotosChanged;
  final int maxPhotos;
  final List<IncidentPhotoParams> initialPhotos;

  final IncidentPhotoCaptureFn? capturePhoto;
  final IncidentGpsProviderFn? getGps;
  final TakeCheckpointPhotoUseCase? takePhoto;
  /// Memberi tahu formulir induk saat foto masih diproses (geotag, GPS).
  final ValueChanged<bool>? onBusyChanged;

  const IncidentPhotoSection({
    super.key,
    required this.onPhotosChanged,
    this.maxPhotos = 3,
    this.initialPhotos = const [],
    this.capturePhoto,
    this.getGps,
    this.takePhoto,
    this.onBusyChanged,
  });

  @override
  State<IncidentPhotoSection> createState() => _IncidentPhotoSectionState();
}

class _IncidentPhotoSectionState extends State<IncidentPhotoSection> {
  late List<IncidentPhotoParams> _photos;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _photos = List.of(widget.initialPhotos);
  }

  Future<void> _addPhoto() async {
    if (_busy || _photos.length >= widget.maxPhotos) return;
    _setBusy(true);
    setState(() {
      _error = null;
    });
    try {
      final capture = widget.capturePhoto ?? _openIncidentCamera;
      final bytes = await capture(context);
      if (bytes == null) return;

      final gps = await (widget.getGps ?? _defaultGps)();
      final takePhoto = widget.takePhoto ?? TakeCheckpointPhotoUseCase();
      final captured = await takePhoto(
        bytes: bytes,
        latitude: gps?.latitude ?? 0,
        longitude: gps?.longitude ?? 0,
        accuracy: gps?.accuracyM,
      );
      if (!mounted) return;

      setState(() {
        _photos = [
          ..._photos,
          IncidentPhotoParams(
            filePath: captured.path,
            sha256: captured.sha256,
            fileSize: captured.sizeBytes,
          ),
        ];
      });
      widget.onPhotosChanged(_photos);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Gagal mengambil foto. Coba lagi.';
        });
      }
    } finally {
      // Always release the form: a cancelled camera or a thrown error used to
      // leave the parent's busy flag stuck, disabling "Simpan Laporan".
      if (mounted) _setBusy(false);
    }
  }

  void _setBusy(bool busy) {
    if (!mounted) return;
    setState(() => _busy = busy);
    widget.onBusyChanged?.call(busy);
  }

  Future<void> _previewPhoto(IncidentPhotoParams photo) async {
    try {
      final bytes = await File(photo.filePath).readAsBytes();
      if (!mounted) return;
      await showPhotoPreview(context, bytes: bytes, title: 'Foto insiden');
    } catch (_) {
      // File bisa sudah terhapus; pratinjau tidak boleh memblokir formulir.
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _photos = [..._photos]..removeAt(index);
    });
    widget.onPhotosChanged(_photos);
  }

  Future<IncidentGpsInfo?> _defaultGps() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return IncidentGpsInfo(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
      );
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _openIncidentCamera(BuildContext context) async {
    final result = await Navigator.of(context).push<Uint8List?>(
      SlidePageRoute(builder: (_) => const _IncidentCameraCaptureScreen()),
    );
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lampirkan Foto', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (_photos.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _photos.length; i++)
                GestureDetector(
                  onTap: () => _previewPhoto(_photos[i]),
                  child: _PhotoThumb(
                    key: ValueKey(_photos[i].filePath),
                    photo: _photos[i],
                    onDelete: () => _removePhoto(i),
                  ),
                ),
              if (_busy)
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 8),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(
            _error!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ],
        OutlinedButton.icon(
          onPressed: (_busy || _photos.length >= widget.maxPhotos)
              ? null
              : _addPhoto,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_a_photo, size: 18),
          label: Text(_busy ? 'Memproses…' : 'Ambil Foto'),
        ),
      ],
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  final IncidentPhotoParams photo;
  final VoidCallback onDelete;

  const _PhotoThumb({super.key, required this.photo, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(photo.filePath),
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image, size: 36),
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete, size: 18, color: Colors.white),
            color: Colors.red,
            onPressed: onDelete,
            tooltip: 'Hapus Foto',
          ),
        ),
      ],
    );
  }
}

class _IncidentCameraCaptureScreen extends StatefulWidget {
  const _IncidentCameraCaptureScreen();

  @override
  State<_IncidentCameraCaptureScreen> createState() =>
      _IncidentCameraCaptureScreenState();
}

class _IncidentCameraCaptureScreenState
    extends State<_IncidentCameraCaptureScreen> {
  CameraController? _controller;
  bool _ready = false;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final back = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await _controller!.initialize();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  Future<void> _capture() async {
    if (_controller == null || !_ready || _capturing) return;
    setState(() => _capturing = true);
    try {
      final shot = await _controller!.takePicture();
      final bytes = await _compress(shot.path);
      if (bytes == null) return;
      final geo = await captureGeotag();
      final stamped = stampGeotag(
        bytes,
        title: 'Laporan insiden',
        at: DateTime.now(),
        address: geo.address,
        latitude: geo.latitude,
        longitude: geo.longitude,
        accuracyM: geo.accuracyM,
        mapTile: geo.mapTile,
      );
      if (!mounted) return;
      Navigator.of(context).pop(stamped);
    } catch (e) {
      debugPrint('Capture error: $e');
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<Uint8List?> _compress(String sourcePath) async {
    final dir = await getTemporaryDirectory();
    var result = await FlutterImageCompress.compressWithFile(
      sourcePath,
      quality: 92,
      format: CompressFormat.jpeg,
    );
    if (result == null) return null;

    var finalBytes = result;
    if (finalBytes.length > 3 * 1024 * 1024) {
      final secondPassPath =
          '${dir.path}/incident_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(secondPassPath).writeAsBytes(result);
      final result2 = await FlutterImageCompress.compressWithFile(
        secondPassPath,
        quality: 78,
        format: CompressFormat.jpeg,
      );
      if (result2 != null) finalBytes = result2;
    }
    return finalBytes;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Foto Insiden'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(null),
        ),
      ),
      body: !_ready || _controller == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(child: CameraPreviewCover(controller: _controller!)),
                if (_capturing) const LinearProgressIndicator(),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton.icon(
                    onPressed: _capturing ? null : _capture,
                    icon: _capturing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.camera_alt),
                    label: Text(_capturing ? 'Memproses geotag…' : 'Ambil Foto'),
                  ),
                ),
              ],
            ),
    );
  }
}
