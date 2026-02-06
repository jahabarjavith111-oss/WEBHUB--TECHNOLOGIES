import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class SmartHomeService {
  // CONFIG: In real app, store this in flutter_secure_storage
  final String _webhookUrl = 'https://your-ha-instance.duckdns.org/api/webhook/emergency_lock';
  final String _authToken = 'YOUR_TOKEN'; 

  Future<void> triggerHomeDefense() async {
    try {
      debugPrint("Triggering Smart Home Defense Protocols...");
      
      // Triggering a Home Assistant webhook to lock doors and flash lights
      final response = await http.post(
        Uri.parse(_webhookUrl),
        headers: {
          'Authorization': 'Bearer $_authToken',
          'Content-Type': 'application/json',
        },
        body: '{"action": "emergency_lockdown"}',
      );

      if (response.statusCode == 200) {
        debugPrint("Smart Home Defense Activated: Doors Locked / Lights Flashing");
      } else {
        debugPrint("Smart Home Error: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      debugPrint("Smart Home Connection Failed: $e");
    }
  }
}
