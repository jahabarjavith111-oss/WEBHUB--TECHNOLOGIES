import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:tflite_audio/tflite_audio.dart';

class EdgeAIProcessor {
  Interpreter? _interpreter;
  final _screamController = StreamController<bool>.broadcast();
  bool _isListening = false;
  
  // Mock trigger for testing
  bool _forceScreamDetection = false;

  Stream<bool> get onScreamDetected => _screamController.stream;

  Future<void> initialize() async {
    try {
      // 1. Configure Interpreter Options
      var interpreterOptions = InterpreterOptions()..threads = 4;

      // Note: NPU delegation (NNAPI) requires specific platform setup and NDK.
      // For stability in this prototype, we default to optimized CPU execution.
      // To enable NPU: interpreterOptions.addDelegate(NnApiDelegate());

      // 2. Initialize the interpreter
      _interpreter = await Interpreter.fromAsset(
        'assets/models/scream_detection.tflite', 
        options: interpreterOptions,
      );

      print("Model loaded with CPU Acceleration (4 threads).");
    } catch (e) {
      print("Model Load Error: $e");
    }
    
    // Also init high-level TfliteAudio wrapper for consistency
    await TfliteAudio.loadModel(
      model: 'assets/models/scream_detection.tflite',
      label: 'assets/models/labels.txt',
      inputType: 'decodedWav',
    );
  }

  void startListening() {
    if (_isListening) return;
    _isListening = true;

    // Use TfliteAudio stream for optimized gathering
     var recognitionStream = TfliteAudio.startAudioRecognition(
      sampleRate: 44100, // CD Quality
      bufferSize: 22016, 
      detectionThreshold: 0.7, 
    );

    recognitionStream.listen((event) {
      dynamic result = event; 
      String label = result.toString();
      if (result is Map) {
         label = result["recognitionResult"]?.toString() ?? "";
      }
      
      if (label.contains("Scream")) {
         print("CRITICAL: Distress Sound Detected! ($label)");
         _screamController.add(true); 
      }
    });
    print("Edge AI Processor Audio Stream Started.");
  }

  void stopListening() {
    _isListening = false;
    TfliteAudio.stopAudioRecognition();
  }

  void setMockScream(bool enable) {
    _forceScreamDetection = enable;
    if (enable) _screamController.add(true);
  }

  void dispose() {
    _interpreter?.close();
    _screamController.close();
  }
}
