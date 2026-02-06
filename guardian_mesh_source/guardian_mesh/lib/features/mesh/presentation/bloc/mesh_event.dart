import 'package:equatable/equatable.dart';

abstract class MeshEvent extends Equatable {
  const MeshEvent();

  @override
  List<Object> get props => [];
}

class StartMeshMonitoring extends MeshEvent {}

class StopMeshMonitoring extends MeshEvent {}

class TriggerSos extends MeshEvent {
  final String uuid;
  const TriggerSos(this.uuid);

  @override
  List<Object> get props => [uuid];
}

class SosSignalReceived extends MeshEvent {
  final String uuid;
  const SosSignalReceived(this.uuid);

  @override
  List<Object> get props => [uuid];
}
