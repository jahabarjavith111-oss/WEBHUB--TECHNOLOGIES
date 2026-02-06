import 'package:equatable/equatable.dart';

class EdgeAiState extends Equatable {
  final int heartRate;
  final bool isScreamDetected;
  final bool isMonitoring;
  final bool riskDetected; // Derived from logic

  const EdgeAiState({
    this.heartRate = 70,
    this.isScreamDetected = false,
    this.isMonitoring = false,
    this.riskDetected = false,
  });

  EdgeAiState copyWith({
    int? heartRate,
    bool? isScreamDetected,
    bool? isMonitoring,
    bool? riskDetected,
  }) {
    return EdgeAiState(
      heartRate: heartRate ?? this.heartRate,
      isScreamDetected: isScreamDetected ?? this.isScreamDetected,
      isMonitoring: isMonitoring ?? this.isMonitoring,
      riskDetected: riskDetected ?? this.riskDetected,
    );
  }

  @override
  List<Object> get props => [heartRate, isScreamDetected, isMonitoring, riskDetected];
}
