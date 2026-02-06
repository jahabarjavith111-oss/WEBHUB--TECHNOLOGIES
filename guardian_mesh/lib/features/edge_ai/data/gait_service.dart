import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

class GaitService {
  StreamSubscription<AccelerometerEvent>? _accelSubscription;
  final StreamController<String> _anomalyController = StreamController.broadcast();

  Stream<String> get onAnomalyDetected => _anomalyController.stream;

  void startMonitoring() {
    // User Snippet Integration
    _accelSubscription = accelerometerEvents.listen((AccelerometerEvent event) {
      // Calculate Vector Magnitude using pow() as per snippet
      double magnitude = sqrt(pow(event.x, 2) + pow(event.y, 2) + pow(event.z, 2));

      // 9.8 is gravity. > 25 indicates sudden run/fall
      if (magnitude > 25.0) { 
        _initiateSafetyCheck(magnitude);
      }
    });
    debugPrint("Gait Monitoring Started");
  }

  void _initiateSafetyCheck(double magnitude) {
     print("Anomaly Detected: Running or Forceful Movement! (${magnitude.toStringAsFixed(1)})");
     // Trigger vibration or 5-second countdown before SOS (Handled by BLoC risk consumer)
     _anomalyController.add("Sudden gait anomaly: Running/Fall");
  }

  void stopMonitoring() {
    _accelSubscription?.cancel();
    _accelSubscription = null;
    debugPrint("Gait Monitoring Stopped");
  }

  void dispose() {
    stopMonitoring();
    _anomalyController.close();
  }
}
