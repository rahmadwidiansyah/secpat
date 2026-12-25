import 'dart:async';

import 'package:flutter/material.dart';
import 'package:secpat_mobile/core/theme/app_tokens.dart';
import 'package:secpat_mobile/features/update/data/apk_verifier.dart';
import 'package:secpat_mobile/features/update/data/update_download_service.dart';
import 'package:secpat_mobile/features/update/data/update_service.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';

Future<void> showUpdateAvailableDialog({
  required BuildContext context,
  required UpdateGateway gateway,
  required AndroidUpdateInfo info,
  required int currentVersionCode,
}) {
  final mandatory = info.isMandatoryFor(currentVersionCode);
  return showDialog<void>(
    context: context,
    barrierDismissible: !mandatory,
    builder: (_) => UpdateDialog(
      gateway: gateway,
      info: info,
      currentVersionCode: currentVersionCode,
    ),
  );
}

enum _UpdateDialogStage { prompt, downloading, verifying, ready, failed }

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.gateway,
    required this.info,
    required this.currentVersionCode,
  });

  final UpdateGateway gateway;
  final AndroidUpdateInfo info;
  final int currentVersionCode;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  _UpdateDialogStage _stage = _UpdateDialogStage.prompt;
  UpdateDownloadHandle? _handle;
  double? _progress;
  String? _apkPath;
  String? _errorMessage;
  String? _installNotice;
  int _generation = 0;

  bool get _mandatory => widget.info.isMandatoryFor(widget.currentVersionCode);

  @override
  void dispose() {
    _generation++;
    _handle?.cancel();
    super.dispose();
  }

  void _startDownload() {
    if (_stage == _UpdateDialogStage.downloading ||
        _stage == _UpdateDialogStage.verifying) {
      return;
    }

    final generation = ++_generation;
    setState(() {
      _stage = _UpdateDialogStage.downloading;
      _progress = 0;
      _apkPath = null;
      _errorMessage = null;
      _installNotice = null;
    });

    UpdateDownloadHandle handle;
    try {
      handle = widget.gateway.startDownload(
        widget.info,
        onProgress: (fraction) {
          if (!mounted || generation != _generation) return;
          setState(() {
            _progress = fraction;
            if (fraction != null && fraction >= 1) {
              _stage = _UpdateDialogStage.verifying;
            }
          });
        },
      );
    } catch (error) {
      _handle = null;
      _setFailed(error, generation);
      return;
    }
    _handle = handle;
    unawaited(_awaitDownload(handle, generation));
  }

  Future<void> _awaitDownload(
    UpdateDownloadHandle handle,
    int generation,
  ) async {
    try {
      final path = await handle.result;
      if (!mounted || generation != _generation) return;
      setState(() {
        _apkPath = path;
        _stage = _UpdateDialogStage.ready;
        _progress = 1;
        _handle = null;
      });
    } on UpdateDownloadCancelled {
      if (!mounted || generation != _generation) return;
      setState(() {
        _stage = _UpdateDialogStage.prompt;
        _progress = null;
        _handle = null;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      _setFailed(error, generation);
    }
  }

  void _setFailed(Object error, int generation) {
    if (!mounted || generation != _generation) return;
    setState(() {
      _stage = _UpdateDialogStage.failed;
      _errorMessage = _describeError(error);
      _handle = null;
    });
  }

  void _cancelDownload() {
    _generation++;
    _handle?.cancel();
    _handle = null;
    if (!mounted) return;
    setState(() {
      _stage = _UpdateDialogStage.prompt;
      _progress = null;
    });
  }

  Future<void> _install() async {
    final path = _apkPath;
    if (path == null) return;

    try {
      final allowed = await widget.gateway.canRequestPackageInstalls();
      if (!mounted) return;
      if (!allowed) {
        setState(() {
          _installNotice =
              'Izinkan pemasangan aplikasi dari TVRI Security di pengaturan, '
              'lalu kembali dan tekan Pasang Pembaruan.';
        });
        await widget.gateway.openInstallPermissionSettings();
        return;
      }

      setState(() {
        _installNotice = 'Membuka pemasang aplikasi Android...';
      });
      final started = await widget.gateway.installApk(path);
      if (!mounted) return;
      setState(() {
        _installNotice = started
            ? 'Lanjutkan pemasangan di layar sistem Android, lalu buka kembali '
                  'aplikasi. Data patroli tetap tersimpan.'
            : 'Pemasang Android tidak dapat dibuka. Coba lagi.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _installNotice = 'Gagal membuka pemasang aplikasi Android. Coba lagi.';
      });
    }
  }

  static String _describeError(Object error) {
    if (error is UpdateDownloadException) return error.message;
    if (error is ApkVerificationException) return error.message;
    if (error is UpdateDownloadCancelled) return 'Unduhan dibatalkan.';
    return 'Pembaruan gagal diproses. Coba lagi.';
  }

  static String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = widget.info;
    final notes = info.releaseNotes?.trim();

    return PopScope(
      canPop: !_mandatory,
      child: AlertDialog(
        icon: Icon(
          _mandatory ? Icons.system_update_alt : Icons.new_releases_outlined,
          color: theme.colorScheme.primary,
        ),
        title: Text(_mandatory ? 'Pembaruan Wajib' : 'Pembaruan Tersedia'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Versi ${info.version} (kode ${info.versionCode}) tersedia. '
                'Versi terpasang: kode ${widget.currentVersionCode}.',
                style: theme.textTheme.bodyMedium,
              ),
              if (_mandatory) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Pembaruan ini wajib dipasang untuk melanjutkan penggunaan '
                  'aplikasi.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (notes != null && notes.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text('Catatan rilis', style: theme.textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(notes, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                'Ukuran unduhan: ${_formatBytes(info.fileSize)} • '
                'SHA-256 diverifikasi sebelum pemasangan.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildStageContent(theme),
              if (_installNotice != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _installNotice!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: _buildActions(context),
      ),
    );
  }

  Widget _buildStageContent(ThemeData theme) {
    switch (_stage) {
      case _UpdateDialogStage.prompt:
        return const SizedBox.shrink();
      case _UpdateDialogStage.downloading:
        final fraction = _progress ?? 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: fraction.clamp(0.0, 1.0)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Mengunduh APK... ${(fraction.clamp(0.0, 1.0) * 100).round()}%',
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      case _UpdateDialogStage.verifying:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LinearProgressIndicator(value: 1),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Memverifikasi ukuran, SHA-256, paket, versi, dan sertifikat APK...',
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      case _UpdateDialogStage.ready:
        return Row(
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'APK terverifikasi dan siap dipasang.',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      case _UpdateDialogStage.failed:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 18, color: theme.colorScheme.error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                _errorMessage ?? 'Pembaruan gagal diproses.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
        );
    }
  }

  List<Widget> _buildActions(BuildContext context) {
    switch (_stage) {
      case _UpdateDialogStage.prompt:
      case _UpdateDialogStage.failed:
        return [
          if (!_mandatory)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Nanti'),
            ),
          FilledButton(
            onPressed: _startDownload,
            child: Text(
              _stage == _UpdateDialogStage.failed
                  ? 'Coba Lagi'
                  : _mandatory
                  ? 'Unduh Sekarang'
                  : 'Unduh Pembaruan',
            ),
          ),
        ];
      case _UpdateDialogStage.downloading:
        return [
          TextButton(onPressed: _cancelDownload, child: const Text('Batal')),
        ];
      case _UpdateDialogStage.verifying:
        return const [];
      case _UpdateDialogStage.ready:
        return [
          if (!_mandatory)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          FilledButton(
            onPressed: _install,
            child: const Text('Pasang Pembaruan'),
          ),
        ];
    }
  }
}
