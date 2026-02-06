import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:guardian_mesh/core/crypto/encryption_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';

class WitnessRepository {
  final EncryptionService _encryptionService;
  bool _isRecording = false;
  Timer? _chunkTimer;
  int _chunkIndex = 0;

  WitnessRepository({required EncryptionService encryptionService}) 
      : _encryptionService = encryptionService;

  Future<void> startWitnessSession(String sessionId) async {
    _isRecording = true;
    _chunkIndex = 0;
    
    // Simulate recording loop
    _chunkTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      if (!_isRecording) {
        timer.cancel();
        return;
      }
      await _processChunk(sessionId, _chunkIndex++);
    });
  }

  Future<void> stopWitnessSession() async {
    _isRecording = false;
    _chunkTimer?.cancel();
  }

  Future<void> _processChunk(String sessionId, int index) async {
    try {
      // 1. Capture Data (Mocking file creation)
      final tempDir = await getTemporaryDirectory();
      final File mockFile = File('${tempDir.path}/chunk_$index.mp4');
      await mockFile.writeAsString("Mock Audio/Video Data Content for Chunk $index");

      // 2. Encrypt
      final bytes = await mockFile.readAsBytes();
      final encryptedBytes = _encryptionService.encryptData(bytes);
      
      // 3. Upload to Firebase Storage
      final userId = FirebaseAuth.instance.currentUser?.uid ?? 'anon';
      final path = "evidence/$userId/$sessionId/chunk_$index.enc";
      
      await _uploadToFirebase(path, encryptedBytes);
      debugPrint("Uploaded encrypted chunk: $path");
      
      // 4. Calculate Hash for Notarization (Proof of Existence)
      final digest = sha256.convert(encryptedBytes);
      final fileHash = digest.toString();

      // 5. Notarize via Cloud Function (Backend API)
      await _callNotarizeFunction(sessionId, index, path, fileHash);

      // 6. Cleanup Logic (Secure Delete)
      if (await mockFile.exists()) {
        await mockFile.delete();
      }
    } catch (e) {
      debugPrint("Error processing witness chunk: $e");
    }
  }

  Future<void> _uploadToFirebase(String path, List<int> data) async {
    try {
      final ref = FirebaseStorage.instance.ref().child(path);
      await ref.putData(Uint8List.fromList(data));
    } catch (e) {
      debugPrint("Firebase Upload Error: $e");
      throw e;
    }
  }

  Future<void> _callNotarizeFunction(String sessionId, int chunkIndex, String storagePath, String fileHash) async {
    try {
      final httpsCallable = FirebaseFunctions.instance.httpsCallable('notarizeEvidence');
      final result = await httpsCallable.call(<String, dynamic>{
        'sessionId': sessionId,
        'chunkIndex': chunkIndex,
        'storagePath': storagePath,
        'fileHash': fileHash, // Correct parameter for backend
        'timestamp': DateTime.now().toIso8601String(),
      });
      debugPrint("Notarization Result: ${result.data}");
    } catch (e) {
       debugPrint("Cloud Function Error: $e");
       // Don't crash app on notarization fail, just log
    }
  }
}
