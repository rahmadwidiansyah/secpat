import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';

/// Checkpoint QR payload.
///
/// Primary format is the server v2 payload:
/// `{v, site_id, checkpoint_id, checkpoint_code, key_id, not_after?, signature}`.
/// The v1 JSON format `{checkpoint_id, version, issued_at, signature,
/// public_key_id}` and the legacy pipe format are still accepted so older
/// printed codes keep working.
class QrPayload extends Equatable {
  final String checkpointId;
  final int version;
  final DateTime issuedAt;
  final String issuedAtRaw;
  final String signature;
  final String publicKeyId;
  final String? checkpointCode;
  final int? timestamp;
  final int? nonce;

  /// v2 only: every field that was signed (the full payload minus signature).
  final Map<String, dynamic>? signedFields;
  final DateTime? notAfter;

  const QrPayload({
    required this.checkpointId,
    required this.version,
    required this.issuedAt,
    required this.issuedAtRaw,
    required this.signature,
    required this.publicKeyId,
    this.checkpointCode,
    this.timestamp,
    this.nonce,
    this.signedFields,
    this.notAfter,
  });

  bool get isV2 => signedFields != null;

  bool get isLegacyPipe => timestamp != null;

  /// Map that is signed by the server for the v1 format. The `signature` field
  /// itself is not part of the signed message.
  Map<String, dynamic> get signingMap => {
        'checkpoint_id': checkpointId,
        'version': version,
        'issued_at': issuedAtRaw,
        'public_key_id': publicKeyId,
      };

  /// Exact string that must be verified against [signature].
  String get signingString {
    if (isLegacyPipe) {
      return '$checkpointId|$checkpointCode|$timestamp|$nonce';
    }
    if (isV2) {
      return QrSignatureVerifier.canonicalize(signedFields!);
    }
    return QrSignatureVerifier.canonicalize(signingMap);
  }

  static QrPayload? tryParse(String raw) {
    final jsonPayload = _tryParseJson(raw);
    if (jsonPayload != null) return jsonPayload;
    return _tryParsePipe(raw);
  }

  static QrPayload? _tryParseJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = <String, dynamic>{
        for (final entry in decoded.entries) entry.key.toString(): entry.value,
      };

      final checkpointId = map['checkpoint_id']?.toString();
      final signature = map['signature']?.toString();
      if (checkpointId == null ||
          signature == null ||
          checkpointId.isEmpty ||
          signature.isEmpty) {
        return null;
      }

      if (map.containsKey('v')) {
        final notAfterRaw = map['not_after']?.toString();
        final notAfter =
            notAfterRaw == null ? null : DateTime.tryParse(notAfterRaw)?.toUtc();
        final signedFields = Map<String, dynamic>.from(map)..remove('signature');

        return QrPayload(
          checkpointId: checkpointId,
          version: int.tryParse(map['v'].toString()) ?? 2,
          issuedAt: notAfter ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
          issuedAtRaw: notAfterRaw ?? '',
          signature: signature,
          publicKeyId: map['key_id']?.toString() ?? '',
          checkpointCode: map['checkpoint_code']?.toString(),
          signedFields: signedFields,
          notAfter: notAfter,
        );
      }

      final issuedAtRaw = map['issued_at']?.toString();
      if (issuedAtRaw == null) return null;

      final issuedAt = DateTime.tryParse(issuedAtRaw);
      if (issuedAt == null) return null;

      final versionValue = map['version'];
      final version = versionValue is int
          ? versionValue
          : int.tryParse(versionValue?.toString() ?? '') ?? 1;

      return QrPayload(
        checkpointId: checkpointId,
        version: version,
        issuedAt: issuedAt.toUtc(),
        issuedAtRaw: issuedAtRaw,
        signature: signature,
        publicKeyId: map['public_key_id']?.toString() ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static QrPayload? _tryParsePipe(String raw) {
    final parts = raw.split('|');
    if (parts.length < 5) return null;

    final timestamp = int.tryParse(parts[2]);
    if (timestamp == null) return null;

    final issuedAt =
        DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true);

    return QrPayload(
      checkpointId: parts[0],
      version: 1,
      issuedAt: issuedAt,
      issuedAtRaw: issuedAt.toIso8601String(),
      signature: parts[4],
      publicKeyId: '',
      checkpointCode: parts[1],
      timestamp: timestamp,
      nonce: int.tryParse(parts[3]),
    );
  }

  @override
  List<Object?> get props => [
        checkpointId,
        version,
        issuedAt,
        issuedAtRaw,
        signature,
        publicKeyId,
        checkpointCode,
        timestamp,
        nonce,
        notAfter,
      ];
}
