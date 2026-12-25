import 'package:equatable/equatable.dart';

const String updateAppId = 'com.tvri.security';
const String updatePlatform = 'android';

/// Metadata rilis yang dinormalisasi dari API update Android.
class AndroidUpdateInfo extends Equatable {
  const AndroidUpdateInfo({
    required this.appId,
    required this.platform,
    required this.channel,
    required this.version,
    required this.versionCode,
    required this.minimumSupportedVersionCode,
    required this.mandatoryUpdate,
    required this.apkAsset,
    required this.downloadUrl,
    required this.sha256,
    required this.fileSize,
    required this.signerCertSha256,
    this.publishedAt,
    this.releaseNotes,
    this.releaseUrl,
  });

  final String appId;
  final String platform;
  final String channel;
  final String version;
  final int versionCode;
  final int minimumSupportedVersionCode;
  final bool mandatoryUpdate;
  final String apkAsset;
  final String downloadUrl;
  final String sha256;
  final int fileSize;
  final String signerCertSha256;
  final String? publishedAt;
  final String? releaseNotes;
  final String? releaseUrl;

  bool isNewerThan(int currentVersionCode) => versionCode > currentVersionCode;

  bool isMandatoryFor(int currentVersionCode) =>
      mandatoryUpdate || currentVersionCode < minimumSupportedVersionCode;

  static final RegExp _semver = RegExp(
    r'^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$',
  );
  static final RegExp _hex64 = RegExp(r'^[0-9a-fA-F]{64}$');

  factory AndroidUpdateInfo.fromJson(Map<String, dynamic> json) {
    String requireString(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('Field $key tidak valid.');
      }
      return value;
    }

    int requireInt(String key) {
      final value = json[key];
      if (value is int) return value;
      if (value is num && value == value.roundToDouble()) return value.toInt();
      throw FormatException('Field $key harus berupa angka.');
    }

    bool requireBool(String key) {
      final value = json[key];
      if (value is bool) return value;
      throw FormatException('Field $key harus berupa boolean.');
    }

    String? optionalString(String key) {
      final value = json[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    final appId = requireString('app_id');
    final platform = requireString('platform');
    final channel = requireString('channel');
    final version = requireString('version');
    if (!_semver.hasMatch(version)) {
      throw const FormatException('Versi pembaruan bukan SemVer yang valid.');
    }

    final versionCode = requireInt('version_code');
    final minimumSupported = requireInt('minimum_supported_version_code');
    if (versionCode <= 0) {
      throw const FormatException('version_code harus lebih besar dari nol.');
    }
    if (minimumSupported < 0 || minimumSupported > versionCode) {
      throw const FormatException(
        'minimum_supported_version_code tidak valid.',
      );
    }

    final mandatory = requireBool('mandatory_update');
    final apkAsset = requireString('apk_asset');
    final downloadUrl = requireString('download_url');
    final uri = Uri.tryParse(downloadUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        uri.userInfo.isNotEmpty) {
      throw const FormatException('download_url harus HTTPS dari github.com.');
    }

    final sha256 = requireString('sha256');
    if (!_hex64.hasMatch(sha256)) {
      throw const FormatException('sha256 tidak valid.');
    }

    final fileSize = requireInt('file_size');
    if (fileSize <= 0) {
      throw const FormatException('file_size harus lebih besar dari nol.');
    }

    final signer = requireString('signer_cert_sha256');
    if (!_hex64.hasMatch(signer)) {
      throw const FormatException('signer_cert_sha256 tidak valid.');
    }

    return AndroidUpdateInfo(
      appId: appId,
      platform: platform,
      channel: channel,
      version: version,
      versionCode: versionCode,
      minimumSupportedVersionCode: minimumSupported,
      mandatoryUpdate: mandatory,
      apkAsset: apkAsset,
      downloadUrl: downloadUrl,
      sha256: sha256.toLowerCase(),
      fileSize: fileSize,
      signerCertSha256: signer.toLowerCase(),
      publishedAt: optionalString('published_at'),
      releaseNotes: optionalString('release_notes'),
      releaseUrl: optionalString('release_url'),
    );
  }

  Map<String, dynamic> toJson() => {
    'app_id': appId,
    'platform': platform,
    'channel': channel,
    'version': version,
    'version_code': versionCode,
    'minimum_supported_version_code': minimumSupportedVersionCode,
    'mandatory_update': mandatoryUpdate,
    'apk_asset': apkAsset,
    'download_url': downloadUrl,
    'sha256': sha256,
    'file_size': fileSize,
    'signer_cert_sha256': signerCertSha256,
    'published_at': publishedAt,
    'release_notes': releaseNotes,
    'release_url': releaseUrl,
  };

  @override
  List<Object?> get props => [
    appId,
    platform,
    channel,
    version,
    versionCode,
    minimumSupportedVersionCode,
    mandatoryUpdate,
    apkAsset,
    downloadUrl,
    sha256,
    fileSize,
    signerCertSha256,
    publishedAt,
    releaseNotes,
    releaseUrl,
  ];
}
