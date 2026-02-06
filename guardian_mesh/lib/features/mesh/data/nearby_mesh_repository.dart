import 'dart:async';
import 'dart:convert';
import 'dart:typed_data'; // for Uint8List
import 'package:flutter/foundation.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:guardian_mesh/features/mesh/domain/mesh_repository.dart';
import 'package:guardian_mesh/core/crypto/encryption_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NearbyMeshRepository implements MeshRepository {
  final Strategy _strategy = Strategy.P2P_CLUSTER;
  final String _userName = "GuardianNode_${DateTime.now().millisecondsSinceEpoch}";
  
  // Shared Mesh Key (Prototype). In real app, this would be rotated/provisioned.
  final EncryptionService _encryption = EncryptionService.withKey("GUARDIAN_MESH_SECURE_KEY_2024");
  
  // Stream controller to expose received SOS signals
  final _sosController = StreamController<String>.broadcast();

  // Keep track of connected endpoints to broadcast to them
  final Map<String, String> _connectedEndpoints = {}; // Map<EndpointId, EndpointName>

  @override
  Stream<String> get onSosReceived => _sosController.stream;

  @override
  Future<void> startAdvertising() async {
    try {
      // nearby_connections v4+ API
      await Nearby().startAdvertising(
        _userName, 
        Strategy.P2P_CLUSTER, 
        onConnectionInitiated: (String id, ConnectionInfo info) {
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
      debugPrint("Mesh: Advertising started as $_userName (ServiceId: com.guardian.mesh)");
    } catch (e) {
      debugPrint("Mesh failed: $e");
    }
  }

  @override
  Future<void> startDiscovery() async {
    try {
      await Nearby().startDiscovery(
        _userName,
        Strategy.P2P_CLUSTER,
        onEndpointFound: (String id, String userName, String serviceId) {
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
      debugPrint("Mesh: Discovery started (ServiceId: com.guardian.mesh). Scanning for neighbors...");
    } catch (e) {
      debugPrint("Error discovery: $e");
    }
  }

  void _onConnectionInitiated(String id, ConnectionInfo info) async {
    await Nearby().acceptConnection(
      id,
      onPayLoadRecieved: (String endPointId, Payload payload) {
        if (payload.type == PayloadType.BYTES) {
          try {
            // Decrypt the payload
            final decryptedBytes = _encryption.decryptData(payload.bytes!.toList());
            final String message = utf8.decode(decryptedBytes);
            
            // Handle Message Logic (Relay vs Upload)
            _handleIncomingMessage(message, endPointId); 
          } catch (e) {
            debugPrint("Decryption failed from $endPointId: $e");
          }
        }
      },
    );
  }

  void _onConnectionResult(String id, Status status) {
    if (status == Status.CONNECTED) {
      _connectedEndpoints[id] = "ConnectedNode"; 
    }
  }

  // Refined Logic based on User Snippet
  Future<void> _handleIncomingMessage(String message, String senderId) async {
    // Message format: "SOS:<uuid>"
    if (message.startsWith("SOS:")) {
      final uuid = message.substring(4);
      _sosController.add(uuid); // Notify local UI

      // Check Internet Connectivity
      var connectivityResult = await (Connectivity().checkConnectivity());
      bool hasNet = connectivityResult != ConnectivityResult.none;

      if (hasNet) {
        // If peer has internet, upload to Black Box immediately
        print("INTERNET DETECTED: Uploading SOS $uuid to Cloud...");
        await _uploadToBlackBox(uuid); // Simulating payload upload

        // Notify Sender "RESCUE_DISPATCHED"
        try {
          final ackMsg = "ACK:RESCUE_DISPATCHED";
          final ackBytes = _encryption.encryptData(utf8.encode(ackMsg));
          await Nearby().sendPayload(senderId, Payload.forBytes(Uint8List.fromList(ackBytes)));
        } catch (e) {
          print("Failed to send ACK: $e");
        }
      } else {
         // If no internet, continue "Hopping" the signal (Broadcast to others)
         print("NO INTERNET: Relaying SOS $uuid to Mesh...");
         broadcastSos(uuid); 
      }
    }
  }

  Future<void> _uploadToBlackBox(String uuid) async {    
    try {
      // Logic adapted from User Snippet: gatewayUpload
      // Note: In this repo method, we might not have the raw video file bytes directly here
      // as they are handled by WitnessRepository. 
      // However, we represent the "Signal Upload" here.
      
      // 1. Simulate Video Proof Link (Mock, or retrieved from WitnessRepo in a real integrated flow)
      String downloadUrl = "https://mock-storage.firebase/evidence/SOS_${DateTime.now().millisecondsSinceEpoch}.mp4";
      
      // 2. Create the "Black Box" Record in Firestore
      // We assume we have access to current location via a fast cache or last known pos
      // For prototype, we use hardcoded 0,0 or pull from a LocationService if available
      await FirebaseFirestore.instance.collection('emergency_alerts').add({
        'timestamp': FieldValue.serverTimestamp(),
        // 'location': GeoPoint(currentLat, currentLong), // Requires Geolocator here
        'location': const GeoPoint(0, 0), // Placeholder
        'evidenceUrl': downloadUrl,
        'status': 'AWAITING_AI_ASSESSMENT',
        'original_mesh_data': uuid // Using UUID as the data payload for this mesh packet
      });
      
      print("Uploaded SOS Incident to Firestore (AWAITING_AI_ASSESSMENT).");
    } catch (e) {
      print("Cloud Upload Failed: $e");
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
        await Nearby().sendPayload(endpointId, Payload.forBytes(Uint8List.fromList(encryptedBytes)));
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
