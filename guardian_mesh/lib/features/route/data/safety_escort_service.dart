import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart' as bg;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SafetyEscortService {
  
  // 1. Setup Safe Bubble (Geofence)
  // Logic: When user leaves "Home" (100m), activate High Monitoring.
  Future<void> setupSafeBubble(double lat, double lng) async {
    // Adaptation: Using flutter_background_geolocation for robust fencing 
    // instead of the older 'geofencing' package snippet.
    
    bg.BackgroundGeolocation.addGeofence(bg.Geofence(
      identifier: "HomeBubble",
      radius: 100, // 100m radius
      latitude: lat,
      longitude: lng,
      notifyOnExit: true,
      notifyOnEntry: false,
      extras: {
        'userId': FirebaseAuth.instance.currentUser?.uid
      }
    )).then((bool success) {
      debugPrint('[Geofence] HomeBubble configured: $success');
    });

    // Listen for the event (Global listener, typically set once)
    bg.BackgroundGeolocation.onGeofence((bg.GeofenceEvent event) {
      if (event.identifier == "HomeBubble" && event.action == "EXIT") {
         activateHighMonitoring();
      }
    });
  }

  void activateHighMonitoring() {
    debugPrint("SAFE BUBBLE EXIT: Activating High Alert Monitoring...");
    // Trigger BLoC event or similar
  }

  // 2. Logic: Path Deviation (Virtual Escort)
  void checkPathDeviation(LatLng currentPos, List<LatLng> plannedPath) {
    if (plannedPath.isEmpty) return;
    
    double minDistance = _calculateMinDistanceToPath(currentPos, plannedPath);
    
    debugPrint("Current Deviation: ${minDistance.toStringAsFixed(1)} meters");

    // Threshold from snippet
    if (minDistance > 50.0) {
      triggerSilentCheckIn(); 
    }
  }

  Future<void> triggerSilentCheckIn() async {
    debugPrint("PATH DEVIATION: >50m off-route. Triggering Silent Check-in / SOS.");
    // Initiate SOS protocol via Backend API
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final callable = FirebaseFunctions.instance.httpsCallable('triggerEmergencyAlert');
        await callable.call({
          'userId': user.uid,
          'type': 'PATH_DEVIATION',
          'timestamp': DateTime.now().toIso8601String(),
          // 'location': ... passed from current state
        });
        debugPrint("Emergency Alert Triggered via Backend API");
      }
    } catch (e) {
      debugPrint("Failed to trigger backend alert: $e");
    }
  }

  // --- Math Helpers (Haversine Cross-Track Approximation) ---

  double _calculateMinDistanceToPath(LatLng p, List<LatLng> poly) {
    double minD = double.infinity;
    for (int i = 0; i < poly.length - 1; i++) {
      double d = _distToSegment(p, poly[i], poly[i+1]);
      if (d < minD) minD = d;
    }
    return minD;
  }

  // Distance from point P to segment VW
  double _distToSegment(LatLng p, LatLng v, LatLng w) {
    // Convert to simplified Cartesian for local distances (small headers) 
    // OR use Haversine. For brevity/speed in prototype, we'll use a local flat-plane approx 
    // around the user's lat (meters).
    // 1 deg lat approx 111,111 meters. 1 deg lng approx 111,111 * cos(lat).
    
    double latScale = 111111;
    double lngScale = 111111 * cos(p.latitude * pi / 180);

    double x = p.longitude * lngScale;
    double y = p.latitude * latScale;
    
    double x1 = v.longitude * lngScale;
    double y1 = v.latitude * latScale;
    
    double x2 = w.longitude * lngScale;
    double y2 = w.latitude * latScale;

    // Euclidean distance to segment in meters
    double l2 = _distSq(x1, y1, x2, y2);
    if (l2 == 0) return sqrt(_distSq(x, y, x1, y1));

    double t = ((x - x1) * (x2 - x1) + (y - y1) * (y2 - y1)) / l2;
    t = max(0, min(1, t));

    double projX = x1 + t * (x2 - x1);
    double projY = y1 + t * (y2 - y1);
    
    return sqrt(_distSq(x, y, projX, projY));
  }

  double _distSq(double x1, double y1, double x2, double y2) {
    return (x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2);
  }
}
