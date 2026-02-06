import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
 
import 'package:guardian_mesh/features/mesh/presentation/bloc/mesh_bloc.dart';
import 'package:guardian_mesh/features/mesh/presentation/bloc/mesh_event.dart';
import 'package:guardian_mesh/features/witness/presentation/witness_bloc.dart';

// User Snippet adapted to be a Widget/Controller hybrid for UI integration
class GuardianSafetyController extends StatelessWidget {
  final Widget child;

  const GuardianSafetyController({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // We don't block the UI with the Dialog immediately, 
    // instead we expose a wrapper that can be invoked.
    return child;
  }

  // 1. Monitor Heart Rate via Camera (rPPG) - Exposed as a static method/widget builder
  static Widget buildPulseMonitor(BuildContext context) {
    // Note: HeartBPMDialog usually needs to be pushed or shown.
    // Here we wrap it in a container for embedding or show it.
    // For "Zero-Touch", this likely runs when manually activated "Stress Mode" in UI.
    return AlertDialog(
      title: const Text("Pulse Monitor"),
      content: const Text("HeartBPM package removed due to camera version conflict. Using internal rPPG service instead."),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close"))
      ],
    );
  }

  // 2. The "Zero-Touch" Autonomous Trigger
  static void _initiateZeroTouchRescue(BuildContext context, int bpm) {
    print("CRITICAL: Heart Rate $bpm detected. Starting Rescue...");
    
    // Check if already triggered
    final meshState = context.read<MeshBloc>().state;
    /* 
      We link to our existing BLoC architecture:
      - MeshBloc handles the "startMeshSOS" logic via `TriggerSos`
      - WitnessBloc handles "startEvidenceRecording" via listener in UI or manual add
    */
    
    if (meshState.status != MeshStatus.triggered) {
       // Start Mesh Broadcast (Works without Internet)
       // Message: "DISTRESS: BPM $bpm at Location: [LAT/LONG]" -> We pass UUID mostly, map lat/long in repo
       context.read<MeshBloc>().add(TriggerSos("BPM-$bpm-AUTO"));
       
       // Start Evidence Collection (Voice/Video) -> Handled by listener in MeshScreen usually,
       // but we can force it here just in case.
       final sessionId = "BPM-${DateTime.now().millisecondsSinceEpoch}";
       context.read<WitnessBloc>().add(StartWitnessRecording(sessionId));
    }
  }
}
