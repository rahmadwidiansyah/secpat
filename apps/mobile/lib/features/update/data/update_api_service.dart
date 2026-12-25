import 'package:dio/dio.dart';
import 'package:secpat_mobile/core/network/api_client.dart';
import 'package:secpat_mobile/features/update/domain/android_update_info.dart';

class UpdateApiException implements Exception {
  const UpdateApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UpdateApiService {
  UpdateApiService({required ApiClient apiClient, this.channel = 'stable'})
    : _apiClient = apiClient;

  final ApiClient _apiClient;
  final String channel;

  /// Mengembalikan metadata rilis terbaru, atau `null` bila belum ada rilis
  /// (HTTP 404). Error jaringan/format dilempar sebagai [UpdateApiException].
  Future<AndroidUpdateInfo?> fetchLatest() async {
    Response<dynamic> response;
    try {
      response = await _apiClient.get<dynamic>(
        '/api/v1/mobile/update/android',
        queryParameters: {'channel': channel},
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      throw UpdateApiException(_describeDio(error));
    } catch (_) {
      throw const UpdateApiException('Gagal memeriksa pembaruan.');
    }

    if (response.statusCode == 404) return null;

    final body = response.data;
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw const UpdateApiException('Respons server pembaruan tidak valid.');
    }

    try {
      final info = AndroidUpdateInfo.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
      if (info.appId != updateAppId ||
          info.platform != updatePlatform ||
          info.channel != channel) {
        throw const FormatException('Metadata bukan untuk aplikasi ini.');
      }
      return info;
    } on FormatException catch (error) {
      throw UpdateApiException(
        'Metadata pembaruan tidak valid: ${error.message}',
      );
    } catch (_) {
      throw const UpdateApiException('Metadata pembaruan tidak valid.');
    }
  }

  static String _describeDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Pemeriksaan pembaruan habis waktu. Coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server pembaruan.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 503) {
          return 'Server pembaruan sedang tidak tersedia. Coba lagi nanti.';
        }
        if (status == 422) {
          return 'Permintaan pembaruan ditolak server.';
        }
        return 'Server pembaruan merespons dengan kesalahan.';
      default:
        return 'Gagal memeriksa pembaruan.';
    }
  }
}
