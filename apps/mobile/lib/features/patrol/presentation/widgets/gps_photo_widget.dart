import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:secpat_mobile/core/camera/camera_cover.dart';
import 'package:secpat_mobile/core/camera/geotag_stamp.dart';
import 'package:secpat_mobile/core/location/reverse_geocoder.dart';
import 'package:secpat_mobile/core/location/static_map_tile.dart';
import 'package:secpat_mobile/core/widgets/photo_preview.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';

class GpsPhotoScreen extends StatefulWidget {
  final PatrolSession session;
  final ScanValid scan;
  final String qrSignature;
  final String qrPublicKeyUsed;

  /// Overrides the route flags when the guard opts into documentation.
  final bool? forcePhoto;
  final bool? forceSelfie;

  const GpsPhotoScreen({
    super.key,
    required this.session,
    required this.scan,
    required this.qrSignature,
    required this.qrPublicKeyUsed,
    this.forcePhoto,
    this.forceSelfie,
  });

  @override
  State<GpsPhotoScreen> createState() => _GpsPhotoScreenState();
}

class _GpsPhotoScreenState extends State<GpsPhotoScreen> {
  CameraController? _photoController;
  CameraController? _selfieController;
  bool _photoReady = false;
  bool _isCapturing = false;
  bool _isSaving = false;
  Position? _currentPosition;
  String? _address;
  List<int>? _mapTile;
  Offset? _mapPin;
  bool _geotagLoading = false;
  Uint8List? _photoBytes;
  Uint8List? _selfieBytes;

  bool get _needsPhoto =>
      widget.forcePhoto ?? widget.scan.routeCheckpoint.photoRequired;
  bool get _needsSelfie => widget.forceSelfie ?? widget.scan.selfieRequired;

  @override
  void initState() {
    super.initState();
    _initializeCameras();
    _getCurrentLocation();
  }

  Future<void> _initializeCameras() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final back = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _photoController = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await _photoController!.initialize();

      if (_needsSelfie) {
        final front = cameras.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        );
        _selfieController = CameraController(
          front,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await _selfieController!.initialize();
      }

      if (mounted) {
        setState(() {
          _photoReady = true;
        });
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }
      // Alamat di-cache lokal, jadi hanya satu lookup per kompleks.
      // Alamat dan tile peta di-cache lokal, jadi hanya satu lookup per kompleks.
      if (mounted) setState(() => _geotagLoading = true);
      try {
        final address = await ReverseGeocoder()
            .addressFor(position.latitude, position.longitude);
        final mapTile = await StaticMapTile()
            .bytesFor(position.latitude, position.longitude);
        final mapPin = StaticMapTile.pinFraction(
          position.latitude,
          position.longitude,
        );
        if (mounted) {
          setState(() {
            _address = address;
            _mapTile = mapTile;
            _mapPin = mapPin;
          });
        }
      } finally {
        if (mounted) setState(() => _geotagLoading = false);
      }
    } catch (e) {
      debugPrint('Location error: $e');
    }
  }

  Future<Uint8List?> _capture(CameraController? controller) async {
    if (controller == null ||
        !controller.value.isInitialized ||
        _isCapturing) {
      return null;
    }

    setState(() {
      _isCapturing = true;
    });

    try {
      final photo = await controller.takePicture();
      return await _compress(File(photo.path));
    } catch (e) {
      debugPrint('Capture error: $e');
      _showError('Gagal mengambil foto: $e');
      return null;
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
      }
    }
  }

  Future<Uint8List?> _compress(File file) async {
    final dir = await getTemporaryDirectory();
    final targetPath =
        '${dir.path}/patrol_${DateTime.now().microsecondsSinceEpoch}.jpg';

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
      final result2 = await FlutterImageCompress.compressAndGetFile(
        compressed.absolute.path,
        '${dir.path}/patrol_${DateTime.now().microsecondsSinceEpoch}_v2.jpg',
        quality: 78,
        minWidth: 1920,
        minHeight: 1080,
        format: CompressFormat.jpeg,
      );
      if (result2 != null) compressed = File(result2.path);
    }

    return compressed.readAsBytes();
  }

  Future<void> _capturePhoto() async {
    final bytes = await _capture(_photoController);
    if (bytes != null && mounted) {
      setState(() {
        _photoBytes = bytes;
      });
    }
  }

  Future<void> _captureSelfie() async {
    final bytes = await _capture(_selfieController);
    if (bytes != null && mounted) {
      setState(() {
        _selfieBytes = bytes;
      });
    }
  }

  bool get _canSave {
    if (_isSaving || _currentPosition == null) return false;
    if (_needsPhoto && _photoBytes == null) return false;
    if (_needsSelfie && _selfieBytes == null) return false;
    return _photoBytes != null || _selfieBytes != null;
  }

  Future<void> _save() async {
    if (!_canSave) {
      _showError('Foto, selfie, dan lokasi GPS diperlukan');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final position = _currentPosition!;
    final title = '${widget.scan.checkpoint.code} · ${widget.scan.checkpoint.name}';
    final at = DateTime.now();
    final photoBytes = _needsPhoto && _photoBytes != null
        ? stampGeotag(
            _photoBytes!,
            title: title,
            at: at,
            address: _address,
            mapTile: _mapTile,
            mapPin: _mapPin,
            latitude: position.latitude,
            longitude: position.longitude,
            accuracyM: position.accuracy,
          )
        : null;
    final selfieBytes = _needsSelfie && _selfieBytes != null
        ? stampGeotag(
            _selfieBytes!,
            title: '$title (selfie)',
            at: at,
            address: _address,
            mapTile: _mapTile,
            mapPin: _mapPin,
            latitude: position.latitude,
            longitude: position.longitude,
            accuracyM: position.accuracy,
          )
        : null;

    if (!mounted) return;
    context.read<PatrolBloc>().add(CaptureCheckpointMediaRequested(
          session: widget.session,
          scan: widget.scan,
          photoBytes: photoBytes,
          selfieBytes: selfieBytes,
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          qrSignature: widget.qrSignature,
          qrPublicKeyUsed: widget.qrPublicKeyUsed,
        ));
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _photoController?.dispose();
    _selfieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PatrolBloc, PatrolState>(
      listenWhen: (previous, current) =>
          current is PatrolActive || current is PatrolError,
      listener: (context, state) {
        if (state is PatrolActive) {
          if (mounted) Navigator.pop(context);
        } else if (state is PatrolError) {
          setState(() {
            _isSaving = false;
          });
          _showError(state.message);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_needsSelfie ? 'Foto & Selfie Checkpoint' : 'Foto Checkpoint'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: !_photoReady || _photoController == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildGpsCard(),
                  const SizedBox(height: 16),
                  if (_needsPhoto) _buildPhotoSection(),
                  if (_needsSelfie) _buildSelfieSection(),
                  const SizedBox(height: 24),
                  if (_geotagLoading) ...[
                    Row(
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text('Menyiapkan alamat & peta geotag…'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  FilledButton.icon(
                    onPressed: _canSave ? _save : null,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Simpan & Lanjutkan'),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildGpsCard() {
    return Card(
      child: ListTile(
        leading: Icon(
          _currentPosition != null ? Icons.gps_fixed : Icons.gps_off,
          color: _currentPosition != null ? Colors.green : Colors.orange,
        ),
        title: Text(
          _currentPosition != null
              ? 'GPS: ${_currentPosition!.latitude.toStringAsFixed(6)}, '
                  '${_currentPosition!.longitude.toStringAsFixed(6)}'
              : 'Mencari lokasi GPS...',
        ),
        subtitle: _currentPosition != null
            ? Text('Akurasi: ${_currentPosition!.accuracy.toStringAsFixed(1)}m')
            : null,
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: _photoBytes == null
                ? CameraPreviewCover(controller: _photoController!)
                : GestureDetector(
                    onTap: () => showPhotoPreview(
                      context,
                      bytes: _photoBytes!,
                      title: 'Foto checkpoint',
                    ),
                    child: Image.memory(_photoBytes!, fit: BoxFit.cover),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.tonalIcon(
              onPressed: _isCapturing ? null : _capturePhoto,
              icon: const Icon(Icons.camera_alt),
              label: Text(
                _photoBytes == null ? 'Ambil Foto Checkpoint' : 'Ulangi Foto',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelfieSection() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: _selfieBytes == null
                ? (_selfieController != null
                    ? CameraPreviewCover(controller: _selfieController!)
                    : const Center(child: Text('Kamera depan tidak tersedia')))
                : GestureDetector(
                    onTap: () => showPhotoPreview(
                      context,
                      bytes: _selfieBytes!,
                      title: 'Selfie checkpoint',
                    ),
                    child: Image.memory(_selfieBytes!, fit: BoxFit.cover),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.tonalIcon(
              onPressed:
                  _isCapturing || _selfieController == null ? null : _captureSelfie,
              icon: const Icon(Icons.person),
              label: Text(
                _selfieBytes == null ? 'Ambil Selfie' : 'Ulangi Selfie',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
