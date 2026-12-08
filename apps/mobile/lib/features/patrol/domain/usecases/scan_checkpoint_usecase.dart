import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/qr_payload.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';
import 'package:secpat_mobile/features/patrol/domain/repositories/patrol_repository.dart';

class ScanCheckpointUseCase {
  final PatrolRepository _repository;
  final QrSignatureVerifier _verifier;
  final DateTime Function() _now;

  ScanCheckpointUseCase(
    this._repository, {
    QrSignatureVerifier? verifier,
    DateTime Function()? now,
  })  : _verifier = verifier ?? QrSignatureVerifier(),
        _now = now ?? DateTime.now;

  Future<ScanResult> call({
    required PatrolSession session,
    required String qrPayload,
  }) async {
    final payload = QrPayload.tryParse(qrPayload);
    if (payload == null) {
      return const ScanInvalid('Format QR tidak valid');
    }

    final routeCheckpoints =
        await _repository.getRouteCheckpoints(session.routeId);
    final routeCheckpoint = _findRouteCheckpoint(
      routeCheckpoints,
      payload.checkpointId,
    );
    if (routeCheckpoint == null) {
      return const ScanInvalid('Checkpoint bukan bagian dari rute ini');
    }

    final checkpoint = await _repository.getCheckpoint(payload.checkpointId);
    if (checkpoint == null) {
      return const ScanInvalid('Checkpoint tidak ditemukan');
    }

    final publicKey = checkpoint.qrPublicKey;
    if (publicKey == null || publicKey.isEmpty) {
      return const ScanInvalid('Kunci publik QR belum tersedia');
    }

    if (payload.publicKeyId.isNotEmpty &&
        checkpoint.qrKeyVersion != null &&
        payload.publicKeyId != checkpoint.qrKeyVersion.toString()) {
      return const ScanInvalid('Versi kunci QR tidak cocok');
    }

    final signatureValid = await _verifier.verify(
      payload: payload.signingString,
      signature: payload.signature,
      publicKey: publicKey,
    );
    if (!signatureValid) {
      return const ScanInvalid('signature QR tidak valid');
    }

    final validityDays = checkpoint.qrValidityDays;
    if (validityDays != null) {
      final graceDays = checkpoint.qrGraceDays ?? 0;
      final expiry = payload.issuedAt
          .add(Duration(days: validityDays + graceDays));
      if (_now().toUtc().isAfter(expiry)) {
        return const ScanInvalid('QR sudah kedaluwarsa');
      }
    }

    final events = await _repository.getPatrolEvents(session.id);
    if (events.any((event) => event.checkpointId == payload.checkpointId)) {
      return ScanDuplicate(payload.checkpointId);
    }

    if (session.sequenceModeSnapshot == 'fixed' &&
        routeCheckpoint.isRequired) {
      final sequenceResult = _validateFixedSequence(
        routeCheckpoints: routeCheckpoints,
        visitedCheckpointIds:
            events.map((event) => event.checkpointId).toSet(),
        scanned: routeCheckpoint,
      );
      if (sequenceResult != null) return sequenceResult;
    }

    final route = await _repository.getRoute(session.routeId);
    final selfieRequired = (route?.selfieMin ?? 0) > 0 &&
        !events.any((event) => event.selfieSha256 != null);

    return ScanValid(
      checkpoint: checkpoint,
      routeCheckpoint: routeCheckpoint,
      selfieRequired: selfieRequired,
    );
  }

  RouteCheckpoint? _findRouteCheckpoint(
    List<RouteCheckpoint> routeCheckpoints,
    String checkpointId,
  ) {
    for (final routeCheckpoint in routeCheckpoints) {
      if (routeCheckpoint.checkpointId == checkpointId) {
        return routeCheckpoint;
      }
    }
    return null;
  }

  ScanOutOfSequence? _validateFixedSequence({
    required List<RouteCheckpoint> routeCheckpoints,
    required Set<String> visitedCheckpointIds,
    required RouteCheckpoint scanned,
  }) {
    final required = routeCheckpoints
        .where((routeCheckpoint) => routeCheckpoint.isRequired)
        .toList()
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

    RouteCheckpoint? next;
    for (final routeCheckpoint in required) {
      if (!visitedCheckpointIds.contains(routeCheckpoint.checkpointId)) {
        next = routeCheckpoint;
        break;
      }
    }

    if (next == null || next.sequenceOrder == scanned.sequenceOrder) {
      return null;
    }

    return ScanOutOfSequence(
      expected: next.sequenceOrder,
      actual: scanned.sequenceOrder,
    );
  }
}
