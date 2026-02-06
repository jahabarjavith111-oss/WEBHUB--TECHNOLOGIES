import 'dart:async';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

class BioData {
  final double glucose; // mg/dL
  final double sodium;  // mmol/L
  BioData(this.glucose, this.sodium);
}

class SmartwatchService {
  final _heartRateController = StreamController<int>.broadcast();
  final _bioDataController = StreamController<BioData>.broadcast(); // New Metabolic Stream
  final HealthFactory _health = HealthFactory();
  Timer? _timer;
  bool _isStressTest = false; 

  Stream<int> get heartRateStream => _heartRateController.stream;
  Stream<BioData> get bioDataStream => _bioDataController.stream;

  Future<void> startMonitoring() async {
    final types = [
      HealthDataType.HEART_RATE,
      HealthDataType.BLOOD_GLUCOSE, 
      // Note: Sodium not typically available in standard Healthkit/GoogleFit types directly, 
      // often requires custom sensor SDK or DIET input. We will mock/sim it for the prototype logic.
    ];
    // ... existing permission logic ...
    bool requested = await _health.requestAuthorization(types); // Simplified for block
    
    if (requested) {
      _pollHealthData(types);
    } else {
       // ... fallback ...
    }
  }

  void _pollHealthData(List<HealthDataType> types) {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) async {
       if (_isStressTest) { 
         _heartRateController.add(140);
         // Simulate Metabolic Stress: Low Glucose (<70), High Sodium (>145)
         _bioDataController.add(BioData(65.0, 148.0)); 
         return; 
       }
       
       try {
          // ... (Fetch real Heart Rate like before) ...
          
          // Fetch Real Glucose if available
          // final glucoseData = await _health.getHealthDataFromTypes(..., [HealthDataType.BLOOD_GLUCOSE]);
          // double realGlucose = ...;
          
          // For Prototype Stability, we emit "Normal" bio data if not in Stress Test
          // Glucose: 90-110, Sodium: 135-145
          _bioDataController.add(BioData(95.0, 140.0));
          
       } catch (e) { print("Error reading health data: $e"); }
    });
  }

  // ... (Rest of existing methods)


  void toggleStressTest(bool enable) {
    _isStressTest = enable;
  }
  
  void dispose() {
    _heartRateController.close();
    _timer?.cancel();
  }
}
