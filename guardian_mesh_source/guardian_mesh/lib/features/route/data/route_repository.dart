import 'dart:math';
import 'package:guardian_mesh/features/route/domain/route_entity.dart';

class RouteRepository {
  // Mock Graph of a small neighborhood
  final List<MapNode> _nodes = [
    MapNode(id: "home", lat: 0, lng: 0, safetyScore: 1.0, isSafeZone: true),
    MapNode(id: "A", lat: 0, lng: 1, safetyScore: 0.2), // Dark alley
    MapNode(id: "B", lat: 1, lng: 0, safetyScore: 0.8), // Well lit main street
    MapNode(id: "C", lat: 1, lng: 1, safetyScore: 0.5), 
    MapNode(id: "dest", lat: 2, lng: 2, safetyScore: 0.9, isSafeZone: true),
  ];

  // Adjacency list: NodeId -> {NeighborId : Distance}
  final Map<String, Map<String, double>> _edges = {
    "home": {"A": 1.0, "B": 1.0},
    "A": {"home": 1.0, "C": 1.0},
    "B": {"home": 1.0, "C": 1.0, "dest": 2.5},
    "C": {"A": 1.0, "B": 1.0, "dest": 1.5},
    "dest": {"B": 2.5, "C": 1.5},
  };

  // Mock Crime Data (Hotspots)
  final List<CrimeZone> _hotspots = [
    CrimeZone(lat: 0.5, lng: 1.0, radius: 0.4, severityIndex: 2.0), // Near Node A (Dark Alley)
    CrimeZone(lat: 1.5, lng: 1.5, radius: 0.3, severityIndex: 1.5), // Near Node C
  ];

  // User Algorithm: Calculate Safety Weight
  double _calculateSafetyWeight(RoadSegment segment, List<CrimeZone> hotspots) {
    double baseWeight = segment.distanceInMeters;
    double riskFactor = 1.0;

    // Check against Crime Zones
    for (var zone in hotspots) {
      if (zone.contains(segment.midLat, segment.midLng)) {
        // High crime = High "cost" to traverse
        riskFactor += zone.severityIndex; 
      }
    }

    // Safe Havens (24/7 zones) act as "Gravity" pull for safer paths
    if (segment.start.isSafeZone || segment.end.isSafeZone) {
       riskFactor -= 0.3; // 30% safety discount
    }

    // Ensure riskFactor doesn't go below reasonable threshold
    if (riskFactor < 0.1) riskFactor = 0.1;

    return baseWeight * riskFactor;
  }

  // Dijkstra Algorithm
  Future<RoutePath> findRoute({required String startId, required String endId, bool prioritizeSafety = true}) async {
    Map<String, double> scores = {};
    Map<String, String?> previous = {};
    List<String> unvisited = [];

    // Initialize
    for (var node in _nodes) {
      scores[node.id] = double.infinity;
      previous[node.id] = null;
      unvisited.add(node.id);
    }
    scores[startId] = 0;

    while (unvisited.isNotEmpty) {
      // Get closest unvisited node
      unvisited.sort((a, b) => scores[a]!.compareTo(scores[b]!));
      String current = unvisited.first;
      unvisited.removeAt(0);

      if (current == endId) break;
      if (scores[current] == double.infinity) break;

      // Check neighbors
      _edges[current]?.forEach((neighbor, distance) {
        if (unvisited.contains(neighbor)) {
          double weight = distance;
          
          if (prioritizeSafety) {
            // Construct RoadSegment for calculation
            final startNode = _nodes.firstWhere((n) => n.id == current);
            final endNode = _nodes.firstWhere((n) => n.id == neighbor);
            final segment = RoadSegment(start: startNode, end: endNode, distanceInMeters: distance);
            
            // Use User's Weighted Algorithm
            weight = _calculateSafetyWeight(segment, _hotspots);
          }

          double newScore = scores[current]! + weight;
          if (newScore < scores[neighbor]!) {
            scores[neighbor] = newScore;
            previous[neighbor] = current;
          }
        }
      });
    }

    // Reconstruct path
    List<MapNode> path = [];
    String? at = endId;
    while (at != null) {
      path.add(_nodes.firstWhere((n) => n.id == at));
      at = previous[at];
    }
    
    return RoutePath(
      nodes: path.reversed.toList(), 
      totalDistance: scores[endId]!, 
      safetyRating: prioritizeSafety ? 0.95 : 0.6 // Mock metric
    );
  }
}
