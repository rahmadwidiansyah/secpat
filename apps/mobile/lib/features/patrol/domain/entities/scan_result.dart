import 'package:equatable/equatable.dart';

import 'checkpoint.dart';
import 'checklist_item.dart';
import 'route_checkpoint.dart';

sealed class ScanResult extends Equatable {
  const ScanResult();
}

class ScanValid extends ScanResult {
  final Checkpoint checkpoint;
  final RouteCheckpoint routeCheckpoint;
  final bool selfieRequired;
  final List<ChecklistItem> checklistItems;

  const ScanValid({
    required this.checkpoint,
    required this.routeCheckpoint,
    this.selfieRequired = false,
    this.checklistItems = const [],
  });

  @override
  List<Object?> get props =>
      [checkpoint, routeCheckpoint, selfieRequired, checklistItems];
}

class ScanInvalid extends ScanResult {
  final String reason;

  const ScanInvalid(this.reason);

  @override
  List<Object?> get props => [reason];
}

class ScanOutOfSequence extends ScanResult {
  final int expected;
  final int actual;

  const ScanOutOfSequence({
    required this.expected,
    required this.actual,
  });

  @override
  List<Object?> get props => [expected, actual];
}

class ScanDuplicate extends ScanResult {
  final String checkpointId;

  const ScanDuplicate(this.checkpointId);

  @override
  List<Object?> get props => [checkpointId];
}

/// Human readable Indonesian message for an invalid scan result.
String scanResultMessage(ScanResult result) {
  return switch (result) {
    ScanValid() => 'QR valid',
    ScanInvalid(reason: final reason) => reason,
    ScanOutOfSequence(expected: final expected, actual: final actual) =>
      'Checkpoint tidak berurutan. Harus checkpoint $expected, bukan $actual.',
    ScanDuplicate() => 'Checkpoint ini sudah dipindai.',
  };
}
