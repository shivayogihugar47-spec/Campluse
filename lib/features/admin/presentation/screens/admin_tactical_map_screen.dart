import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'dart:ui';

import '../../../../core/theme/app_colors.dart';
import '../../../sos/presentation/providers/sos_providers.dart';
import '../../../sos/domain/entities/sos_incident.dart';

// ── MOCK SECURITY GUARDS DATA ──────────────────────────────────────────────
final mockRespondersProvider = Provider<List<Map<String, dynamic>>>((ref) => [
  {'id': 'G1', 'name': 'Officer Vikram', 'location': LatLng(15.8155, 74.4875), 'status': 'Available'},
  {'id': 'G2', 'name': 'Officer Anita', 'location': LatLng(15.8145, 74.4885), 'status': 'Patrolling'},
  {'id': 'G3', 'name': 'Officer Rahul', 'location': LatLng(15.8160, 74.4865), 'status': 'Available'},
]);

class AdminTacticalMapScreen extends ConsumerStatefulWidget {
  const AdminTacticalMapScreen({super.key});

  @override
  ConsumerState<AdminTacticalMapScreen> createState() => _AdminTacticalMapScreenState();
}

class _AdminTacticalMapScreenState extends ConsumerState<AdminTacticalMapScreen> {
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
    final activeIncidents = ref.watch(allActiveIncidentsProvider);
    final responders = ref.watch(mockRespondersProvider);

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

              // ── RESPONDER LAYER (Security Guards) ─────────────────────────
              MarkerLayer(
                markers: responders.map((guard) {
                  return Marker(
                    point: guard['location'],
                    width: 40,
                    height: 40,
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
          _buildIncidentFeed(activeIncidents.value ?? []),
        ],
      ),
    );
  }

  Widget _buildIncidentFeed(List<SosIncident> incidents) {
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
                color: const Color(0xFF0F172A).withOpacity(0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isAssigned ? Colors.green.withOpacity(0.4) : Colors.redAccent.withOpacity(0.4)),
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
                        // Dispatch nearest guard (G1 = Officer Vikram)
                        await ref.read(sosRepositoryProvider).assignResponder(inc.incidentId, 'G1');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: const Size(0, 28),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('DISPATCH', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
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
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.shieldCheck, color: Colors.blueAccent, size: 18),
                SizedBox(width: 10),
                Text(
                  'KLS GIT TACTICAL COMMAND',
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
                  color: pulseColor.withOpacity(1 - _controller.value),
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
                    boxShadow: [BoxShadow(color: pulseColor.withOpacity(0.5), blurRadius: 8)],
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
                    color: const Color(0xFF0F172A).withOpacity(0.85),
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
                    color: pulseColor.withOpacity(0.85),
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
