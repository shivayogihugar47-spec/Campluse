import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_animate/flutter_animate.dart';

// ─── Heatmap Zone definition ──────────────────────────────────────────────────
class HeatmapZone {
  final LatLng center;
  final double radius; // in meters
  final Color color;
  final double opacity;

  const HeatmapZone({
    required this.center,
    required this.radius,
    required this.color,
    required this.opacity,
  });
}

// Predefined Belagavi City density zones (circles)
const List<HeatmapZone> _heatmapZones = [
  HeatmapZone(
    center: LatLng(15.8497, 74.5003),
    radius: 500,
    color: Colors.redAccent,
    opacity: 0.35,
  ),
  HeatmapZone(
    center: LatLng(15.8510, 74.4975),
    radius: 600,
    color: Colors.orangeAccent,
    opacity: 0.32,
  ),
  HeatmapZone(
    center: LatLng(15.8480, 74.5030),
    radius: 700,
    color: Colors.yellowAccent,
    opacity: 0.25,
  ),
  HeatmapZone(
    center: LatLng(15.8540, 74.5120),
    radius: 650,
    color: Colors.orangeAccent,
    opacity: 0.28,
  ),
  HeatmapZone(
    center: LatLng(15.8430, 74.4980),
    radius: 550,
    color: Colors.redAccent,
    opacity: 0.25,
  ),
  HeatmapZone(
    center: LatLng(15.8460, 74.5055),
    radius: 480,
    color: Colors.deepOrangeAccent,
    opacity: 0.22,
  ),
  HeatmapZone(
    center: LatLng(15.8503, 74.5010),
    radius: 300,
    color: Colors.redAccent,
    opacity: 0.38,
  ),
];

class CrowdHeatmapScreen extends ConsumerStatefulWidget {
  const CrowdHeatmapScreen({super.key});

  @override
  ConsumerState<CrowdHeatmapScreen> createState() => _CrowdHeatmapScreenState();
}

class _CrowdHeatmapScreenState extends ConsumerState<CrowdHeatmapScreen> {
  final MapController _mapController = MapController();

  // Helper method to check if user location is under any of our heatmap zones
  bool _isUserUnderHeatmapZones(LatLng userLoc) {
    for (final zone in _heatmapZones) {
      final distance = Geolocator.distanceBetween(
        userLoc.latitude,
        userLoc.longitude,
        zone.center.latitude,
        zone.center.longitude,
      );
      if (distance <= zone.radius) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Row(
          children: [
            Icon(LucideIcons.flame, color: Colors.redAccent, size: 20),
            SizedBox(width: 8),
            Text('Live Crowd Heatmap', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('crowd_tracking').snapshots(),
        builder: (context, snapshot) {
          // ── Create static heatmap density circles ──
          final staticCircles = _heatmapZones.map((zone) {
            return CircleMarker(
              point: zone.center,
              color: zone.color.withOpacity(zone.opacity),
              borderStrokeWidth: 1.5,
              borderColor: zone.color,
              useRadiusInMeter: true,
              radius: zone.radius,
            );
          }).toList();

          // ── Process and filter live users ──
          final List<Marker> crowdUserMarkers = [];

          if (snapshot.hasData && snapshot.data != null) {
            for (final doc in snapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              final loc = data['location'] as GeoPoint?;
              final name = data['name'] as String? ?? 'User';
              if (loc != null) {
                final userLoc = LatLng(loc.latitude, loc.longitude);
                
                // Only show this registered user if they come under one of the red/orange/yellow heatmap circles!
                if (_isUserUnderHeatmapZones(userLoc)) {
                  crowdUserMarkers.add(
                    Marker(
                      point: userLoc,
                      width: 30,
                      height: 30,
                      child: _CrowdUserDot(name: name),
                    ),
                  );
                }
              }
            }
          }

          return FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              // St. Mary's High School, Belagavi as center
              initialCenter: LatLng(15.8497, 74.5003),
              initialZoom: 14.5,
              maxZoom: 20,
              minZoom: 12.0,
              interactionOptions: InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              // Tile Layer
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.campulse.git.heatmap',
                maxZoom: 20,
              ),

              // Heatmap zones layer
              CircleLayer(circles: staticCircles),

              // Small-small registered users overlay
              MarkerLayer(markers: crowdUserMarkers),

              // Landmark Pin (St. Mary's School)
              MarkerLayer(
                markers: [
                  Marker(
                    point: const LatLng(15.8497, 74.5003),
                    width: 90,
                    height: 55,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withOpacity(0.9),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.redAccent, width: 1.5),
                          ),
                          child: const Text(
                            "St. Mary's",
                            style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, fontSize: 9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Icon(LucideIcons.school, color: Colors.redAccent, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

// Tiny pulsing dot representing registered users
class _CrowdUserDot extends StatelessWidget {
  final String name;
  const _CrowdUserDot({required this.name});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: name,
      child: Center(
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.redAccent,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.redAccent.withOpacity(0.8),
                blurRadius: 5,
                spreadRadius: 1.5,
              ),
            ],
          ),
        )
            .animate(onPlay: (controller) => controller.repeat(reverse: true))
            .scale(
              begin: const Offset(0.7, 0.7),
              end: const Offset(1.3, 1.3),
              duration: 1000.ms,
              curve: Curves.easeInOut,
            ),
      ),
    );
  }
}
