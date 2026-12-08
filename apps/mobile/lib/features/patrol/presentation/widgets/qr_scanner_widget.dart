import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/qr_payload.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';
import 'package:secpat_mobile/features/patrol/presentation/widgets/gps_photo_widget.dart';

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

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController controller = MobileScannerController();
  bool _isProcessing = false;
  String? _lastScannedCode;
  bool _torchEnabled = false;

  @override
  void dispose() {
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
        appBar: AppBar(
          title: const Text('Scan QR Code'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Stack(
          children: [
            MobileScanner(
              controller: controller,
              onDetect: _onDetect,
            ),
            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            Positioned(
              bottom: 100,
              left: 24,
              right: 24,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Arahkan kamera ke QR Code checkpoint',
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Checkpoint: ${widget.routeCheckpoint.checkpointId}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      if (widget.routeCheckpoint.photoRequired) ...[
                        const SizedBox(height: 8),
                        const Chip(
                          label: Text('Foto diperlukan'),
                          avatar: Icon(Icons.camera_alt, size: 16),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 200,
              right: 24,
              child: FloatingActionButton(
                mini: true,
                onPressed: () {
                  controller.toggleTorch();
                  setState(() {
                    _torchEnabled = !_torchEnabled;
                  });
                },
                child: Icon(_torchEnabled ? Icons.flash_on : Icons.flash_off),
              ),
            ),
          ],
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

  void _handleValidScan(ScanValid valid) {
    final raw = _lastScannedCode;
    final payload = raw == null ? null : QrPayload.tryParse(raw);
    final qrSignature = payload?.signature ?? '';
    final qrPublicKeyUsed = payload?.publicKeyId ?? '';

    final needsMedia =
        widget.routeCheckpoint.photoRequired || valid.selfieRequired;
    if (needsMedia) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => BlocProvider.value(
            value: context.read<PatrolBloc>(),
            child: GpsPhotoScreen(
              session: widget.session,
              scan: valid,
              qrSignature: qrSignature,
              qrPublicKeyUsed: qrPublicKeyUsed,
            ),
          ),
        ),
      );
      return;
    }

    context.read<PatrolBloc>().add(RecordPatrolEventRequested(
          patrolSessionId: widget.session.id,
          checkpointId: valid.checkpoint.id,
          guardUserId: widget.session.guardUserId,
          sequenceNumber: valid.routeCheckpoint.sequenceOrder,
          scannedAt: DateTime.now(),
          photoRequired: false,
          qrSignature: qrSignature,
          qrPublicKeyUsed: qrPublicKeyUsed,
        ));
  }

  void _resetProcessing() {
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
