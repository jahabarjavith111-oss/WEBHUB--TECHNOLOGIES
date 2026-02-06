import 'package:flutter/material.dart';
import 'package:guardian_mesh/features/route/data/route_repository.dart';
import 'package:guardian_mesh/features/route/domain/route_entity.dart';

class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key});

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

import 'package:guardian_mesh/core/services/location_service.dart';
import 'package:geolocator/geolocator.dart';

class _RouteScreenState extends State<RouteScreen> {
  final RouteRepository _repository = RouteRepository();
  RoutePath? _route;
  bool _calculating = false;
  bool _useSafeMode = true;
  String _status = "Ready";

  Future<void> _calculateRoute() async {
    setState(() {
      _calculating = true;
      _status = "Locating...";
    });

    // 1. Get Current Location
    Position? pos = await LocationService.getCurrentLocation();
    
    if (pos == null) {
      setState(() {
        _calculating = false;
        _status = "Location Permission Denied";
      });
      return;
    }

    setState(() => _status = "Calculating Route...");

    // 2. Find Route (Mocking startId as 'home' for graph demo, but conceptually we'd use pos)
    // In a real app, we'd find the nearest graph node to (pos.latitude, pos.longitude)
    final route = await _repository.findRoute(
      startId: 'home', // Fallback for graph demo since our nodes are (0,0) to (2,2)
      endId: 'dest', 
      prioritizeSafety: _useSafeMode
    );

    setState(() {
      _route = route;
      _calculating = false;
      _status = "Route Found (from ${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)})";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Guardian Secure Route")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                const Text("Prioritize Safety"),
                Switch(
                  value: _useSafeMode,
                  onChanged: (val) {
                    setState(() => _useSafeMode = val);
                    _calculateRoute();
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(_status, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _calculateRoute,
              icon: const Icon(Icons.map),
              label: const Text("Calculate Route (Current -> Dest)"),
            ),
            const SizedBox(height: 20),
            if (_calculating) const CircularProgressIndicator(),
            if (_route != null && !_calculating)
              Expanded(
                child: ListView.builder(
                  itemCount: _route!.nodes.length,
                  itemBuilder: (context, index) {
                    final node = _route!.nodes[index];
                    return ListTile(
                      leading: Icon(
                        node.isSafeZone ? Icons.local_police : Icons.location_on,
                        color: node.safetyScore < 0.3 ? Colors.red : Colors.green,
                      ),
                      title: Text("Node ${node.id}"),
                      subtitle: Text("Safety Score: ${(node.safetyScore * 100).toInt()}%"),
                      trailing: index == 0 ? const Text("START") : 
                               index == _route!.nodes.length - 1 ? const Text("END") : null,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
