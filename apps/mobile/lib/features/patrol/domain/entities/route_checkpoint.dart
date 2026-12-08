import 'package:equatable/equatable.dart';

class RouteCheckpoint extends Equatable {
  final String id;
  final String routeId;
  final String checkpointId;
  final int sequenceOrder;
  final bool isRequired;
  final bool photoRequired;

  const RouteCheckpoint({
    required this.id,
    required this.routeId,
    required this.checkpointId,
    required this.sequenceOrder,
    required this.isRequired,
    required this.photoRequired,
  });

  @override
  List<Object?> get props => [
        id,
        routeId,
        checkpointId,
        sequenceOrder,
        isRequired,
        photoRequired,
      ];

  RouteCheckpoint copyWith({
    String? id,
    String? routeId,
    String? checkpointId,
    int? sequenceOrder,
    bool? isRequired,
    bool? photoRequired,
  }) {
    return RouteCheckpoint(
      id: id ?? this.id,
      routeId: routeId ?? this.routeId,
      checkpointId: checkpointId ?? this.checkpointId,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      isRequired: isRequired ?? this.isRequired,
      photoRequired: photoRequired ?? this.photoRequired,
    );
  }
}