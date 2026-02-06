import 'package:equatable/equatable.dart';

abstract class EdgeAiEvent extends Equatable {
  const EdgeAiEvent();
  @override
  List<Object> get props => [];
}

class StartEdgeAiMonitoring extends EdgeAiEvent {}
class StopEdgeAiMonitoring extends EdgeAiEvent {}
class HeartRateUpdated extends EdgeAiEvent {
  final int heartRate;
  const HeartRateUpdated(this.heartRate);
  @override
  List<Object> get props => [heartRate];
}
class ScreamDetectedEvent extends EdgeAiEvent {}
class ToggleMockStress extends EdgeAiEvent {
  final bool enable;
  const ToggleMockStress(this.enable);
  @override
  List<Object> get props => [enable];
}
class ToggleMockScream extends EdgeAiEvent {
  final bool enable;
  const ToggleMockScream(this.enable);
  @override
  List<Object> get props => [enable];
}

class GaitAnomalyDetected extends EdgeAiEvent {
  final String description;
  const GaitAnomalyDetected(this.description);
  @override
  List<Object> get props => [description];
}
