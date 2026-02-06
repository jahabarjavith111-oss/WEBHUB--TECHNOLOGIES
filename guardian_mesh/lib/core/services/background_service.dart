import 'dart:async';
import 'dart:ui';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:tflite_audio/tflite_audio.dart';
// import 'package:guardian_mesh/features/mesh/data/nearby_mesh_repository.dart'; // Logic needing pure dart or isolation

class BackgroundService {
  static Future<void> init() async {
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: 'guardian_mesh_service',
        initialNotificationTitle: 'GuardianMesh Active',
        initialNotificationContent: 'Monitoring Mesh Network & Edge AI...',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );

    await service.startService();
  }

  static Future<void> startService() async {
    final service = FlutterBackgroundService();
    var isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  static Future<void> stopService() async {
    final service = FlutterBackgroundService();
    service.invoke("stopService");
  }
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  // 1. Initialize TFLite for Acoustic Monitoring (User Snippet Adaptation)
  try {
    // Note: Adjusting path to match project structure 'assets/models/scream_detection.tflite'
    // If user specifically wants 'stress_model.tflite', they should rename the asset.
    await TfliteAudio.loadModel(
      model: 'assets/models/scream_detection.tflite',
      label: 'assets/models/labels.txt', 
      inputType: 'decodedWav',
    );
    print("Background TFLite Loaded");
  } catch (e) {
    print("Background TFLite Error: $e");
  }

  // 2. Pulse monitoring logic would trigger this
  service.on('trigger_sos').listen((event) {
    if (event != null) {
      _initiateGuardianMeshRescue();
    }
  });

  service.on('stopService').listen((event) {
    service.stopSelf();
  });
  
  // Keep service alive
  Timer.periodic(const Duration(seconds: 1), (timer) async {
    if (service is AndroidServiceInstance) {
      if (await service.isForegroundService()) {
        service.setForegroundNotificationInfo(
          title: "GuardianMesh Sentinel",
          content: "Active Defense Mode: ON",
        );
      }
    }
    
    // Perform periodic AI checks here if not event-based
  });
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

void _initiateGuardianMeshRescue() {
  print("CRITICAL: GUARDIAN MESH RESCUE INITIATED FROM BACKGROUND");
  // In a real isolated setup, we would perform pure-dart Mesh broadcast here
  // or use MethodChannels to talk to the native layer if needed.
  // For this prototype, we log the critical action.
}
