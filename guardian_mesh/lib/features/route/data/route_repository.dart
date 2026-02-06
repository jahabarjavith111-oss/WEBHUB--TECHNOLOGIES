import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:guardian_mesh/features/route/domain/route_entity.dart';

class RouteRepository {
  // Mock Graph of a small neighborhood (San Francisco for Demo)
  // Mock Graph of a small neighborhood (New Delhi, India for Demo)
  final List<MapNode> _nodes = [
    MapNode(id: "home", lat: 28.6270, lng: 77.2150, safetyScore: 1.0, isSafeZone: true), // Connaught Place (Center)
    MapNode(id: "A", lat: 28.6280, lng: 77.2160, safetyScore: 0.2), // Narrow Lane
    MapNode(id: "B", lat: 28.6260, lng: 77.2140, safetyScore: 0.8), // Main Road
    MapNode(id: "C", lat: 28.6290, lng: 77.2170, safetyScore: 0.5), 
    MapNode(id: "dest", lat: 28.6300, lng: 77.2180, safetyScore: 0.9, isSafeZone: true), // Metro Station
  ];

  // Adjacency list: NodeId -> {NeighborId : Distance}
  // Distances approximated for weighing (unit doesn't matter much for demo graph, assumed meters/relative)
  final Map<String, Map<String, double>> _edges = {
    "home": {"A": 100.0, "B": 150.0},
    "A": {"home": 100.0, "C": 80.0},
    "B": {"home": 150.0, "C": 60.0, "dest": 200.0},
    "C": {"A": 80.0, "B": 60.0, "dest": 120.0},
    "dest": {"B": 200.0, "C": 120.0},
  };

  // Cache for hotspots
  List<CrimeZone> _hotspots = [];

  RouteRepository();

  /// Fetches the latest safety hotspots from Firebase
  Future<void> fetchSafetyHotspots() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('safety_hotspots').get();
      _hotspots = snapshot.docs.map((doc) {
        final data = doc.data();
        final GeoPoint loc = data['location'] as GeoPoint;
        return CrimeZone(
          lat: loc.latitude,
          lng: loc.longitude,
          radius: (data['radius'] as num).toDouble(),
          severityIndex: (data['severityIndex'] as num).toDouble(),
        );
      }).toList();
      debugPrint("Fetched ${_hotspots.length} safety hotspots from Firestore");
    } catch (e) {
      debugPrint("Error fetching hotspots from Firestore: $e");
      // Fallback to empty or cached/mock if offline
      _hotspots = [
        CrimeZone(lat: 28.6280, lng: 77.2160, radius: 0.0005, severityIndex: 2.0), // Mock fallback (Narrow Lane A)
      ];
    }
  }

  // User Algorithm: Calculate Safety Weight
  double _calculateSafetyWeight(RoadSegment segment, List<CrimeZone> hotspots) {
    // 1. Base Distance
    double baseWeight = segment.distanceInMeters;

    // 2. Extract Safety Parameters for Equation (Mocking data for map nodes)
    // In real app, these come from segment.start.lightLevel, segment.end.density, etc.
    // Here we map our existing 'safetyScore' (0-1) to Light/Density for the formula.
    // Assuming safetyScore 0.2 = Light 0.2 (Dark), Density 0.1 (Empty)
    double lightLevel = segment.end.safetyScore; 
    double density = segment.end.isSafeZone ? 0.9 : 0.4; // Safe zones are dense/populated

    // 3. User Provided Equation:
    // double safetyRisk = (1.0 - lightLevel) + (1.0 - density);
    // return distance * (1.0 + safetyRisk);
    double safetyRisk = (1.0 - lightLevel) + (1.0 - density);
    double finalWeight = baseWeight * (1.0 + safetyRisk);
    
    // 4. Hotspot Penalty (Additional Layer)
    for (var zone in hotspots) {
      if (zone.contains(segment.midLat, segment.midLng)) {
         finalWeight *= (1.0 + zone.severityIndex); // Compound the risk
      }
    }

    return finalWeight;
  }

  // Dijkstra Algorithm
  Future<RoutePath> findRoute({required String startId, required String endId, bool prioritizeSafety = true}) async {
    // Ensure we have the latest data
    if (_hotspots.isEmpty) {
      await fetchSafetyHotspots();
    }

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
