import 'package:equatable/equatable.dart';

class RouteCheckpoint extends Equatable {
  final String id;
  final String routeId;
  final String checkpointId;
  final int sequenceOrder;
  final bool isRequired;
  final bool photoRequired;
  final String? checkpointCode;
  final String? checkpointName;

  const RouteCheckpoint({
    required this.id,
    required this.routeId,
    required this.checkpointId,
    required this.sequenceOrder,
    required this.isRequired,
    required this.photoRequired,
    this.checkpointCode,
    this.checkpointName,
  });

  /// Human-readable label with the id as a last resort.
  String get displayName => checkpointName ?? checkpointCode ?? checkpointId;

  @override
  List<Object?> get props => [
        id,
        routeId,
        checkpointId,
        sequenceOrder,
        isRequired,
        photoRequired,
        checkpointCode,
        checkpointName,
      ];

  RouteCheckpoint copyWith({
    String? id,
    String? routeId,
    String? checkpointId,
    int? sequenceOrder,
    bool? isRequired,
    bool? photoRequired,
    String? checkpointCode,
    String? checkpointName,
  }) {
    return RouteCheckpoint(
      id: id ?? this.id,
      routeId: routeId ?? this.routeId,
      checkpointId: checkpointId ?? this.checkpointId,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      isRequired: isRequired ?? this.isRequired,
      photoRequired: photoRequired ?? this.photoRequired,
      checkpointCode: checkpointCode ?? this.checkpointCode,
      checkpointName: checkpointName ?? this.checkpointName,
    );
  }
}