import 'dart:async';
import 'package:guardian_mesh/features/edge_ai/data/edge_ai_processor.dart'; // Import interface/switch to match types implies circular dep? 
// No, we implement the class structure.
// Actually, since we use the same filename "edge_ai_processor.dart" as the export, 
// the export file DEFINES the class name "EdgeAIProcessor" by exporting one of the files.
// So we cannot implement "EdgeAIProcessor" here if we aren't defining it.
// We must separate Interface from Implementation or just duplicate the public signature.
// Since 'edge_ai_native.dart' defines 'class EdgeAIProcessor', this stub must also define 'class EdgeAIProcessor'.

class EdgeAIProcessor {
  Stream<bool> get onScreamDetected => Stream.empty();

  Future<void> initialize() async {
    print("EdgeAI (Web): Initialized (Stub)");
  }

  void startListening() {
    print("EdgeAI (Web): Start Listening (Stub - Not Supported)");
  }

  void stopListening() {
     print("EdgeAI (Web): Stop Listening (Stub)");
  }
  
  void setMockScream(bool enable) {
     print("EdgeAI (Web): Mock Scream $enable (Stub)");
  }

  void dispose() {}
}
