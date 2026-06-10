import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../../domain/map_search_result.dart';

class GeocodingService {
  /// Searches for places globally using OpenStreetMap Nominatim API.
  static Future<List<MapSearchResult>> searchPlaces(String query) async {
    if (query.trim().isEmpty) return [];

    final encodedQuery = Uri.encodeComponent(query);
    final url = 'https://nominatim.openstreetmap.org/search?q=$encodedQuery&format=json&addressdetails=1&limit=6';

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          // Nominatim requires a valid User-Agent
          'User-Agent': 'CampulseApp/1.0', 
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) {
          final lat = double.tryParse(json['lat'].toString()) ?? 0.0;
          final lon = double.tryParse(json['lon'].toString()) ?? 0.0;
          
          String title = json['name'] ?? '';
          if (title.isEmpty) {
             title = json['display_name'].split(',').first;
          }
          
          return MapSearchResult(
            name: title,
            description: json['display_name'] ?? '',
            position: LatLng(lat, lon),
          );
        }).toList();
      }
    } catch (e) {
      print('Exception while geocoding: $e');
    }
    
    return [];
  }
}
