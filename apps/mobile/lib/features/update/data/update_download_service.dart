import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';

class UpdateDownloadException implements Exception {
  const UpdateDownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UpdateDownloadCancelled implements Exception {
  const UpdateDownloadCancelled();
}

class DownloadProgress {
  const DownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
  });

  final int receivedBytes;
  final int totalBytes;

  double get fraction {
    if (totalBytes <= 0) return 0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }
}

class DownloadedApk {
  const DownloadedApk({
    required this.path,
    required this.sizeBytes,
    required this.sha256,
  });

  final String path;
  final int sizeBytes;
  final String sha256;
}

typedef DirectoryProvider = Future<Directory> Function();
typedef DownloadUrlValidator = bool Function(Uri uri);

/// Mengunduh APK langsung dari asset GitHub secara streaming, menghitung
/// SHA-256 sambil menulis, dan memvalidasi ukuran serta checksum.
class UpdateDownloadService {
  UpdateDownloadService({
    Dio? dio,
    DirectoryProvider? tempDirectoryProvider,
    DownloadUrlValidator? urlValidator,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               followRedirects: true,
               maxRedirects: 5,
               connectTimeout: const Duration(seconds: 30),
               receiveTimeout: const Duration(minutes: 2),
             ),
           ),
       _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory,
       _urlValidator = urlValidator ?? _isAllowedGithubUrl;

  final Dio _dio;
  final DirectoryProvider _tempDirectoryProvider;
  final DownloadUrlValidator _urlValidator;

  static bool _isAllowedGithubUrl(Uri uri) =>
      uri.scheme == 'https' && uri.host == 'github.com' && uri.userInfo.isEmpty;

  Future<DownloadedApk> downloadAndHash(
    AndroidUpdateInfo info, {
    required void Function(DownloadProgress progress) onProgress,
    required CancelToken cancelToken,
  }) async {
    final uri = Uri.tryParse(info.downloadUrl);
    if (uri == null || !_urlValidator(uri)) {
      throw const UpdateDownloadException(
        'URL unduhan pembaruan tidak diizinkan.',
      );
    }
    if (info.fileSize <= 0) {
      throw const UpdateDownloadException(
        'Ukuran APK pada manifest tidak valid.',
      );
    }

    final baseDirectory = await _tempDirectoryProvider();
    final directory = Directory('${baseDirectory.path}/update');
    await directory.create(recursive: true);
    await _cleanupDirectory(directory);

    final partFile = File(
      '${directory.path}/tvri-security-${info.versionCode}.apk.part',
    );
    final finalFile = File(
      '${directory.path}/tvri-security-${info.versionCode}.apk',
    );
    if (await partFile.exists()) await partFile.delete();
    if (await finalFile.exists()) await finalFile.delete();

    Response<ResponseBody> response;
    try {
      response = await _dio.get<ResponseBody>(
        info.downloadUrl,
        options: Options(
          responseType: ResponseType.stream,
          followRedirects: true,
          maxRedirects: 5,
          headers: {Headers.acceptHeader: 'application/octet-stream'},
        ),
        cancelToken: cancelToken,
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error) || cancelToken.isCancelled) {
        throw const UpdateDownloadCancelled();
      }
      throw UpdateDownloadException(_describeDio(error));
    } catch (_) {
      throw const UpdateDownloadException('Gagal memulai unduhan pembaruan.');
    }

    if (response.statusCode != 200) {
      throw UpdateDownloadException(
        'Server unduhan mengembalikan status ${response.statusCode}.',
      );
    }

    final contentLength = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    if (contentLength == null || contentLength <= 0) {
      throw const UpdateDownloadException(
        'Server unduhan tidak melaporkan Content-Length.',
      );
    }
    if (contentLength != info.fileSize) {
      throw UpdateDownloadException(
        'Ukuran unduhan (${contentLength} byte) tidak sesuai manifest '
        '(${info.fileSize} byte).',
      );
    }

    final body = response.data;
    if (body == null) {
      throw const UpdateDownloadException('Respons unduhan kosong.');
    }

    final sink = partFile.openWrite();
    final hash = StreamingSha256();
    var received = 0;
    var sinkClosed = false;
    var computedSha = '';

    try {
      await for (final chunk in body.stream) {
        if (cancelToken.isCancelled) {
          throw const UpdateDownloadCancelled();
        }
        received += chunk.length;
        if (received > info.fileSize) {
          throw const UpdateDownloadException(
            'Ukuran unduhan melebihi ukuran yang diharapkan.',
          );
        }
        sink.add(chunk);
        hash.add(chunk);
        onProgress(
          DownloadProgress(receivedBytes: received, totalBytes: info.fileSize),
        );
      }
      if (cancelToken.isCancelled) {
        throw const UpdateDownloadCancelled();
      }
      await sink.flush();
      await sink.close();
      sinkClosed = true;
      hash.close();

      if (received != info.fileSize) {
        throw UpdateDownloadException(
          'Unduhan terputus: diterima $received byte dari ${info.fileSize} byte.',
        );
      }
      computedSha = hash.hex;
      if (computedSha != info.sha256.toLowerCase()) {
        throw const UpdateDownloadException(
          'Checksum SHA-256 APK tidak cocok dengan manifest.',
        );
      }
    } catch (error) {
      if (!sinkClosed) {
        try {
          await sink.close();
        } catch (_) {}
      }
      await _deleteQuietly(partFile);
      if (error is UpdateDownloadException ||
          error is UpdateDownloadCancelled) {
        rethrow;
      }
      if (cancelToken.isCancelled ||
          (error is DioException && CancelToken.isCancel(error))) {
        throw const UpdateDownloadCancelled();
      }
      throw const UpdateDownloadException('Unduhan pembaruan terputus.');
    }

    if (await finalFile.exists()) await finalFile.delete();
    await partFile.rename(finalFile.path);

    return DownloadedApk(
      path: finalFile.path,
      sizeBytes: received,
      sha256: computedSha,
    );
  }

  Future<void> _cleanupDirectory(Directory directory) async {
    try {
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.isEmpty
            ? ''
            : entity.uri.pathSegments.last;
        if (name.startsWith('tvri-security-') &&
            (name.endsWith('.apk') || name.endsWith('.apk.part'))) {
          await _deleteQuietly(entity);
        }
      }
    } catch (_) {
      // Pembersihan file lama bersifat best-effort.
    }
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  static String _describeDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi unduhan habis waktu. Coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server unduhan.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 404) {
          return 'File APK tidak ditemukan di rilis GitHub.';
        }
        return 'Server unduhan menolak permintaan${status == null ? '' : ' ($status)'}.';
      default:
        return 'Gagal mengunduh pembaruan. Coba lagi.';
    }
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}

/// SHA-256 streaming untuk file besar (APK ~90 MB) tanpa memuat seluruh isi
/// ke memori.
class StreamingSha256 {
  StreamingSha256() {
    _output = _DigestSink();
    _input = sha256.startChunkedConversion(_output!);
  }

  _DigestSink? _output;
  late final ByteConversionSink _input;
  String? _hex;

  void add(List<int> chunk) {
    if (_hex != null) {
      throw StateError('StreamingSha256 sudah ditutup.');
    }
    _input.add(chunk);
  }

  void close() {
    if (_hex != null) return;
    _input.close();
    final digest = _output?.value;
    if (digest == null) {
      throw StateError('Digest SHA-256 tidak dihasilkan.');
    }
    _hex = digest.toString();
  }

  String get hex {
    final value = _hex;
    if (value == null) {
      throw StateError('StreamingSha256 belum ditutup.');
    }
    return value;
  }
}

Future<String> sha256FileHex(File file) async {
  final hash = StreamingSha256();
  await for (final chunk in file.openRead()) {
    hash.add(chunk);
  }
  hash.close();
  return hash.hex;
}
