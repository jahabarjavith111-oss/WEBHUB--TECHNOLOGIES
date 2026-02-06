import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guardian_mesh/core/theme/app_theme.dart';
import 'package:guardian_mesh/features/mesh/data/nearby_mesh_repository.dart';
import 'package:guardian_mesh/features/mesh/presentation/bloc/mesh_bloc.dart';
import 'package:guardian_mesh/features/mesh/presentation/mesh_screen.dart';
import 'package:guardian_mesh/features/edge_ai/data/audio_classifier.dart';
import 'package:guardian_mesh/features/edge_ai/data/smartwatch_service.dart';
import 'package:guardian_mesh/features/edge_ai/presentation/bloc/edge_ai_bloc.dart';
import 'package:guardian_mesh/core/crypto/encryption_service.dart';
import 'package:guardian_mesh/features/witness/data/witness_repository.dart';
import 'package:guardian_mesh/features/witness/presentation/witness_bloc.dart';
import 'package:guardian_mesh/core/services/background_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Background Service
  await BackgroundService.init();
  
  runApp(const GuardianMeshApp());
}

class GuardianMeshApp extends StatelessWidget {
  const GuardianMeshApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => MeshBloc(
            meshRepository: NearbyMeshRepository(),
          ),
        ),
        BlocProvider(
          create: (context) => EdgeAiBloc(
            audioClassifier: AudioClassifier(),
            smartwatchService: SmartwatchService(),
          ),
        ),
        BlocProvider(
          create: (context) => WitnessBloc(
            repository: WitnessRepository(
              encryptionService: EncryptionService(),
            ),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'GuardianMesh',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const MeshScreen(),
      ),
    );
  }
}
