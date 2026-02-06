import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:guardian_mesh/features/mesh/domain/mesh_repository.dart';
import 'package:guardian_mesh/core/crypto/encryption_service.dart';

class NearbyMeshRepository implements MeshRepository {
  final Strategy _strategy = Strategy.P2P_CLUSTER;
  final String _userName = "GuardianNode_${DateTime.now().millisecondsSinceEpoch}";
  
  // Shared Mesh Key (Prototype). In real app, this would be rotated/provisioned.
  final EncryptionService _encryption = EncryptionService.withKey("GUARDIAN_MESH_SECURE_KEY_2024");
  
  // Stream controller to expose received SOS signals
  final _sosController = StreamController<String>.broadcast();

  // Keep track of connected endpoints to broadcast to them
  final Map<String, ConnectionInfo> _connectedEndpoints = {};

  @override
  Stream<String> get onSosReceived => _sosController.stream;

  @override
  Future<void> startAdvertising() async {
    try {
      // 1. Check permissions first (Critical for Nearby API)
      await Nearby().askLocationPermission();
      
      // 2. Start Advertising
      await Nearby().startAdvertising(
        _userName,
        Strategy.P2P_CLUSTER, // Best for many-to-many mesh hopping
        onConnectionInitiated: (String id, ConnectionInfo info) {
          // Auto-accept every connection to relay the signal (Mesh Logic)
          _onConnectionInitiated(id, info);
        },
        onConnectionResult: (String id, Status status) {
          _onConnectionResult(id, status);
        },
        onDisconnected: (String id) {
          _connectedEndpoints.remove(id);
        },
        serviceId: "com.guardian.mesh",
      );
    } catch (e) {
      debugPrint("Mesh failed: $e");
    }
  }

  @override
  Future<void> startDiscovery() async {
    try {
      await Nearby().startDiscovery(
        _userName,
        _strategy,
        onEndpointFound: (String id, String userName, String serviceId) {
          // Auto-connect to found nodes to form the mesh
          Nearby().requestConnection(
            _userName,
            id,
            onConnectionInitiated: (id, info) => _onConnectionInitiated(id, info),
            onConnectionResult: (id, status) => _onConnectionResult(id, status),
            onDisconnected: (id) => _connectedEndpoints.remove(id),
          );
        },
        onEndpointLost: (String id) {},
        serviceId: "com.guardian.mesh",
      );
    } catch (e) {
      debugPrint("Error discovery: $e");
    }
  }

  void _onConnectionInitiated(String id, ConnectionInfo info) async {
    // Auto-accept all connections to form a robust mesh
    await Nearby().acceptConnection(
      id,
      onPayLoadRecieved: (String endPointId, Payload payload) {
        if (payload.type == PayloadType.BYTES) {
          try {
            // Decrypt the payload
            final decryptedBytes = _encryption.decryptData(payload.bytes!.toList());
            final String message = utf8.decode(decryptedBytes);
            
            // Forward this data to any other connected peer (Relay Distress Signal)
            _handleIncomingMessage(message);
          } catch (e) {
            debugPrint("Decryption failed from $endPointId: $e");
          }
        }
      },
    );
  }

  void _onConnectionResult(String id, Status status) {
    if (status == Status.CONNECTED) {
      // connecting info isn't available here directly usually, but we assume it's valid
      // In a real app we'd map this better. For now we track just the ID.
      _connectedEndpoints[id] = ConnectionInfo("Node", "_", true); 
    }
  }

  void _handleIncomingMessage(String message) {
    // Message format: "SOS:<uuid>"
    if (message.startsWith("SOS:")) {
      final uuid = message.substring(4);
      _sosController.add(uuid);
      
      // Forward the signal (Flood fill / gossip protocol)
      // In a real app, implement deduplication to prevent storms
      broadcastSos(uuid); 
    }
  }

  @override
  Future<void> broadcastSos(String uuid) async {
    final msg = "SOS:$uuid";
    final bytes = utf8.encode(msg);
    final encryptedBytes = _encryption.encryptData(bytes);
    
    // Send to all connected endpoints
    for (final endpointId in _connectedEndpoints.keys) {
      try {
        await Nearby().sendBytesPayload(endpointId, Uint8List.fromList(encryptedBytes));
      } catch (e) {
        debugPrint("Failed to send to $endpointId: $e");
      }
    }
  }

  @override
  Future<void> stopMesh() async {
    await Nearby().stopAdvertising();
    await Nearby().stopDiscovery();
    await Nearby().stopAllEndpoints();
    _connectedEndpoints.clear();
  }
}
