import 'dart:io';

import 'package:secpat_mobile/features/update/data/update_download_service.dart';
import 'package:secpat_mobile/features/update/data/update_platform.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';

class ApkVerificationException implements Exception {
  const ApkVerificationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Verifikasi akhir APK di disk sebelum tombol pemasangan ditampilkan:
/// ukuran, SHA-256 streaming, package, versionCode/versionName, dan sertifikat
/// penandatangan. APK yang gagal diverifikasi selalu dihapus.
class ApkVerifier {
  ApkVerifier({required UpdatePlatform platform}) : _platform = platform;

  final UpdatePlatform _platform;

  Future<void> verify({
    required String path,
    required AndroidUpdateInfo info,
  }) async {
    final file = File(path);
    try {
      if (!await file.exists()) {
        throw const ApkVerificationException('File APK tidak ditemukan.');
      }

      final size = await file.length();
      if (size != info.fileSize) {
        throw const ApkVerificationException(
          'Ukuran APK tidak sesuai dengan manifest.',
        );
      }

      final sha256 = await sha256FileHex(file);
      if (sha256 != info.sha256.toLowerCase()) {
        throw const ApkVerificationException(
          'Checksum SHA-256 APK tidak sesuai dengan manifest.',
        );
      }

      UpdateInspection inspection;
      try {
        inspection = await _platform.inspectApk(path);
      } catch (_) {
        throw const ApkVerificationException(
          'APK tidak dapat diperiksa oleh sistem Android.',
        );
      }

      if (inspection.packageName != info.appId) {
        throw const ApkVerificationException(
          'Package APK tidak sesuai dengan aplikasi TVRI Security.',
        );
      }
      if (inspection.versionCode != info.versionCode) {
        throw const ApkVerificationException(
          'versionCode APK tidak sesuai dengan manifest.',
        );
      }
      if (inspection.versionName != info.version) {
        throw const ApkVerificationException(
          'versionName APK tidak sesuai dengan manifest.',
        );
      }

      final expectedSigner = info.signerCertSha256.toLowerCase();
      if (inspection.signers.length != 1 ||
          inspection.signers.single.toLowerCase() != expectedSigner) {
        throw const ApkVerificationException(
          'Sertifikat penandatangan APK tidak sesuai dengan rilis resmi.',
        );
      }
    } on ApkVerificationException {
      await _deleteQuietly(file);
      rethrow;
    } catch (_) {
      await _deleteQuietly(file);
      throw const ApkVerificationException('Verifikasi APK gagal.');
    }
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
