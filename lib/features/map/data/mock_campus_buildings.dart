import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../domain/campus_building.dart';

final List<CampusBuilding> gitBuildingsOverlay = [
  CampusBuilding(
    id: 'main_block',
    name: 'Main Block',
    type: BuildingType.academic,
    position: LatLng(15.8152586, 74.4872309),
    icon: LucideIcons.building,
    color: Colors.blueAccent,
  ),
  CampusBuilding(
    id: 'it_block',
    name: 'IT Block',
    type: BuildingType.academic,
    position: LatLng(15.8147054, 74.4882276),
    icon: LucideIcons.laptop,
    color: Colors.orangeAccent,
  ),
  CampusBuilding(
    id: 'ganpati_mandir',
    name: 'Ganpati Mandir',
    type: BuildingType.religious,
    position: LatLng(15.8145440, 74.4870627),
    icon: LucideIcons.tent,
    color: Colors.redAccent,
  ),
  CampusBuilding(
    id: 'karnataka_bank',
    name: 'Karnataka Bank',
    type: BuildingType.facility,
    position: LatLng(15.8144762, 74.4882686),
    icon: LucideIcons.landmark,
    color: Colors.green,
  ),
  CampusBuilding(
    id: 'sports_field',
    name: 'Sports Field',
    type: BuildingType.sports,
    position: LatLng(15.8150000, 74.4862000),
    icon: LucideIcons.activity,
    color: Colors.greenAccent,
  ),
  CampusBuilding(
    id: 'mechanical_block',
    name: 'Mechanical Block',
    type: BuildingType.academic,
    position: LatLng(15.8158923, 74.4870541),
    icon: LucideIcons.settings,
    color: Colors.brown,
  ),
  CampusBuilding(
    id: 'hostels',
    name: 'Student Hostels',
    type: BuildingType.residential,
    position: LatLng(15.8164000, 74.4880000),
    icon: LucideIcons.home,
    color: Colors.teal,
  ),
  CampusBuilding(
    id: 'library',
    name: 'Library',
    type: BuildingType.library,
    position: LatLng(15.8148000, 74.4880000), // In front of IT Block
    icon: LucideIcons.bookOpen,
    color: Colors.purpleAccent,
  ),
];
