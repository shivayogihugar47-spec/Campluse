import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/mock_campus_buildings.dart';

class CampusMapScreen extends StatefulWidget {
  const CampusMapScreen({super.key});

  @override
  State<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends State<CampusMapScreen> {
  final MapController _mapController = MapController();

  final List<List<LatLng>> _maskHole = [
    [LatLng(-90, -180), LatLng(90, -180), LatLng(90, 180), LatLng(-90, 180)],
    [
      LatLng(15.8164926, 74.4886698),
      LatLng(15.8164703, 74.4887306),
      LatLng(15.8163016, 74.4892520),
      LatLng(15.8154166, 74.4891913),
      LatLng(15.8151120, 74.4891581),
      LatLng(15.8151249, 74.4886886),
      LatLng(15.8145436, 74.4887199),
      LatLng(15.8145205, 74.4882900),
      LatLng(15.8145048, 74.4881310),
      LatLng(15.8145118, 74.4880339),
      LatLng(15.8145955, 74.4879261),
      LatLng(15.8145571, 74.4878706),
      LatLng(15.8145158, 74.4877822),
      LatLng(15.8144693, 74.4878063),
      LatLng(15.8142964, 74.4868326),
      LatLng(15.8138913, 74.4868863),
      LatLng(15.8138809, 74.4857490),
      LatLng(15.8158177, 74.4856972),
      LatLng(15.8160797, 74.4875085),
      LatLng(15.8161442, 74.4883024),
      LatLng(15.8165416, 74.4883937),
      LatLng(15.8164926, 74.4886698),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(15.8152, 74.4875),
              initialZoom: 16.5,
              maxZoom: 19,
              minZoom: 14.5,
              cameraConstraint: CameraConstraint.contain(
                bounds: LatLngBounds(LatLng(15.8120, 74.4840), LatLng(15.8180, 74.4910)),
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.campulse.app',
              ),
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: _maskHole[0],
                    holePointsList: [_maskHole[1]],
                    color: Colors.white.withOpacity(0.5),
                    borderColor: Colors.blueAccent.withOpacity(0.2),
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  // Original pin for center
                  Marker(
                    point: LatLng(15.8152, 74.4875),
                    width: 40,
                    height: 40,
                    child: const Icon(LucideIcons.mapPin, color: Colors.blueAccent, size: 30),
                  ),
                  // Custom Buildings
                  ...gitBuildingsOverlay.map((building) => Marker(
                    point: building.position,
                    width: 80,
                    height: 80,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: building.color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                            ],
                          ),
                          child: Icon(building.icon, color: Colors.white, size: 16),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            building.name,
                            style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.black87),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ],
          ),
          _buildFloatingControls(),
        ],
      ),
    );
  }

  Widget _buildFloatingControls() {
    return Positioned(
      right: 20,
      bottom: 40,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          children: [
            _ControlButton(icon: LucideIcons.plus, onTap: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1)),
            const Divider(height: 1, indent: 8, endIndent: 8),
            _ControlButton(icon: LucideIcons.minus, onTap: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1)),
            const Divider(height: 1, indent: 8, endIndent: 8),
            _ControlButton(icon: LucideIcons.target, onTap: () => _mapController.move(LatLng(15.8152, 74.4875), 16.5)),
          ],
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 50,
          height: 50,
          alignment: Alignment.center,
          child: Icon(icon, color: const Color(0xFF475569), size: 22),
        ),
      ),
    );
  }
}
