import 'package:equatable/equatable.dart';

class DutySession extends Equatable {
  final String id;
  final String assignmentId;
  final String guardUserId;
  final String deviceId;
  final String status;
  final DateTime? checkInServerAt;
  final DateTime? checkOutServerAt;
  final DateTime? checkInDeviceAt;
  final DateTime? checkOutDeviceAt;
  final DateTime? syncedAt;

  const DutySession({
    required this.id,
    required this.assignmentId,
    required this.guardUserId,
    required this.deviceId,
    required this.status,
    this.checkInServerAt,
    this.checkOutServerAt,
    this.checkInDeviceAt,
    this.checkOutDeviceAt,
    this.syncedAt,
  });

  @override
  List<Object?> get props => [
        id,
        assignmentId,
        guardUserId,
        deviceId,
        status,
        checkInServerAt,
        checkOutServerAt,
        checkInDeviceAt,
        checkOutDeviceAt,
        syncedAt,
      ];

  DutySession copyWith({
    String? id,
    String? assignmentId,
    String? guardUserId,
    String? deviceId,
    String? status,
    DateTime? checkInServerAt,
    DateTime? checkOutServerAt,
    DateTime? checkInDeviceAt,
    DateTime? checkOutDeviceAt,
    DateTime? syncedAt,
  }) {
    return DutySession(
      id: id ?? this.id,
      assignmentId: assignmentId ?? this.assignmentId,
      guardUserId: guardUserId ?? this.guardUserId,
      deviceId: deviceId ?? this.deviceId,
      status: status ?? this.status,
      checkInServerAt: checkInServerAt ?? this.checkInServerAt,
      checkOutServerAt: checkOutServerAt ?? this.checkOutServerAt,
      checkInDeviceAt: checkInDeviceAt ?? this.checkInDeviceAt,
      checkOutDeviceAt: checkOutDeviceAt ?? this.checkOutDeviceAt,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}