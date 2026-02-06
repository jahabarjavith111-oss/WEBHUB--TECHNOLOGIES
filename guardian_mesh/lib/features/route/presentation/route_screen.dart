import 'package:flutter/material.dart';
import 'package:guardian_mesh/features/route/data/route_repository.dart';
import 'package:guardian_mesh/features/route/domain/route_entity.dart';
import 'package:guardian_mesh/core/services/location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mapcn_flutter/mapcn_flutter.dart';
import 'package:latlong2/latlong.dart';

class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key});

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  final RouteRepository _repository = RouteRepository();
  RoutePath? _route;
  bool _calculating = false;
  bool _useSafeMode = true;
  String _status = "Ready to Plan";
  
  // Default center (India - New Delhi)
  final LatLng _initialCenter = const LatLng(28.6139, 77.2090);

  Future<void> _calculateRoute() async {
    setState(() {
      _calculating = true;
      _status = "Locating...";
    });

    // 1. Get Current Location (Mocking 'home' if permissions fail for demo)
    Position? pos = await LocationService.getCurrentLocation();
    
    // For demo stability, we'll use the 'home' node coords if generic location fails or is far away
    // In real app, we use 'pos'.
    
    setState(() => _status = "Calculating Route...");

    // 2. Find Route
    final route = await _repository.findRoute(
      startId: 'home', 
      endId: 'dest', 
      prioritizeSafety: _useSafeMode
    );

    setState(() {
      _route = route;
      _calculating = false;
      _status = "Route Found (Risk: ${((1.0 - route.safetyRating)*100).toInt()}%)";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Guardian Secure Route")),
      body: Stack(
        children: [
          // 1. Map Layer
          _buildMap(),

          // 2. UI Overlay Controls
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Card(
              color: Colors.black87,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Prioritize Safety", style: TextStyle(color: Colors.white)),
                        Switch(
                          value: _useSafeMode,
                          onChanged: (val) {
                            setState(() => _useSafeMode = val);
                            _calculateRoute();
                          },
                          activeColor: Colors.green,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(_status, style: const TextStyle(color: Colors.cyanAccent)),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _calculateRoute,
                        icon: const Icon(Icons.shield),
                        label: const Text("Calculate Safe Path"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          if (_calculating)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _buildMap() {
    // 1. Prepare Points (Locations)
    List<LatLng> mapPoints = [];
    
    if (_route != null) {
      mapPoints = _route!.nodes.map((n) => LatLng(n.lat, n.lng)).toList();
    } else {
      mapPoints = [_initialCenter];
    }

    // 2. Prepare Route (Path)
    List<RoutePipe> mapRoutes = [];
    if (_route != null && mapPoints.length > 1) {
      mapRoutes.add(
        RoutePipe(
          points: mapPoints,
          color: _useSafeMode ? Colors.cyanAccent : Colors.orange,
          strokeWidth: 5,
        ),
      );
    }

    return Mapcn(
      initialCenter: _initialCenter, // India - New Delhi
      initialZoom: 14.0,
      
      // Marker Configuration (Pulsing Effect for Visibility)
      markerConfig: MarkerConfig(
        style: MarkerStyle.pulse, 
        coreRadius: 8,
        pulseRadius: 40,
        // Using accent color for the pulse if default doesn't match
        color: Colors.cyanAccent, 
      ),
      
      // Points where markers should be placed
      points: mapPoints,
      
      // Route Lines
      routes: mapRoutes,
    );
  }
}
