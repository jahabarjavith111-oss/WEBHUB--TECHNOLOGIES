import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guardian_mesh/core/utils/permission_service.dart';
import 'package:guardian_mesh/features/mesh/presentation/bloc/mesh_bloc.dart';
import 'package:guardian_mesh/features/mesh/presentation/bloc/mesh_event.dart';
import 'package:guardian_mesh/features/mesh/presentation/bloc/mesh_state.dart';
import 'package:uuid/uuid.dart';

class MeshScreen extends StatelessWidget {
  const MeshScreen({super.key});

import 'package:guardian_mesh/features/edge_ai/presentation/bloc/edge_ai_bloc.dart';
import 'package:guardian_mesh/features/edge_ai/presentation/bloc/edge_ai_event.dart';
import 'package:guardian_mesh/features/edge_ai/presentation/bloc/edge_ai_state.dart';
import 'package:guardian_mesh/features/edge_ai/presentation/guardian_safety_controller.dart';
import 'package:guardian_mesh/features/route/presentation/route_screen.dart';
import 'package:guardian_mesh/features/witness/presentation/witness_bloc.dart';
import 'package:uuid/uuid.dart';

class MeshScreen extends StatefulWidget {
  const MeshScreen({super.key});

  @override
  State<MeshScreen> createState() => _MeshScreenState();
}

class _MeshScreenState extends State<MeshScreen> {
  @override
  void initState() {
    super.initState();
    // AUTOMATIC START: As requested by User
    // We delay slightly to allow BlocProvider to settle
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
         context.read<MeshBloc>().add(StartMeshMonitoring());
         context.read<EdgeAiBloc>().add(StartEdgeAiMonitoring());
         debugPrint("Automatic: GuardianMesh Shield Activated.");
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("GuardianMesh SOS")),
      body: MultiBlocListener(
        listeners: [
          BlocListener<MeshBloc, MeshState>(
            listener: (context, state) {
              if (state.status == MeshStatus.forwarding) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Forwarding SOS: ${state.activeSosIds.last}")),
                );
              }
            },
          ),
          BlocListener<EdgeAiBloc, EdgeAiState>(
            listener: (context, state) {
              if (state.riskDetected) {
                final uuid = const Uuid().v4();
                final meshState = context.read<MeshBloc>().state;
                if (meshState.status != MeshStatus.triggered) {
                   context.read<MeshBloc>().add(TriggerSos("AUTO-$uuid"));
                   ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("RISK DETECTED! Auto-SOS Triggered.")),
                   );
                }
              }
            },
          ),
          BlocListener<MeshBloc, MeshState>(
            listener: (context, state) {
              if (state.status == MeshStatus.triggered) {
                // Auto-start witness recording
                final sessionId = state.mySosId ?? "unknown_${DateTime.now().millisecondsSinceEpoch}";
                context.read<WitnessBloc>().add(StartWitnessRecording(sessionId));
              } else if (state.status == MeshStatus.idle) {
                context.read<WitnessBloc>().add(StopWitnessRecording());
              }
            },
          ),
        ],
        child: BlocBuilder<MeshBloc, MeshState>(
          builder: (context, meshState) {
            return SingleChildScrollView(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    _buildStatusIndicator(meshState.status),
                    const SizedBox(height: 20),
                    _buildEdgeAiControls(context),
                    const SizedBox(height: 40),
                    if (meshState.status == MeshStatus.idle)
                      ElevatedButton(
                        onPressed: () async {
                          bool granted = await PermissionService.requestMeshPermissions();
                          if (granted && context.mounted) {
                            context.read<MeshBloc>().add(StartMeshMonitoring());
                            context.read<EdgeAiBloc>().add(StartEdgeAiMonitoring());
                          }
                        },
                        child: const Text("Activate Mesh & AI Shield"),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context, 
                            MaterialPageRoute(builder: (_) => const RouteScreen())
                          );
                        },
                        icon: const Icon(Icons.map),
                        label: const Text("Plan Safe Route"),
                      ),
                    if (meshState.status == MeshStatus.monitoring || meshState.status == MeshStatus.forwarding)
                      _buildSosButton(context),
                    if (meshState.status == MeshStatus.triggered)
                      _buildTriggeredView(context),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEdgeAiControls(BuildContext context) {
    return BlocBuilder<EdgeAiBloc, EdgeAiState>(
      builder: (context, state) {
        if (!state.isMonitoring) return const SizedBox.shrink();
        return Card(
          color: Colors.white10,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                const Text("Edge AI Guardian", style: TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Icon(Icons.favorite, color: Colors.red),
                        Text("${state.heartRate} BPM"),
                      ],
                    ),
                    Column(
                      children: [
                        Icon(Icons.mic, color: state.isScreamDetected ? Colors.red : Colors.grey),
                        Text(state.isScreamDetected ? "SCREAM!" : "Listening"),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text("Mock Tools (Debug)", style: TextStyle(fontSize: 10, color: Colors.grey)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Switch(
                      value: state.heartRate > 100, 
                      onChanged: (val) => context.read<EdgeAiBloc>().add(ToggleMockStress(val)),
                    ),
                    const Text("Stress"),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.monitor_heart),
                      onPressed: () async {
                         // Open the Camera Pulse Monitor (heart_bpm)
                         await showDialog(
                           context: context,
                           builder: (ctx) => GuardianSafetyController.buildPulseMonitor(context),
                         );
                      },
                    ),
                    const Text("Camera BPM"),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusIndicator(MeshStatus status) {
    Color color;
    String text;
    switch (status) {
      case MeshStatus.idle:
        color = Colors.grey;
        text = "Offline";
        break;
      case MeshStatus.monitoring:
        color = Colors.green;
        text = "Monitoring (Safe)";
        break;
      case MeshStatus.forwarding:
        color = Colors.orange;
        text = "Forwarding Signal";
        break;
      case MeshStatus.triggered:
        color = Colors.red;
        text = "SOS TRIGGERED";
        break;
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildSosButton(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        final uuid = const Uuid().v4();
        context.read<MeshBloc>().add(TriggerSos(uuid));
      },
      child: Container(
        width: 200,
        height: 200,
        decoration: BoxDecoration(
          color: Colors.red,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.5),
              blurRadius: 20,
              spreadRadius: 5,
            )
          ],
        ),
        child: const Center(
          child: Text(
            "HOLD SOS",
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTriggeredView(BuildContext context) {
    return Column(
      children: [
        const Text(
          "HELP IS ON THE WAY",
          style: TextStyle(color: Colors.red, fontSize: 30, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        const CircularProgressIndicator(color: Colors.red),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () {
            context.read<MeshBloc>().add(StopMeshMonitoring()); 
            // In real app, we would verify safety before resolving
            Future.delayed(const Duration(milliseconds: 500), () {
               if(context.mounted) context.read<MeshBloc>().add(StartMeshMonitoring());
            });
          },
          child: const Text("I AM SAFE (RESOLVE)"),
        )
      ],
    );
  }
}
