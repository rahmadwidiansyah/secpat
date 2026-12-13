import 'package:equatable/equatable.dart';

class Route extends Equatable {
  final String id;
  final String code;
  final String name;
  final String sequenceMode; // 'fixed' | 'flexible'
  final int selfieMin;
  final int selfieMax;
  final int version;
  final String createdByUserId;

  /// Checkpoint ids the server randomly selected for a selfie challenge.
  final List<String> selfieChallengeCheckpointIds;

  const Route({
    required this.id,
    required this.code,
    required this.name,
    required this.sequenceMode,
    required this.selfieMin,
    required this.selfieMax,
    required this.version,
    required this.createdByUserId,
    this.selfieChallengeCheckpointIds = const [],
  });

  @override
  List<Object?> get props => [
        id,
        code,
        name,
        sequenceMode,
        selfieMin,
        selfieMax,
        version,
        createdByUserId,
        selfieChallengeCheckpointIds,
      ];

  bool get isFixed => sequenceMode == 'fixed';
  bool get isFlexible => sequenceMode == 'flexible';

  bool challengesSelfieAt(String checkpointId) =>
      selfieChallengeCheckpointIds.contains(checkpointId);

  Route copyWith({
    String? id,
    String? code,
    String? name,
    String? sequenceMode,
    int? selfieMin,
    int? selfieMax,
    int? version,
    String? createdByUserId,
    List<String>? selfieChallengeCheckpointIds,
  }) {
    return Route(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      sequenceMode: sequenceMode ?? this.sequenceMode,
      selfieMin: selfieMin ?? this.selfieMin,
      selfieMax: selfieMax ?? this.selfieMax,
      version: version ?? this.version,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      selfieChallengeCheckpointIds:
          selfieChallengeCheckpointIds ?? this.selfieChallengeCheckpointIds,
    );
  }
}
