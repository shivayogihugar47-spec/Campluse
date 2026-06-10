import 'package:latlong2/latlong.dart';

class MapSearchResult {
  final String name;
  final String description;
  final LatLng position;

  MapSearchResult({
    required this.name,
    required this.description,
    required this.position,
  });
}
