class MapNode {
  final String id;
  final double lat;
  final double lng;
  final double safetyScore; // 0.0 (Very Dangerous) to 1.0 (Safe Zone)
  final bool isSafeZone; // 24/7 Police/Hospital etc.

  MapNode({
    required this.id, 
    required this.lat, 
    required this.lng, 
    required this.safetyScore,
    this.isSafeZone = false,
  });
}

class CrimeZone {
  final double lat;
  final double lng;
  final double radius;
  final double severityIndex;

  CrimeZone({
    required this.lat, 
    required this.lng, 
    required this.radius, 
    required this.severityIndex,
  });

  bool contains(double pLat, double pLng) {
    // Simple Euclidean distance for prototype (approx flat earth)
    final dLat = pLat - lat;
    final dLng = pLng - lng;
    final distance = (dLat * dLat) + (dLng * dLng); // squared distance
    return distance <= (radius * radius);
  }
}

class RoadSegment {
  final MapNode start;
  final MapNode end;
  final double distanceInMeters;

  RoadSegment({required this.start, required this.end, required this.distanceInMeters});

  // Midpoint for crime zone check
  double get midLat => (start.lat + end.lat) / 2;
  double get midLng => (start.lng + end.lng) / 2;
}

class RoutePath {
  final List<MapNode> nodes;
  final double totalDistance;
  final double safetyRating;

  RoutePath({required this.nodes, required this.totalDistance, required this.safetyRating});
}
