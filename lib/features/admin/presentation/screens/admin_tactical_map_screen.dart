import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:ui';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../sos/presentation/providers/sos_providers.dart';
import '../../../sos/domain/entities/sos_incident.dart';

class AdminTacticalMapScreen extends ConsumerStatefulWidget {
  const AdminTacticalMapScreen({super.key});

  @override
  ConsumerState<AdminTacticalMapScreen> createState() => _AdminTacticalMapScreenState();
}

class _AdminHeatmapZone {
  final LatLng center;
  final double radius;
  const _AdminHeatmapZone(this.center, this.radius);
}

class _AdminTacticalMapScreenState extends ConsumerState<AdminTacticalMapScreen> {
  final MapController _mapController = MapController();

  static const _heatmapZones = [
    _AdminHeatmapZone(LatLng(15.8497, 74.5003), 500),
    _AdminHeatmapZone(LatLng(15.8510, 74.4975), 600),
    _AdminHeatmapZone(LatLng(15.8480, 74.5030), 700),
    _AdminHeatmapZone(LatLng(15.8540, 74.5120), 650),
    _AdminHeatmapZone(LatLng(15.8430, 74.4980), 550),
    _AdminHeatmapZone(LatLng(15.8460, 74.5055), 480),
    _AdminHeatmapZone(LatLng(15.8503, 74.5010), 300),
  ];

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

  String _findNearestResponderId(SosIncident incident, List<Map<String, dynamic>> responders) {
    if (responders.isEmpty) return 'G1'; // Fallback
    final studentLat = incident.location?.latitude ?? 15.8152;
    final studentLng = incident.location?.longitude ?? 74.4875;
    
    double minDistance = double.infinity;
    String nearestId = responders.first['id'];

    for (var r in responders) {
      final LatLng rLoc = r['location'];
      final dist = const Distance().as(LengthUnit.Meter, LatLng(studentLat, studentLng), rLoc);
      if (dist < minDistance) {
        minDistance = dist;
        nearestId = r['id'];
      }
    }
    return nearestId;
  }

  @override
  Widget build(BuildContext context) {
    final activeIncidents = ref.watch(allActiveIncidentsProvider);
    final responders = ref.watch(realSecurityRespondersProvider).value ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(15.8536, 74.5106),
              initialZoom: 16.0,
              maxZoom: 19,
              minZoom: 13.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.campulse.belagavi.admin',
              ),

              // Live Heatmap Layer (Real-time Crowd Monitoring Feature)
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('crowd_tracking').snapshots(),
                builder: (context, snapshot) {
                  // ── Belagavi City Crowd Heatmap Fallback ──
                  final belagaviFallback = CircleLayer(
                    circles: [
                      // St. Mary's High School
                      CircleMarker(point: const LatLng(15.8497, 74.5003), color: Colors.redAccent.withValues(alpha: 0.35), borderStrokeWidth: 2, borderColor: Colors.redAccent, useRadiusInMeter: true, radius: 500),
                      // Camp Road area
                      CircleMarker(point: const LatLng(15.8510, 74.4975), color: Colors.orangeAccent.withValues(alpha: 0.32), borderStrokeWidth: 1.5, borderColor: Colors.orangeAccent, useRadiusInMeter: true, radius: 600),
                      // Belagavi City Center
                      CircleMarker(point: const LatLng(15.8480, 74.5030), color: Colors.yellowAccent.withValues(alpha: 0.25), borderStrokeWidth: 1.5, borderColor: Colors.yellowAccent, useRadiusInMeter: true, radius: 700),
                      // Tilakwadi / Nehru Nagar
                      CircleMarker(point: const LatLng(15.8540, 74.5120), color: Colors.orangeAccent.withValues(alpha: 0.28), borderStrokeWidth: 1.5, borderColor: Colors.orangeAccent, useRadiusInMeter: true, radius: 650),
                      // Shahapur locality
                      CircleMarker(point: const LatLng(15.8430, 74.4980), color: Colors.redAccent.withValues(alpha: 0.25), borderStrokeWidth: 1.5, borderColor: Colors.redAccent, useRadiusInMeter: true, radius: 550),
                      // Belgaum Fort area
                      CircleMarker(point: const LatLng(15.8460, 74.5055), color: Colors.deepOrangeAccent.withValues(alpha: 0.22), borderStrokeWidth: 1.5, borderColor: Colors.deepOrangeAccent, useRadiusInMeter: true, radius: 480),
                      // Near St. Mary's School entrance
                      CircleMarker(point: const LatLng(15.8503, 74.5010), color: Colors.redAccent.withValues(alpha: 0.38), borderStrokeWidth: 2, borderColor: Colors.redAccent, useRadiusInMeter: true, radius: 300),
                    ],
                  );

                  if (!snapshot.hasData || snapshot.hasError) return belagaviFallback;
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) return belagaviFallback;

                  final List<CircleMarker> liveCircles = [];
                  final List<Marker> liveUserDots = [];

                  for (final doc in docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final loc = data['location'] as GeoPoint?;
                    final name = data['name'] as String? ?? 'User';
                    if (loc == null) continue;

                    final userLoc = LatLng(loc.latitude, loc.longitude);
                    
                    // 1. Add density circle
                    liveCircles.add(
                      CircleMarker(
                        point: userLoc,
                        color: Colors.redAccent.withValues(alpha: 0.35),
                        borderStrokeWidth: 2,
                        borderColor: Colors.redAccent,
                        useRadiusInMeter: true,
                        radius: 400,
                      ),
                    );

                    // 2. Add pulsing dot if under one of the heatmap zones
                    if (_isUserUnderHeatmapZones(userLoc)) {
                      liveUserDots.add(
                        Marker(
                          point: userLoc,
                          width: 30,
                          height: 30,
                          child: _AdminCrowdUserDot(name: name),
                        ),
                      );
                    }
                  }
                  
                  return Stack(
                    children: [
                      CircleLayer(circles: [
                        ...belagaviFallback.circles,
                        ...liveCircles,
                      ]),
                      MarkerLayer(markers: liveUserDots),
                    ],
                  );
                },
              ),

              // ── FIXED PINS FOR DEMO (Admin & Security) ───────────────────
              MarkerLayer(
                markers: [
                  // Admin (Command Center) — near St. Mary's High School
                  Marker(
                    point: const LatLng(15.8536, 74.5106),
                    width: 60,
                    height: 60,
                    child: const _PulsatingMarker(color: Colors.indigoAccent, icon: LucideIcons.radio),
                  ),
                  // Security Guard 1 — near Camp Post Office
                  Marker(
                    point: const LatLng(15.8515, 74.5085),
                    width: 60,
                    height: 60,
                    child: const _PulsatingMarker(color: Colors.blueAccent, icon: LucideIcons.shield),
                  ),
                  // Security Guard 2 — near Methodist Church
                  Marker(
                    point: const LatLng(15.8550, 74.5125),
                    width: 60,
                    height: 60,
                    child: const _PulsatingMarker(color: Colors.blueAccent, icon: LucideIcons.shield),
                  ),
                ],
              ),

              // ── RESPONDER LAYER (Security Guards) ─────────────────────────
              MarkerLayer(
                markers: responders.map((guard) {
                  return Marker(
                    point: guard['location'],
                    width: 60,
                    height: 60,
                    child: _GuardMarker(name: guard['name']),
                  );
                }).toList(),
              ),

              // ── INCIDENT LAYER (Student Identity Markers) ─────────────────
              activeIncidents.when(
                data: (incidents) => MarkerLayer(
                  markers: incidents.map((incident) {
                    final lat = incident.location?.latitude ?? 0.0;
                    final lng = incident.location?.longitude ?? 0.0;
                    if (lat == 0.0 && lng == 0.0) return null;
                    return Marker(
                      point: LatLng(lat, lng),
                      width: 90,
                      height: 90,
                      child: _StudentDistressMarker(
                        name: incident.studentName,
                        type: incident.emergencyType,
                        isAssigned: incident.assignedResponderId != null,
                      ),
                    );
                  }).whereType<Marker>().toList(),
                ),
                loading: () => const MarkerLayer(markers: []),
                error: (_, __) => const MarkerLayer(markers: []),
              ),
            ],
          ),

          _buildCampusBadge(),
          _buildFloatingControls(),
          _buildIncidentFeed(activeIncidents.value ?? [], responders),
        ],
      ),
    );
  }

  Widget _buildIncidentFeed(List<SosIncident> incidents, List<Map<String, dynamic>> responders) {
    if (incidents.isEmpty) return const SizedBox.shrink();
    
    return Positioned(
      bottom: 24,
      left: 24,
      right: 80,
      child: SizedBox(
        height: 80,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: incidents.length,
          itemBuilder: (context, index) {
            final inc = incidents[index];
            final isAssigned = inc.assignedResponderId != null;
            return Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isAssigned ? Colors.green.withValues(alpha: 0.4) : Colors.redAccent.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.alertTriangle, color: isAssigned ? Colors.green : Colors.redAccent, size: 20),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(inc.emergencyType.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10)),
                      Text(inc.studentName, style: const TextStyle(color: Colors.white70, fontSize: 10)),
                      if (isAssigned)
                        Text('Officer En Route', style: TextStyle(color: Colors.green.shade300, fontSize: 9, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(width: 16),
                  if (!isAssigned)
                    ElevatedButton(
                      onPressed: () async {
                        // Dispatch nearest guard dynamically
                        final nearestId = _findNearestResponderId(inc, responders);
                        await ref.read(sosRepositoryProvider).assignResponder(inc.incidentId, nearestId);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: const Size(0, 28),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('DISPATCH CLOSEST', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
                    )
                  else
                    const Icon(LucideIcons.checkCircle, color: Colors.green, size: 20),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCampusBadge() {
    return Positioned(
      top: 40,
      left: 24,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.shieldCheck, color: Colors.blueAccent, size: 18),
                SizedBox(width: 10),
                Text(
                  'BELAGAVI TACTICAL COMMAND',
                  style: TextStyle(color: Color(0xFF1E293B), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
        ),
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
            BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 15, offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          children: [
            _ControlButton(icon: LucideIcons.plus, onTap: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1)),
            const Divider(height: 1, indent: 8, endIndent: 8),
            _ControlButton(icon: LucideIcons.minus, onTap: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1)),
            const Divider(height: 1, indent: 8, endIndent: 8),
            _ControlButton(icon: LucideIcons.target, onTap: () => _mapController.move(LatLng(15.8536, 74.5106), 16.0)),
          ],
        ),
      ),
    );
  }
}

class _GuardMarker extends StatelessWidget {
  final String name;
  const _GuardMarker({required this.name});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
          child: const Icon(LucideIcons.shield, color: Colors.white, size: 16),
        ),
        const SizedBox(height: 2),
        Text(name.split(' ')[1], style: const TextStyle(fontSize: 6, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
      ],
    );
  }
}

// ── STUDENT DISTRESS MARKER ──────────────────────────────────────────────────
class _StudentDistressMarker extends StatefulWidget {
  final String name;
  final String type;
  final bool isAssigned;
  const _StudentDistressMarker({required this.name, required this.type, required this.isAssigned});

  @override
  State<_StudentDistressMarker> createState() => _StudentDistressMarkerState();
}

class _StudentDistressMarkerState extends State<_StudentDistressMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color pulseColor = widget.isAssigned ? Colors.green : Colors.redAccent;
    final String initials = widget.name.trim().split(' ')
        .where((w) => w.isNotEmpty).take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    final String shortType = widget.type.length > 6 ? widget.type.substring(0, 6) : widget.type;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Pulsing outer ring
            Container(
              width: 90 * _controller.value,
              height: 90 * _controller.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: pulseColor.withValues(alpha: 1 - _controller.value),
                  width: 2,
                ),
              ),
            ),
            // Inner marker
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: pulseColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [BoxShadow(color: pulseColor.withValues(alpha: 0.5), blurRadius: 8)],
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.name.split(' ').first,
                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: pulseColor.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    shortType.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 6, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _PulsatingMarker extends StatefulWidget {
  final Color color;
  final IconData icon;
  const _PulsatingMarker({required this.color, required this.icon});

  @override
  State<_PulsatingMarker> createState() => _PulsatingMarkerState();
}

class _PulsatingMarkerState extends State<_PulsatingMarker> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 60 * _controller.value,
              height: 60 * _controller.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.color.withValues(alpha: 1 - _controller.value),
                  width: 2,
                ),
              ),
            ),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: widget.color.withValues(alpha: 0.5), blurRadius: 8)],
              ),
              child: Icon(widget.icon, color: Colors.white, size: 16),
            ),
          ],
        );
      },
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

// Tiny pulsing dot representing registered users in admin view
class _AdminCrowdUserDot extends StatelessWidget {
  final String name;
  const _AdminCrowdUserDot({required this.name});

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
