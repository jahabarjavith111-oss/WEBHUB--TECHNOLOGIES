import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guardian_mesh/core/services/background_service.dart';
import 'package:guardian_mesh/core/services/smart_home_service.dart';
import 'package:guardian_mesh/features/mesh/domain/mesh_repository.dart';
import 'mesh_event.dart';
import 'mesh_state.dart';

class MeshBloc extends Bloc<MeshEvent, MeshState> {
  final MeshRepository _meshRepository;
  final SmartHomeService _smartHomeService = SmartHomeService();
  StreamSubscription? _sosSubscription;

  MeshBloc({required MeshRepository meshRepository})
      : _meshRepository = meshRepository,
        super(const MeshState()) {
    on<StartMeshMonitoring>(_onStartMeshMonitoring);
    on<StopMeshMonitoring>(_onStopMeshMonitoring);
    on<TriggerSos>(_onTriggerSos);
    on<SosSignalReceived>(_onSosSignalReceived);
  }

  Future<void> _onStartMeshMonitoring(
    StartMeshMonitoring event,
    Emitter<MeshState> emit,
  ) async {
    // Start Foreground Service to keep mesh alive
    await BackgroundService.startService();
    
    await _meshRepository.startAdvertising();
    await _meshRepository.startDiscovery();
    
    _sosSubscription?.cancel();
    _sosSubscription = _meshRepository.onSosReceived.listen((uuid) {
      add(SosSignalReceived(uuid));
    });

    emit(state.copyWith(status: MeshStatus.monitoring));
  }

  Future<void> _onStopMeshMonitoring(
    StopMeshMonitoring event,
    Emitter<MeshState> emit,
  ) async {
    await _meshRepository.stopMesh();
    _sosSubscription?.cancel();
    await BackgroundService.stopService();
    emit(state.copyWith(status: MeshStatus.idle));
  }

  Future<void> _onTriggerSos(
    TriggerSos event,
    Emitter<MeshState> emit,
  ) async {
    await _meshRepository.broadcastSos(event.uuid);
    
    // Activate Local Home Defense
    await _smartHomeService.triggerHomeDefense();
    
    emit(state.copyWith(
      status: MeshStatus.triggered,
      mySosId: event.uuid,
    ));
  }

  Future<void> _onSosSignalReceived(
    SosSignalReceived event,
    Emitter<MeshState> emit,
  ) async {
    final updatedList = List<String>.from(state.activeSosIds)..add(event.uuid);
    // If we are not the one who triggered SOS, we are in forwarding state
    // Unless we are already triggered.
    if (state.status != MeshStatus.triggered) {
      emit(state.copyWith(
        status: MeshStatus.forwarding,
        activeSosIds: updatedList,
      ));
    } else {
      emit(state.copyWith(activeSosIds: updatedList));
    }
  }

  @override
  Future<void> close() {
    _sosSubscription?.cancel();
    _meshRepository.stopMesh();
    return super.close();
  }
}
