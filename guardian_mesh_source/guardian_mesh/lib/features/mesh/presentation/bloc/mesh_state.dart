import 'package:equatable/equatable.dart';

enum MeshStatus { idle, monitoring, triggered, forwarding }

class MeshState extends Equatable {
  final MeshStatus status;
  final List<String> activeSosIds;
  final String? mySosId;

  const MeshState({
    this.status = MeshStatus.idle,
    this.activeSosIds = const [],
    this.mySosId,
  });

  MeshState copyWith({
    MeshStatus? status,
    List<String>? activeSosIds,
    String? mySosId,
  }) {
    return MeshState(
      status: status ?? this.status,
      activeSosIds: activeSosIds ?? this.activeSosIds,
      mySosId: mySosId ?? this.mySosId,
    );
  }

  @override
  List<Object?> get props => [status, activeSosIds, mySosId];
}
