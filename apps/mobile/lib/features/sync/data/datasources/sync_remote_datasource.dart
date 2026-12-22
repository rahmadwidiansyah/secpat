import 'package:dio/dio.dart';
import 'package:secpat_mobile/core/network/api_client.dart';

class SyncPushResponse {
  final List<Map<String, dynamic>> results;

  const SyncPushResponse({this.results = const []});

  factory SyncPushResponse.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'];
    return SyncPushResponse(
      results: rawResults is List
          ? rawResults
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
          : const [],
    );
  }
}

class SyncPullResponse {
  final List<Map<String, dynamic>> changes;
  final int nextCursor;
  final bool hasMore;

  const SyncPullResponse({
    this.changes = const [],
    this.nextCursor = 0,
    this.hasMore = false,
  });

  factory SyncPullResponse.fromJson(Map<String, dynamic> json) {
    final rawChanges = json['changes'];
    return SyncPullResponse(
      changes: rawChanges is List
          ? rawChanges
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
          : const [],
      nextCursor:
          (json['next_cursor'] as num?)?.toInt() ??
          (json['from_cursor'] as num?)?.toInt() ??
          0,
      hasMore: json['has_more'] == true,
    );
  }
}

class MediaUploadResult {
  final String mediaId;
  final String uploadPath;

  const MediaUploadResult({
    required this.mediaId,
    required this.uploadPath,
  });

  factory MediaUploadResult.fromJson(Map<String, dynamic> json) {
    final data = Map<String, dynamic>.from(json['data'] ?? json);
    return MediaUploadResult(
      mediaId: data['media_id']?.toString() ?? '',
      uploadPath: data['upload_url']?.toString() ?? '',
    );
  }
}

class MediaCompleteResult {
  final String mediaId;
  final String serverMediaId;
  final String status;

  const MediaCompleteResult({
    required this.mediaId,
    required this.serverMediaId,
    required this.status,
  });

  factory MediaCompleteResult.fromJson(Map<String, dynamic> json) {
    final data = Map<String, dynamic>.from(json['data'] ?? json);
    return MediaCompleteResult(
      mediaId: data['media_id']?.toString() ?? '',
      serverMediaId: data['media_id']?.toString() ?? '',
      status: data['status']?.toString() ?? 'uploaded',
    );
  }
}

class SyncCursorExpiredException implements Exception {
  const SyncCursorExpiredException();

  @override
  String toString() => 'CURSOR_EXPIRED';
}

class BootstrapResponse {
  final int cursor;
  final String syncToken;
  final List<Map<String, dynamic>> changes;

  /// Raw (unwrapped) bootstrap payload, used by the shared change conversion.
  final Map<String, dynamic> raw;

  const BootstrapResponse({
    required this.cursor,
    required this.syncToken,
    this.changes = const [],
    this.raw = const {},
  });

  factory BootstrapResponse.fromJson(Map<String, dynamic> json) {
    final data = Map<String, dynamic>.from(json['data'] ?? json);
    final cursor = data['initial_change_cursor'] ?? data['cursor'];
    return BootstrapResponse(
      cursor: cursor is num ? cursor.toInt() : 0,
      syncToken: data['sync_token']?.toString() ?? data['syncToken']?.toString() ?? '',
      changes: data['changes'] is List
          ? data['changes']
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
          : const [],
      raw: data,
    );
  }
}

abstract class SyncRemoteDataSource {
  Future<String> startDutySession({
    required String assignmentId,
    DateTime? checkInDeviceAt,
  });

  Future<void> endDutySession({
    required String dutySessionId,
    DateTime? checkOutDeviceAt,
  });

  Future<String> startPatrolSession({
    required String dutySessionId,
    String? routeId,
    List<String>? selfieChallenges,
    DateTime? startedAtDevice,
  });

  Future<void> completePatrolSession({
    required String patrolSessionId,
    DateTime? completedAtDevice,
  });

  Future<SyncPushResponse> pushEvents(
    List<Map<String, dynamic>> events, {
    required String syncBatchId,
    required String deviceId,
  });

  Future<SyncPullResponse> pull({
    required int cursor,
    int limit = 200,
  });

  // Media upload (kontrak server per-item)
  Future<MediaUploadResult> createMediaUpload({
    required String mediaId,
    required String mediaRole,
    required String mimeType,
    required int sizeBytes,
    required String sha256,
    String? ownerEventId,
    Map<String, dynamic>? gps,
    DateTime? capturedAt,
  });

  Future<void> putMediaContent({
    required String mediaId,
    required String mediaRole,
    required List<int> bytes,
    required String sha256,
    String? patrolEventId,
  });

  Future<MediaCompleteResult> completeMediaUpload({required String mediaId});

  // Insiden (REST, bukan batch /sync)
  Future<String> createIncident(Map<String, dynamic> payload, List<String> mediaIds);

  // Temuan patroli (REST, idempoten lewat finding_id)
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  });

  Future<void> acknowledgeIncident(String serverIncidentId, {String? note});

  // Verifikasi wajah (REST, bukan batch /sync)
  Future<void> recordFaceVerification(Map<String, dynamic> payload);

  // Bootstrap for CURSOR_EXPIRED recovery
  Future<BootstrapResponse> bootstrap();
}

class SyncRemoteDataSourceImpl implements SyncRemoteDataSource {
  final ApiClient _apiClient;

  SyncRemoteDataSourceImpl(this._apiClient);

  @override
  Future<String> startDutySession({
    required String assignmentId,
    DateTime? checkInDeviceAt,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/duty-sessions/start',
      data: {
        'assignment_id': assignmentId,
        'check_in_device_at': checkInDeviceAt?.toIso8601String(),
      },
    );
    final body = _data(response.data);
    return body['id'] as String;
  }

  @override
  Future<void> endDutySession({
    required String dutySessionId,
    DateTime? checkOutDeviceAt,
  }) async {
    await _apiClient.post(
      '/api/v1/duty-sessions/$dutySessionId/end',
      data: {'check_out_device_at': checkOutDeviceAt?.toIso8601String()},
    );
  }

  @override
  Future<String> startPatrolSession({
    required String dutySessionId,
    String? routeId,
    List<String>? selfieChallenges,
    DateTime? startedAtDevice,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/patrol-sessions',
      data: {
        'duty_session_id': dutySessionId,
        'route_id': routeId,
        if (selfieChallenges != null) 'selfie_challenges': selfieChallenges,
        'started_at_device': startedAtDevice?.toIso8601String(),
      },
    );
    final body = _data(response.data);
    return body['id'] as String;
  }

  @override
  Future<void> completePatrolSession({
    required String patrolSessionId,
    DateTime? completedAtDevice,
  }) async {
    await _apiClient.post(
      '/api/v1/patrol-sessions/$patrolSessionId/complete',
      data: {'completed_at_device': completedAtDevice?.toIso8601String()},
    );
  }

  @override
  Future<SyncPushResponse> pushEvents(
    List<Map<String, dynamic>> events, {
    required String syncBatchId,
    required String deviceId,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/sync/push',
      data: {
        'sync_batch_id': syncBatchId,
        'device_id': deviceId,
        'client_version': null,
        'events': events,
      },
    );
    final body = response.data;
    if (body is Map<String, dynamic>) return SyncPushResponse.fromJson(body);
    if (body is Map) return SyncPushResponse.fromJson(Map.from(body));
    return const SyncPushResponse();
  }

  @override
  Future<SyncPullResponse> pull({
    required int cursor,
    int limit = 200,
  }) async {
    try {
      final response = await _apiClient.get(
        '/api/v1/sync/pull',
        queryParameters: {'cursor': cursor, 'limit': limit},
      );
      final body = response.data;
      if (body is Map<String, dynamic>) return SyncPullResponse.fromJson(body);
      if (body is Map) return SyncPullResponse.fromJson(Map.from(body));
      return SyncPullResponse(nextCursor: cursor);
    } on DioException catch (error) {
      if (_isCursorExpired(error)) {
        throw const SyncCursorExpiredException();
      }
      rethrow;
    }
  }

  /// The server answers an expired cursor with `422 {code: CURSOR_EXPIRED}`.
  /// The code lives in the response body, not in `DioException.toString()`.
  static bool _isCursorExpired(DioException error) {
    if (error.response?.statusCode != 422) return false;
    final body = error.response?.data;
    if (body is! Map) return false;
    final code = body['code'] ?? body['error_code'] ?? body['message'];
    return code?.toString() == 'CURSOR_EXPIRED';
  }

  @override
  Future<MediaUploadResult> createMediaUpload({
    required String mediaId,
    required String mediaRole,
    required String mimeType,
    required int sizeBytes,
    required String sha256,
    String? ownerEventId,
    Map<String, dynamic>? gps,
    DateTime? capturedAt,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/media/upload-sessions',
      data: {
        'media_id': mediaId,
        'media_role': mediaRole,
        'mime_type': mimeType,
        'size_bytes': sizeBytes,
        'sha256': sha256,
        if (ownerEventId != null) 'owner_event_id': ownerEventId,
        if (gps != null) 'gps': gps,
        if (capturedAt != null) 'captured_at_device': capturedAt.toIso8601String(),
      },
    );
    final body = response.data;
    if (body is Map<String, dynamic>) return MediaUploadResult.fromJson(body);
    if (body is Map) return MediaUploadResult.fromJson(Map.from(body));
    return const MediaUploadResult(mediaId: '', uploadPath: '');
  }

  @override
  Future<void> putMediaContent({
    required String mediaId,
    required String mediaRole,
    required List<int> bytes,
    required String sha256,
    String? patrolEventId,
  }) async {
    await _apiClient.dio.put(
      '/api/v1/media/$mediaId/content',
      data: bytes,
      queryParameters: {
        'media_role': mediaRole,
        if (patrolEventId != null) 'patrol_event_id': patrolEventId,
      },
      options: Options(
          headers: {
            'Content-Type': 'image/jpeg',
            'X-Checksum-Sha256': sha256,
          },
        ),
    );
  }

  @override
  Future<MediaCompleteResult> completeMediaUpload({required String mediaId}) async {
    final response = await _apiClient.post('/api/v1/media/$mediaId/complete');
    final body = response.data;
    if (body is Map<String, dynamic>) return MediaCompleteResult.fromJson(body);
    if (body is Map) return MediaCompleteResult.fromJson(Map.from(body));
    return MediaCompleteResult(mediaId: mediaId, serverMediaId: mediaId, status: 'uploaded');
  }

  @override
  Future<String> createIncident(
    Map<String, dynamic> payload,
    List<String> mediaIds,
  ) async {
    final response = await _apiClient.post(
      '/api/v1/incidents',
      data: {...payload, 'media_ids': mediaIds},
    );
    return _data(response.data)['id'] as String;
  }

  @override
  Future<Map<String, dynamic>> createPatrolFinding({
    required String patrolSessionId,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/patrol-sessions/$patrolSessionId/findings',
      data: payload,
    );
    return _data(response.data);
  }

  @override
  Future<void> acknowledgeIncident(String serverIncidentId, {String? note}) async {
    await _apiClient.post(
      '/api/v1/incidents/$serverIncidentId/acknowledge',
      data: note == null ? null : {'note': note},
    );
  }

  @override
  Future<void> recordFaceVerification(Map<String, dynamic> payload) async {
    await _apiClient.post('/api/v1/face-verifications', data: payload);
  }

  @override
  Future<BootstrapResponse> bootstrap() async {
    final response = await _apiClient.get('/api/v1/bootstrap');
    final body = response.data;
    if (body is Map<String, dynamic>) return BootstrapResponse.fromJson(body);
    if (body is Map) return BootstrapResponse.fromJson(Map.from(body));
    return const BootstrapResponse(cursor: 0, syncToken: '');
  }

  static Map<String, dynamic> _data(dynamic raw) {
    if (raw is! Map) throw const FormatException('Expected JSON object');
    final map = Map<String, dynamic>.from(raw);
    final data = map['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return map;
  }
}
