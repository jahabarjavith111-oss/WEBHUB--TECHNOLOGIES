import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:guardian_mesh/features/edge_ai/data/edge_ai_processor.dart';
import 'package:guardian_mesh/features/edge_ai/data/gait_service.dart';
import 'package:guardian_mesh/features/mesh/domain/mesh_repository.dart';
import 'package:guardian_mesh/features/witness/data/witness_repository.dart';

/// Manages automatic safety triggers based on sensor inputs.
/// This fulfills the requirement to "work automatically without manual input".
class SafetyAutomationManager {
  final EdgeAIProcessor _edgeAIProcessor;
  final GaitService _gaitService;
  final MeshRepository _meshRepository;
  final WitnessRepository _witnessRepository;
  
  StreamSubscription? _screamSubscription;
  StreamSubscription? _gaitSubscription;
  bool _isDisposed = false;

  SafetyAutomationManager({
    required EdgeAIProcessor edgeAIProcessor,
    required GaitService gaitService,
    required MeshRepository meshRepository,
    required WitnessRepository witnessRepository,
  })  : _edgeAIProcessor = edgeAIProcessor,
        _gaitService = gaitService,
        _meshRepository = meshRepository,
        _witnessRepository = witnessRepository;

  void initialize() {
    debugPrint('SafetyAutomationManager: Initializing automatic triggers...');
    
    // 1. Scream Detection -> Immediate High Priority SOS
    _screamSubscription = _edgeAIProcessor.onScreamDetected.listen((detected) {
      if (detected && !_isDisposed) {
        _triggerHighPrioritySituation("Scream Detected");
      }
    });

    // 2. Gait/Fall Detection -> Automatic SOS
    _gaitSubscription = _gaitService.onAnomalyDetected.listen((anomaly) {
      if (!_isDisposed) {
        _triggerHighPrioritySituation("Fall/Impact Detected: $anomaly");
      }
    });
  }

  /// Triggers all necessary safety protocols automatically.
  Future<void> _triggerHighPrioritySituation(String reason) async {
    debugPrint('CRITICAL SITUATION DETECTED: $reason. Initiating AUTOMATIC protocols.');
    
    // Generate a unique ID for this emergency event
    final sosId = const Uuid().v4();
    
    try {
      // Execute protocols in parallel to minimize latency
      // We do not wait for user confirmation ("manual input") as requested.
      await Future.wait([
        // 1. Broadcast to Mesh Network (Offline/Nearby)
        _meshRepository.broadcastSos(sosId),
        
        // 2. Start Witness Recording (Audio/Video Evidence)
        // This ensures enabled devices record the incident automatically.
        _witnessRepository.startWitnessSession(sosId),
      ]);
      
      debugPrint('AUTOMATIC SAFETY PROTOCOLS EXECUTED for $sosId');
    } catch (e) {
      debugPrint('FAILED to execute some safety protocols: $e');
    }
  }

  void dispose() {
    _isDisposed = true;
    _screamSubscription?.cancel();
    _gaitSubscription?.cancel();
  }
}
