import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guardian_mesh/features/edge_ai/data/edge_ai_processor.dart';
import 'package:guardian_mesh/features/edge_ai/data/smartwatch_service.dart';
import 'package:guardian_mesh/features/edge_ai/data/gait_service.dart';
import 'edge_ai_event.dart';
import 'edge_ai_state.dart';

class EdgeAiBloc extends Bloc<EdgeAiEvent, EdgeAiState> {
  final EdgeAIProcessor _edgeProcessor; // Renamed from _audioClassifier
  final SmartwatchService _smartwatchService;
  final GaitService _gaitService = GaitService();
  StreamSubscription? _hrSubscription;
  StreamSubscription? _screamSubscription;
  StreamSubscription? _gaitSubscription;
  StreamSubscription? _bioDataSubscription;

  EdgeAiBloc({
    required EdgeAIProcessor edgeProcessor,
    required SmartwatchService smartwatchService,
  })  : _edgeProcessor = edgeProcessor,
        _smartwatchService = smartwatchService,
        super(const EdgeAiState()) {
    on<StartEdgeAiMonitoring>(_onStartMonitoring);
    on<StopEdgeAiMonitoring>(_onStopMonitoring);
    on<HeartRateUpdated>(_onHeartRateUpdated);
    on<ScreamDetectedEvent>(_onScreamDetected);
    on<ToggleMockStress>(_onToggleMockStress);
    on<ToggleMockScream>(_onToggleMockScream);
    on<GaitAnomalyDetected>(_onGaitAnomalyDetected); // New Event Handler
  }

  Future<void> _onStartMonitoring(
    StartEdgeAiMonitoring event,
    Emitter<EdgeAiState> emit,
  ) async {
    await _edgeProcessor.initialize();
    _edgeProcessor.startListening();
    _smartwatchService.startMonitoring();
    _gaitService.startMonitoring(); // Start Gait

    _hrSubscription?.cancel();
    _hrSubscription = _smartwatchService.heartRateStream.listen((hr) {
      add(HeartRateUpdated(hr));
    });

    _screamSubscription?.cancel();
    _screamSubscription = _edgeProcessor.onScreamDetected.listen((_) {
      add(ScreamDetectedEvent());
    });
    
    _gaitSubscription?.cancel();
    _gaitSubscription = _gaitService.onAnomalyDetected.listen((msg) {
       add(GaitAnomalyDetected(msg));
    });

    _bioDataSubscription?.cancel();
    _bioDataSubscription = _smartwatchService.bioDataStream.listen((data) {
       _onBioDataReceived(data); // Direct handle or add Event
    });

    emit(state.copyWith(isMonitoring: true));
  }

  void _onStopMonitoring(StopEdgeAiMonitoring event, Emitter<EdgeAiState> emit) {
    _edgeProcessor.stopListening();
    _smartwatchService.stopMonitoring();
    _gaitService.stopMonitoring();
    _hrSubscription?.cancel();
    _screamSubscription?.cancel();
    _gaitSubscription?.cancel();
    emit(state.copyWith(isMonitoring: false, riskDetected: false));
  }

  void _onGaitAnomalyDetected(GaitAnomalyDetected event, Emitter<EdgeAiState> emit) {
     print("RISK: ${event.description}");
     emit(state.copyWith(riskDetected: true));
     
     Future.delayed(const Duration(seconds: 5), () {
        if (!isClosed) emit(state.copyWith(riskDetected: false));
     });
  }

  void _onHeartRateUpdated(HeartRateUpdated event, Emitter<EdgeAiState> emit) {
    final risk = _checkRisk(event.heartRate, state.isScreamDetected);
    emit(state.copyWith(heartRate: event.heartRate, riskDetected: risk));
  }

  void _onScreamDetected(ScreamDetectedEvent event, Emitter<EdgeAiState> emit) {
    final risk = _checkRisk(state.heartRate, true);
    emit(state.copyWith(isScreamDetected: true, riskDetected: risk));
    
    Future.delayed(const Duration(seconds: 3), () {
      if (!isClosed) {
         // Auto-reset logic if needed, or dispatch event
      }
    });
  }

  void _onToggleMockStress(ToggleMockStress event, Emitter<EdgeAiState> emit) {
    _smartwatchService.toggleStressTest(event.enable);
  }

  void _onToggleMockScream(ToggleMockScream event, Emitter<EdgeAiState> emit) {
    _edgeProcessor.setMockScream(event.enable);
  }

  bool _checkRisk(int hr, bool scream) {
    // For robust safety coverage, either a detected distinct SCREAM 
    // OR extremely high physiological stress (HR > 120) triggers the risk state.
    return (hr > 120) || scream;
  }

  void _onBioDataReceived(BioData data) {
    const double thresholdSodium = 145.0;
    const double thresholdGlucose = 70.0;
    
    if (data.sodium > thresholdSodium || data.glucose < thresholdGlucose) {
       print("Metabolic Stress Detected (Glucose: ${data.glucose}, Sodium: ${data.sodium}). Early SOS Initialized.");
       if (!isClosed) emit(state.copyWith(riskDetected: true));
    }
  }

  @override
  Future<void> close() {
    _hrSubscription?.cancel();
    _screamSubscription?.cancel();
    _gaitSubscription?.cancel();
    _bioDataSubscription?.cancel();
    _smartwatchService.dispose();
    _edgeProcessor.dispose();
    _gaitService.dispose();
    return super.close();
  }
}
