import 'package:secpat_mobile/core/navigation/slide_page_route.dart';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checklist_item.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/qr_payload.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';
import 'package:secpat_mobile/features/patrol/domain/checklist_validation.dart';
import 'package:secpat_mobile/features/patrol/domain/evidence_validation.dart';
import 'package:secpat_mobile/features/patrol/domain/geo_guard.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/checkpoint_camera_screen.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/finding_form_sheet.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/widgets/photo_preview.dart';

class QrScannerScreen extends StatefulWidget {
  final PatrolSession session;
  final RouteCheckpoint routeCheckpoint;

  const QrScannerScreen({
    super.key,
    required this.session,
    required this.routeCheckpoint,
  });

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with SingleTickerProviderStateMixin {
  MobileScannerController controller = MobileScannerController();
  bool _isProcessing = false;
  bool _saving = false;
  String? _lastScannedCode;
  bool _torchEnabled = false;
  late final AnimationController _laser;

  @override
  void initState() {
    super.initState();
    _laser = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _laser.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PatrolBloc, PatrolState>(
      listenWhen: (previous, current) =>
          current is PatrolScanResultState ||
          current is PatrolError ||
          current is PatrolActive,
      listener: _onPatrolStateChanged,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(controller: controller, onDetect: _onDetect),
            Positioned(top: 0, left: 0, right: 0, child: _topBar()),
            Center(child: _viewfinder()),
            Positioned(left: 20, right: 20, bottom: 90, child: _instructionCard()),
            if (_saving)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black54,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(color: Colors.white),
                        const SizedBox(height: 14),
                        const Text(
                          'Menyimpan bukti patroli…',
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
          _darkButton(Icons.close, 'Tutup', () => Navigator.pop(context)),
          const SizedBox(width: 12),
          const Text(
            'Scan QR Code',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xCC1C1C22),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              widget.routeCheckpoint.displayName,
              style: const TextStyle(fontSize: 11, color: Color(0xFFA1A1AA)),
            ),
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

  Widget _viewfinder() {
    const size = 224.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
                width: 2,
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _laser,
            builder: (context, _) {
              final top = size * 0.15 + _laser.value * size * 0.70;
              return Positioned(
                top: top,
                left: size * 0.07,
                right: size * 0.07,
                child: Container(height: 1.5, color: const Color(0xFF22C55E)),
              );
            },
          ),
          Positioned(
            bottom: -14,
            right: -14,
            child: _darkButton(
              _torchEnabled ? Icons.flash_on : Icons.flash_off,
              'Flash',
              () {
                controller.toggleTorch();
                setState(() => _torchEnabled = !_torchEnabled);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _instructionCard() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF121216).withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Arahkan kamera ke QR Code checkpoint',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Checkpoint: ${widget.routeCheckpoint.displayName}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
              ),
              if (widget.routeCheckpoint.photoRequired) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0x24F59E0B),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0x4DF59E0B)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.camera_alt_outlined,
                          size: 11, color: Color(0xFFF59E0B)),
                      SizedBox(width: 4),
                      Text(
                        'Foto diperlukan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;

    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue;
      if (code != null && code != _lastScannedCode) {
        _lastScannedCode = code;
        setState(() {
          _isProcessing = true;
        });
        context.read<PatrolBloc>().add(ScanQrRequested(
              session: widget.session,
              qrPayload: code,
            ));
        break;
      }
    }
  }

  void _onPatrolStateChanged(BuildContext context, PatrolState state) {
    if (state is PatrolScanResultState) {
      final result = state.result;
      if (result is ScanValid) {
        _handleValidScan(result);
      } else {
        _showError(scanResultMessage(result));
        _resetProcessing();
      }
    } else if (state is PatrolError) {
      _showError(state.message);
      _resetProcessing();
    } else if (state is PatrolActive && _isProcessing) {
      // Direct (photo-less) checkpoint was recorded.
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _handleValidScan(ScanValid valid) async {
    final validatedAt = DateTime.now();
    final bloc = context.read<PatrolBloc>();
    // Same rule as the server snapshot: route override, else checkpoint flag.
    final photoRequired =
        widget.routeCheckpoint.photoRequired || valid.checkpoint.requiresPhoto;
    final outcome = await _showChecklistSheet(valid, photoRequired: photoRequired);
    if (!mounted) return;
    if (outcome == null) {
      _resetProcessing();
      return;
    }

    final raw = _lastScannedCode;
    final payload = raw == null ? null : QrPayload.tryParse(raw);
    final qrSignature = payload?.signature ?? '';
    final qrPublicKeyUsed = payload?.publicKeyId ?? '';

    // Random selfie challenge planned for this checkpoint: surprise
    // front-camera capture right after the checklist is saved. It cannot be
    // skipped silently; an explicit reason is required instead.
    CapturedPhoto? selfie;
    String? selfieUnavailableReason;
    if (valid.selfieRequired) {
      final decision = await _resolveSelfieChallenge();
      if (!mounted) return;
      if (decision == null) {
        // Guard backed out entirely: do not record a checkpoint without the
        // required selfie decision.
        _resetProcessing();
        return;
      }
      selfie = decision.photo;
      selfieUnavailableReason = decision.reason;
    }

    final photos = outcome.photos;
    final first = photos.isNotEmpty ? photos.first : null;
    final extras = photos.length > 1 ? photos.sublist(1) : const <CapturedPhoto>[];
    // GPS lookup can take seconds and the guard would otherwise stare at a
    // frozen scanner, so show progress from here until the event is recorded.
    setState(() => _saving = true);
    final position = await _captureLocation();
    if (!mounted) return;

    final outsideRadius = geofenceIssue(
      checkpointLat: valid.checkpoint.latitude,
      checkpointLon: valid.checkpoint.longitude,
      radiusM: valid.checkpoint.gpsRadiusM,
      gpsLat: position?.latitude,
      gpsLon: position?.longitude,
      accuracyM: position?.accuracy,
    );
    if (outsideRadius != null) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Di luar radius checkpoint'),
          content: Text('$outsideRadius Dekati titik checkpoint lalu scan ulang.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
      if (mounted) _resetProcessing();
      return;
    }

    // Durasi dari QR tervalidasi sampai bukti dikirim; server menolak bila
    // kurang dari minimum dwell checkpoint.
    final dwellSeconds = DateTime.now().difference(validatedAt).inSeconds;

    bloc.add(RecordPatrolEventRequested(
      patrolSessionId: widget.session.id,
      checkpointId: valid.checkpoint.id,
      guardUserId: widget.session.guardUserId,
      sequenceNumber: valid.routeCheckpoint.sequenceOrder,
      scannedAt: DateTime.now(),
      photoRequired: photoRequired,
      photoPath: first?.path,
      photoSha256: first?.sha256,
      photoFileSize: first?.fileSize,
      photoUnavailableReason: outcome.photoUnavailableReason,
      selfiePath: selfie?.path,
      selfieSha256: selfie?.sha256,
      selfieFileSize: selfie?.fileSize,
      selfieUnavailableReason: selfieUnavailableReason,
      qrSignature: qrSignature,
      qrPublicKeyUsed: qrPublicKeyUsed,
      gpsLatitude: position?.latitude,
      gpsLongitude: position?.longitude,
      gpsAccuracyM: position?.accuracy,
      dwellSeconds: dwellSeconds,
      extraPhotos: extras,
    ));
    _recordChecklist(bloc, valid, outcome);
  }

  void _recordChecklist(
    PatrolBloc bloc,
    ScanValid valid,
    _ChecklistOutcome outcome,
  ) {
    if (outcome.results.isEmpty) return;
    bloc.add(RecordChecklistRequested(
      patrolSessionId: widget.session.id,
      checkpointId: valid.checkpoint.id,
      results: outcome.results,
      checkedAt: DateTime.now(),
    ));
  }

  /// Best-effort GPS for the checkpoint event. A missing fix must never block
  /// the patrol, so failures and denials return null.
  Future<Position?> _captureLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  bool _photoIssue(
    bool photoRequired,
    List<CapturedPhoto> photos,
    String? photoUnavailableReason,
  ) {
    return evidenceIssue(
          photoRequired: photoRequired,
          hasPhoto: photos.isNotEmpty,
          selfieRequired: false,
          hasSelfie: true,
          photoUnavailableReason: photoUnavailableReason,
        ) ==
        'photo';
  }

  Future<_SelfieDecision?> _resolveSelfieChallenge() async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Selfie acak'),
        content: const Text(
          'Checkpoint ini dipilih untuk selfie acak sebagai verifikasi kehadiran. Kamera depan akan dibuka. Selfie tidak bisa dilewati tanpa alasan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'unavailable'),
            child: const Text('Tidak bisa selfie'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'camera'),
            child: const Text('Ambil selfie'),
          ),
        ],
      ),
    );

    if (!mounted) return null;

    if (choice == 'camera') {
      final captured = await Navigator.push<List<CapturedPhoto>>(
        context,
        SlidePageRoute(
          builder: (_) => const CheckpointCameraScreen(
            initialLens: CameraLensDirection.front,
            multi: false,
            title: 'Selfie patroli',
          ),
        ),
      );
      if (!mounted) return null;
      if (captured != null && captured.isNotEmpty) {
        return _SelfieDecision(photo: captured.first);
      }
      // Camera cancelled: fall through to the mandatory reason prompt.
    }

    final reason = await _askEvidenceReason(
      context,
      title: 'Alasan tidak bisa selfie',
      hint: 'Contoh: kamera depan tidak berfungsi',
    );
    return reason == null ? null : _SelfieDecision(reason: reason);
  }

  Future<String?> _askEvidenceReason(
    BuildContext hostContext, {
    required String title,
    required String hint,
  }) {
    final controller = TextEditingController();
    var error = '';

    return showDialog<String>(
      context: hostContext,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jelaskan alasan Anda (minimal $evidenceReasonMinLength karakter) agar supervisor dapat meninjaunya.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: hint,
                  border: const OutlineInputBorder(),
                  errorText: error.isEmpty ? null : error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (!evidenceReasonIsValid(value)) {
                  setDialogState(() {
                    error = 'Alasan minimal $evidenceReasonMinLength karakter.';
                  });
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Simpan alasan'),
            ),
          ],
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  Future<_ChecklistOutcome?> _showChecklistSheet(
    ScanValid valid, {
    required bool photoRequired,
  }) {
    final results = <String, String>{};
    final notes = <String, TextEditingController>{
      for (final item in valid.checklistItems) item.itemKey: TextEditingController(),
    };
    final urgencies = <String, String>{};
    final handlingStatuses = <String, String>{};
    final resolutionNotes = <String, TextEditingController>{
      for (final item in valid.checklistItems)
        item.itemKey: TextEditingController(),
    };
    final findingPhotos = <String, List<CapturedPhoto>>{};
    final resolutionPhotos = <String, List<CapturedPhoto>>{};
    final photos = <CapturedPhoto>[];
    String? photoUnavailableReason;
    var errors = <String>[];

    final sheet = showModalBottomSheet<_ChecklistOutcome>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            _ChecklistOutcome current() => _ChecklistOutcome(
                  results: [
                    for (final item in valid.checklistItems)
                      if (results[item.itemKey] != null)
                        ChecklistResult(
                          itemKey: item.itemKey,
                          label: item.label,
                          result: results[item.itemKey]!,
                          note: notes[item.itemKey]?.text,
                          urgency: urgencies[item.itemKey],
                          handlingStatus:
                              handlingStatuses[item.itemKey] ?? 'open',
                          resolutionNote:
                              resolutionNotes[item.itemKey]?.text,
                          photos: findingPhotos[item.itemKey] ?? const [],
                          resolutionPhotos:
                              resolutionPhotos[item.itemKey] ?? const [],
                        ),
                  ],
                  photos: List.of(photos),
                  photoUnavailableReason: photoUnavailableReason,
                );

            Future<void> addPhoto() async {
              final captured = await Navigator.push<List<CapturedPhoto>>(
                context,
                SlidePageRoute(
                  builder: (_) => const CheckpointCameraScreen(
                    title: 'Foto temuan',
                  ),
                ),
              );
              if (captured == null || captured.isEmpty) return;
              setSheetState(() => photos.addAll(captured));
            }

            Future<void> addFindingPhoto(
              String itemKey, {
              required bool resolution,
            }) async {
              final captured = await Navigator.push<List<CapturedPhoto>>(
                context,
                SlidePageRoute(
                  builder: (_) => CheckpointCameraScreen(
                    title: resolution ? 'Foto sesudah' : 'Foto temuan',
                  ),
                ),
              );
              if (captured == null || captured.isEmpty) return;
              setSheetState(() {
                final target =
                    resolution ? resolutionPhotos : findingPhotos;
                target.putIfAbsent(itemKey, () => []).addAll(captured);
              });
            }

            final glass = GlassColors.of(sheetContext);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: glass.sheet,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  border: Border(top: BorderSide(color: glass.border)),
                ),
                child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(top: 12),
                      decoration: BoxDecoration(
                        color: glass.textMuted.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hasil checkpoint',
                            style: Theme.of(sheetContext).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            valid.routeCheckpoint.displayName,
                            style: Theme.of(sheetContext).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          if (valid.checklistItems.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text('Tidak ada checklist untuk checkpoint ini.'),
                            )
                          else
                            for (final item in valid.checklistItems) ...[
                              Text(
                                item.label,
                                style: Theme.of(sheetContext).textTheme.titleSmall,
                              ),
                              if ((item.description ?? '').isNotEmpty)
                                Text(
                                  item.description!,
                                  style: Theme.of(sheetContext).textTheme.bodySmall,
                                ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                children: [
                                  for (final option in const {
                                    'pass': 'Lulus',
                                    'fail': 'Temuan',
                                    'not_applicable': 'Tidak berlaku',
                                  }.entries)
                                    ChoiceChip(
                                      label: Text(option.value),
                                      selected: results[item.itemKey] == option.key,
                                      onSelected: (_) => setSheetState(
                                        () => results[item.itemKey] = option.key,
                                      ),
                                    ),
                                ],
                              ),
                              if (results[item.itemKey] == 'fail') ...[
                                const SizedBox(height: 8),
                                TextField(
                                  controller: notes[item.itemKey],
                                  decoration: const InputDecoration(
                                    labelText: 'Catatan temuan',
                                    border: OutlineInputBorder(),
                                  ),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Urgensi temuan',
                                    style: Theme.of(sheetContext)
                                        .textTheme
                                        .labelLarge,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final option
                                        in findingUrgencyLabels.entries)
                                      FindingUrgencyChip(
                                        urgency: option.key,
                                        label: option.value,
                                        selected:
                                            urgencies[item.itemKey] ==
                                                option.key,
                                        onSelected: (_) => setSheetState(
                                          () => urgencies[item.itemKey] =
                                              option.key,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Belum ditangani'),
                                      selected:
                                          (handlingStatuses[item.itemKey] ??
                                                  'open') ==
                                              'open',
                                      onSelected: (_) => setSheetState(
                                        () => handlingStatuses[item.itemKey] =
                                            'open',
                                      ),
                                    ),
                                    ChoiceChip(
                                      label: const Text(
                                        'Sudah ditangani langsung',
                                      ),
                                      selected:
                                          handlingStatuses[item.itemKey] ==
                                              'resolved',
                                      onSelected: (_) => setSheetState(
                                        () => handlingStatuses[item.itemKey] =
                                            'resolved',
                                      ),
                                    ),
                                  ],
                                ),
                                if (handlingStatuses[item.itemKey] ==
                                    'resolved') ...[
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: resolutionNotes[item.itemKey],
                                    decoration: const InputDecoration(
                                      labelText: 'Catatan penyelesaian',
                                      border: OutlineInputBorder(),
                                    ),
                                    maxLines: 2,
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => addFindingPhoto(
                                        item.itemKey,
                                        resolution: false,
                                      ),
                                      icon: const Icon(
                                        Icons.photo_camera_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        (findingPhotos[item.itemKey]
                                                    ?.length ??
                                                0) ==
                                            0
                                            ? 'Foto temuan'
                                            : 'Foto temuan (${findingPhotos[item.itemKey]!.length})',
                                      ),
                                    ),
                                    if (handlingStatuses[item.itemKey] ==
                                        'resolved')
                                      OutlinedButton.icon(
                                        onPressed: () => addFindingPhoto(
                                          item.itemKey,
                                          resolution: true,
                                        ),
                                        icon: const Icon(
                                          Icons.photo_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          (resolutionPhotos[item.itemKey]
                                                      ?.length ??
                                                  0) ==
                                              0
                                              ? 'Foto sesudah'
                                              : 'Foto sesudah (${resolutionPhotos[item.itemKey]!.length})',
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              const Divider(height: 24),
                            ],
                          if (photoRequired) ...[
                            const SizedBox(height: 8),
                            Text(
                              photos.isEmpty
                                  ? 'Foto wajib untuk checkpoint ini.'
                                  : 'Foto wajib sudah diambil.',
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: photos.isEmpty
                                        ? Theme.of(sheetContext)
                                            .colorScheme
                                            .error
                                        : null,
                                  ),
                            ),
                          ],
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: addPhoto,
                                icon: const Icon(Icons.add_a_photo),
                                label: Text(
                                  photos.isEmpty
                                      ? 'Tambah foto'
                                      : 'Tambah foto (${photos.length})',
                                ),
                              ),
                              if (photoRequired &&
                                  photos.isEmpty) ...[
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () async {
                                    final reason = await _askEvidenceReason(
                                      sheetContext,
                                      title: 'Alasan tidak bisa foto',
                                      hint: 'Contoh: kamera perangkat rusak',
                                    );
                                    if (reason == null || !sheetContext.mounted) {
                                      return;
                                    }
                                    setSheetState(() {
                                      photoUnavailableReason = reason;
                                      errors = [];
                                    });
                                  },
                                  child: Text(
                                    photoUnavailableReason == null
                                        ? 'Tidak bisa foto'
                                        : 'Ubah alasan',
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (photoUnavailableReason != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Alasan: $photoUnavailableReason',
                                style: Theme.of(sheetContext)
                                    .textTheme
                                    .bodySmall,
                              ),
                            ),
                          if (photos.isNotEmpty)
                            SizedBox(
                              height: 64,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: photos.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 8),
                                itemBuilder: (context, index) => GestureDetector(
                                  onTap: () => showPhotoFilePreview(
                                    context,
                                    path: photos[index].path,
                                    title: 'Foto checkpoint',
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      File(photos[index].path),
                                      width: 64,
                                      height: 64,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (errors.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(sheetContext)
                                    .colorScheme
                                    .errorContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final error in errors)
                                    Text(
                                      error,
                                      style: TextStyle(
                                        color: Theme.of(sheetContext)
                                            .colorScheme
                                            .onErrorContainer,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () async {
                                if (_photoIssue(photoRequired, photos, photoUnavailableReason)) {
                                  setSheetState(() => errors = [
                                        'Foto wajib: ambil foto atau pilih "Tidak bisa foto".',
                                      ]);
                                  return;
                                }
                                final confirmed = await showDialog<bool>(
                                  context: sheetContext,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Tandai tanpa temuan?'),
                                    content: const Text(
                                      'Semua item checklist akan ditandai Lulus. Gunakan ini hanya setelah memeriksa checkpoint.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Batal'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: const Text('Ya, tanpa temuan'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true) return;
                                Navigator.pop(
                                  sheetContext,
                                  _ChecklistOutcome(
                                    results: [
                                      for (final item in valid.checklistItems)
                                        ChecklistResult(
                                          itemKey: item.itemKey,
                                          label: item.label,
                                          result: 'pass',
                                        ),
                                    ],
                                    photos: List.of(photos),
                                    photoUnavailableReason:
                                        photoUnavailableReason,
                                  ),
                                );
                              },
                              child: Text(
                                valid.checklistItems.isEmpty
                                    ? 'Lanjut tanpa temuan'
                                    : 'Tidak ada temuan',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: () {
                                final found = validateChecklistAnswers(
                                  items: valid.checklistItems,
                                  results: results,
                                  notes: {
                                    for (final entry in notes.entries)
                                      entry.key: entry.value.text,
                                  },
                                  urgencies: urgencies,
                                  handlingStatuses: handlingStatuses,
                                  resolutionNotes: {
                                    for (final entry in resolutionNotes.entries)
                                      entry.key: entry.value.text,
                                  },
                                );
                                if (found.isNotEmpty) {
                                  setSheetState(() => errors = found);
                                  return;
                                }
                                if (_photoIssue(photoRequired, photos, photoUnavailableReason)) {
                                  setSheetState(() => errors = [
                                        'Foto wajib: ambil foto atau pilih "Tidak bisa foto".',
                                      ]);
                                  return;
                                }
                                HapticFeedback.lightImpact();
                                Navigator.pop(sheetContext, current());
                              },
                              child: const Text('Simpan'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ),
              ),
            );
          },
        );
      },
    );

    sheet.whenComplete(() {
      for (final controller in notes.values) {
        controller.dispose();
      }
      for (final controller in resolutionNotes.values) {
        controller.dispose();
      }
    });
    return sheet;
  }

  void _resetProcessing() {
    if (mounted) {
      setState(() => _saving = false);
    }
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _lastScannedCode = null;
        });
      }
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }
}

class _ChecklistOutcome {
  final List<ChecklistResult> results;
  final List<CapturedPhoto> photos;
  final String? photoUnavailableReason;

  const _ChecklistOutcome({
    required this.results,
    this.photos = const [],
    this.photoUnavailableReason,
  });
}

class _SelfieDecision {
  final CapturedPhoto? photo;
  final String? reason;

  const _SelfieDecision({this.photo, this.reason});
}
