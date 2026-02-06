import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guardian_mesh/features/witness/data/witness_repository.dart';

// Events
abstract class WitnessEvent extends Equatable {
  const WitnessEvent();
  @override
  List<Object> get props => [];
}

class StartWitnessRecording extends WitnessEvent {
  final String sessionId;
  const StartWitnessRecording(this.sessionId);
}

class StopWitnessRecording extends WitnessEvent {}

// State
class WitnessState extends Equatable {
  final bool isRecording;
  const WitnessState({this.isRecording = false});

  @override
  List<Object> get props => [isRecording];
}

// Bloc
class WitnessBloc extends Bloc<WitnessEvent, WitnessState> {
  final WitnessRepository _repository;

  WitnessBloc({required WitnessRepository repository}) 
      : _repository = repository,
        super(const WitnessState()) {
    on<StartWitnessRecording>((event, emit) async {
      await _repository.startWitnessSession(event.sessionId);
      emit(const WitnessState(isRecording: true));
    });

    on<StopWitnessRecording>((event, emit) async {
      await _repository.stopWitnessSession();
      emit(const WitnessState(isRecording: false));
    });
  }
}
