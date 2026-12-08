import 'package:equatable/equatable.dart';

class Checkpoint extends Equatable {
  final String id;
  final String zoneId;
  final String code;
  final String name;
  final bool requiresPhoto;
  final double? latitude;
  final double? longitude;
  final double? gpsRadiusM;
  final bool isActive;
  final String? qrPublicKey;
  final int? qrKeyVersion;
  final int? qrValidityDays;
  final int? qrGraceDays;

  const Checkpoint({
    required this.id,
    required this.zoneId,
    required this.code,
    required this.name,
    required this.requiresPhoto,
    this.latitude,
    this.longitude,
    this.gpsRadiusM,
    required this.isActive,
    this.qrPublicKey,
    this.qrKeyVersion,
    this.qrValidityDays,
    this.qrGraceDays,
  });

  @override
  List<Object?> get props => [
        id,
        zoneId,
        code,
        name,
        requiresPhoto,
        latitude,
        longitude,
        gpsRadiusM,
        isActive,
        qrPublicKey,
        qrKeyVersion,
        qrValidityDays,
        qrGraceDays,
      ];

  Checkpoint copyWith({
    String? id,
    String? zoneId,
    String? code,
    String? name,
    bool? requiresPhoto,
    double? latitude,
    double? longitude,
    double? gpsRadiusM,
    bool? isActive,
    String? qrPublicKey,
    int? qrKeyVersion,
    int? qrValidityDays,
    int? qrGraceDays,
  }) {
    return Checkpoint(
      id: id ?? this.id,
      zoneId: zoneId ?? this.zoneId,
      code: code ?? this.code,
      name: name ?? this.name,
      requiresPhoto: requiresPhoto ?? this.requiresPhoto,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      gpsRadiusM: gpsRadiusM ?? this.gpsRadiusM,
      isActive: isActive ?? this.isActive,
      qrPublicKey: qrPublicKey ?? this.qrPublicKey,
      qrKeyVersion: qrKeyVersion ?? this.qrKeyVersion,
      qrValidityDays: qrValidityDays ?? this.qrValidityDays,
      qrGraceDays: qrGraceDays ?? this.qrGraceDays,
    );
  }
}