import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:guardian_mesh/features/mesh/domain/mesh_repository.dart';

class WebMeshRepository implements MeshRepository {
  final _sosController = StreamController<String>.broadcast();

  @override
  Stream<String> get onSosReceived => _sosController.stream;

  @override
  Future<void> startAdvertising() async {
    debugPrint("WebMesh: Advertising simulated (Listening to cloud events)");
    // On Web, "Advertising" effectively means subscribing to a user-specific cloud channel
    // In a real implementation, this would listen to Firestore 'active_alerts'
  }

  @override
  Future<void> startDiscovery() async {
    debugPrint("WebMesh: Discovery simulated (Scanning cloud events)");
    // On Web, "Discovery" means querying nearby active alerts in Database
  }

  @override
  Future<void> broadcastSos(String uuid) async {
    debugPrint("WebMesh: Broadcasting SOS $uuid to Cloud Dashboard");
    // Web upload logic (Cloud Function Call via Repository handled by Bloc usually)
  }

  @override
  Future<void> stopMesh() async {
    debugPrint("WebMesh: Stopped");
  }
}
