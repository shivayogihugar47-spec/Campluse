import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum BuildingType { academic, residential, library, sports, religious, facility, admin }

class CampusBuilding {
  final String id;
  final String name;
  final BuildingType type;
  final LatLng position;
  final IconData icon;
  final Color color;

  const CampusBuilding({
    required this.id,
    required this.name,
    required this.type,
    required this.position,
    required this.icon,
    required this.color,
  });
}
