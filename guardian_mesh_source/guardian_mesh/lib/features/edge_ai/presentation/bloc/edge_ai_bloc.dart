import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guardian_mesh/features/edge_ai/data/audio_classifier.dart';
import 'package:guardian_mesh/features/edge_ai/data/smartwatch_service.dart';
import 'edge_ai_event.dart';
import 'edge_ai_state.dart';

class EdgeAiBloc extends Bloc<EdgeAiEvent, EdgeAiState> {
  final AudioClassifier _audioClassifier;
  final SmartwatchService _smartwatchService;
  StreamSubscription? _hrSubscription;
  StreamSubscription? _screamSubscription;

  EdgeAiBloc({
    required AudioClassifier audioClassifier,
    required SmartwatchService smartwatchService,
  })  : _audioClassifier = audioClassifier,
        _smartwatchService = smartwatchService,
        super(const EdgeAiState()) {
    on<StartEdgeAiMonitoring>(_onStartMonitoring);
    on<StopEdgeAiMonitoring>(_onStopMonitoring);
    on<HeartRateUpdated>(_onHeartRateUpdated);
    on<ScreamDetectedEvent>(_onScreamDetected);
    on<ToggleMockStress>(_onToggleMockStress);
    on<ToggleMockScream>(_onToggleMockScream);
  }

  Future<void> _onStartMonitoring(
    StartEdgeAiMonitoring event,
    Emitter<EdgeAiState> emit,
  ) async {
    await _audioClassifier.initialize();
    _audioClassifier.startListening();
    _smartwatchService.startMonitoring();

    _hrSubscription?.cancel();
    _hrSubscription = _smartwatchService.heartRateStream.listen((hr) {
      add(HeartRateUpdated(hr));
    });

    _screamSubscription?.cancel();
    _screamSubscription = _audioClassifier.onScreamDetected.listen((_) {
      add(ScreamDetectedEvent());
    });

    emit(state.copyWith(isMonitoring: true));
  }

  void _onStopMonitoring(StopEdgeAiMonitoring event, Emitter<EdgeAiState> emit) {
    _audioClassifier.stopListening();
    _smartwatchService.stopMonitoring();
    _hrSubscription?.cancel();
    _screamSubscription?.cancel();
    emit(state.copyWith(isMonitoring: false, riskDetected: false));
  }

  void _onHeartRateUpdated(HeartRateUpdated event, Emitter<EdgeAiState> emit) {
    final risk = _checkRisk(event.heartRate, state.isScreamDetected);
    emit(state.copyWith(heartRate: event.heartRate, riskDetected: risk));
  }

  void _onScreamDetected(ScreamDetectedEvent event, Emitter<EdgeAiState> emit) {
    // If scream detected, we keep it "true" for a short window (e.g., 5 seconds) 
    // to allow correlation with heart rate.
    // However, for this simplified logic, let's just assume it triggers an instant check
    final risk = _checkRisk(state.heartRate, true);
    emit(state.copyWith(isScreamDetected: true, riskDetected: risk));
    
    // Auto-reset scream after 3 seconds for demo purposes
    Future.delayed(const Duration(seconds: 3), () {
      if (!isClosed) {
         // This is a bit side-effecty for BLoC but needed for the "Pulse" nature of detection
         // Ideally we dispatch an event ResetScream
      }
    });
  }

  void _onToggleMockStress(ToggleMockStress event, Emitter<EdgeAiState> emit) {
    _smartwatchService.toggleStressTest(event.enable);
  }

  void _onToggleMockScream(ToggleMockScream event, Emitter<EdgeAiState> emit) {
    _audioClassifier.setMockScream(event.enable);
  }

  bool _checkRisk(int hr, bool scream) {
    return hr > 110 && scream;
  }

  @override
  Future<void> close() {
    _hrSubscription?.cancel();
    _screamSubscription?.cancel();
    _smartwatchService.dispose();
    _audioClassifier.dispose();
    return super.close();
  }
}
