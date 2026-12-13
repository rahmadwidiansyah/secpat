import 'dart:io';

import 'package:dio/dio.dart';

/// Turns transport/server errors into short Indonesian messages a guard can
/// act on. Unknown errors keep their own text so nothing is hidden.
String friendlyErrorMessage(Object error, {String fallback = 'Terjadi kesalahan. Coba lagi.'}) {
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi lambat. Data akan dicoba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak ada koneksi internet.';
      case DioExceptionType.badCertificate:
        return 'Sertifikat server tidak valid.';
      case DioExceptionType.cancel:
        return 'Permintaan dibatalkan.';
      case DioExceptionType.badResponse:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.unknown:
        break;
    }

    final status = error.response?.statusCode;
    if (status == 401) return 'Sesi berakhir. Silakan masuk lagi.';
    if (status == 403) return 'Tidak diizinkan untuk aksi ini.';
    if (status == 429) return 'Terlalu banyak permintaan. Tunggu sebentar.';
    if (status != null && status >= 500) {
      return 'Server sedang bermasalah. Data akan dicoba lagi.';
    }
    return fallback;
  }

  if (error is SocketException) return 'Tidak ada koneksi internet.';
  if (error is FormatException) return 'Respons server tidak dikenali.';

  return error.toString();
}
