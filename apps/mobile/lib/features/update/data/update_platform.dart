import 'package:flutter/services.dart';
import 'package:secpat_mobile/features/update/domain/app_version_info.dart';

class UpdatePlatformException implements Exception {
  const UpdatePlatformException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UpdateInspection {
  const UpdateInspection({
    required this.packageName,
    required this.versionCode,
    required this.versionName,
    required this.signers,
  });

  final String packageName;
  final int versionCode;
  final String versionName;
  final List<String> signers;

  factory UpdateInspection.fromMap(Map<Object?, Object?> map) {
    final packageName = map['packageName'];
    final versionCode = map['versionCode'];
    final versionName = map['versionName'];
    final rawSigners = map['signers'];
    final signers = <String>[];
    if (rawSigners is List) {
      for (final entry in rawSigners) {
        if (entry is String && entry.isNotEmpty) {
          signers.add(entry.replaceAll(':', '').toLowerCase());
        }
      }
    } else if (map['signerSha256'] is String) {
      signers.add(
        (map['signerSha256'] as String).replaceAll(':', '').toLowerCase(),
      );
    }

    if (packageName is! String ||
        versionCode is! num ||
        versionName is! String) {
      throw const FormatException('Hasil inspeksi APK tidak lengkap.');
    }

    return UpdateInspection(
      packageName: packageName,
      versionCode: versionCode.toInt(),
      versionName: versionName,
      signers: signers,
    );
  }
}

/// Gateway native Android: versi terpasang, inspeksi APK, izin pemasangan,
/// dan pembukaan pemasang sistem.
class DeviceModelInfo {
  const DeviceModelInfo({this.manufacturer, this.model});
  final String? manufacturer;
  final String? model;
}

abstract interface class UpdatePlatform {
  Future<AppVersionInfo> getCurrentVersion();
  Future<UpdateInspection> inspectApk(String path);
  Future<bool> canRequestPackageInstalls();
  Future<void> openInstallPermissionSettings();
  Future<bool> installApk(String path);
  Future<DeviceModelInfo> getDeviceModel();
}

class MethodChannelUpdatePlatform implements UpdatePlatform {
  MethodChannelUpdatePlatform({
    MethodChannel channel = const MethodChannel('com.tvri.security/app_update'),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<AppVersionInfo> getCurrentVersion() async {
    final result = await _channel.invokeMethod<Object?>('getCurrentVersion');
    if (result is! Map) {
      throw const UpdatePlatformException('Versi aplikasi tidak terbaca.');
    }
    final map = Map<Object?, Object?>.from(result);
    final versionName = map['versionName'];
    final versionCode = map['versionCode'];
    if (versionName is! String || versionCode is! num) {
      throw const UpdatePlatformException('Data versi aplikasi tidak valid.');
    }
    return AppVersionInfo(
      versionName: versionName,
      versionCode: versionCode.toInt(),
    );
  }

  @override
  Future<UpdateInspection> inspectApk(String path) async {
    final result = await _channel.invokeMapMethod<Object?, Object?>(
      'inspectApk',
      {'path': path},
    );
    if (result == null) {
      throw const UpdatePlatformException('APK tidak dapat diperiksa.');
    }
    try {
      return UpdateInspection.fromMap(result);
    } on FormatException catch (error) {
      throw UpdatePlatformException(error.message);
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ??
        false;
  }

  @override
  Future<void> openInstallPermissionSettings() {
    return _channel.invokeMethod<void>('openInstallPermissionSettings');
  }

  @override
  Future<bool> installApk(String path) async {
    return await _channel.invokeMethod<bool>('installApk', {'path': path}) ??
        false;
  }

  @override
  Future<DeviceModelInfo> getDeviceModel() async {
    final result = await _channel.invokeMethod<Object?>('getDeviceInfo');
    if (result is! Map) return const DeviceModelInfo();
    final map = Map<Object?, Object?>.from(result);
    return DeviceModelInfo(
      manufacturer: map['manufacturer'] as String?,
      model: map['model'] as String?,
    );
  }
}
