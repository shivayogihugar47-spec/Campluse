import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteService {
  /// Fetches a route between two points using the Open Source Routing Machine (OSRM) API.
  static Future<List<LatLng>> getRoute(LatLng start, LatLng end) async {
    final url = 'http://router.project-osrm.org/route/v1/driving/'
        '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?geometries=geojson&overview=full';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final geometry = data['routes'][0]['geometry'];
          final coordinates = geometry['coordinates'] as List;

          return coordinates.map((coord) {
            // OSRM returns [longitude, latitude]
            return LatLng(coord[1].toDouble(), coord[0].toDouble());
          }).toList();
        }
      } else {
        print('OSRM Routing error: ${response.statusCode}');
      }
    } catch (e) {
      print('Exception while fetching route: $e');
    }
    
    // Fallback to straight line if API fails
    return [start, end];
  }
}
