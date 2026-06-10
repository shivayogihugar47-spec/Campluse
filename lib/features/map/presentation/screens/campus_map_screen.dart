import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:ui';

import 'package:campulse/features/map/data/mock_campus_buildings.dart';
import 'package:campulse/features/map/domain/campus_building.dart';
import 'package:campulse/features/sos/presentation/providers/sos_providers.dart';
import 'package:campulse/features/sos/presentation/providers/safety_state_manager.dart';
import 'package:campulse/features/auth/presentation/providers/auth_provider.dart';
import 'dart:async';
import 'package:campulse/features/sos/data/services/native_bridge_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ── LIVE STUDENT GPS STREAM PROVIDER ────────────────────────────────────────
final studentLiveLocationProvider = StreamProvider.autoDispose<LatLng>((ref) {
  final safetyState = ref.watch(safetyStateManagerProvider);
  if (safetyState.simulateLocationDropActive) {
    return Stream.value(const LatLng(15.8122, 74.4842));
  }

  final locationService = ref.watch(locationServiceProvider);
  return locationService.watchLocation().map((loc) {
    double lat = loc.latitude;
    double lng = loc.longitude;
    
    // Guard against NaN values which can happen on web if location is unavailable
    if (lat.isNaN || lng.isNaN) {
      lat = 15.8536;
      lng = 74.5106;
    }
    
    // If testing from outside Belagavi city zone, snap to Belagavi city center for exhibition
    if (lat < 15.70 || lat > 16.00 || lng < 74.30 || lng > 74.75) {
      lat = 15.8536;
      lng = 74.5106;
    }
    return LatLng(lat, lng);
  });
});

class CampusMapScreen extends ConsumerStatefulWidget {
  const CampusMapScreen({super.key});

  @override
  ConsumerState<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends ConsumerState<CampusMapScreen> {
  final MapController _mapController = MapController();
  LatLng _currentLocation = LatLng(15.8536, 74.5106);
  bool _hasReceivedInitialLocation = false;
  StreamSubscription? _fallSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initBackgroundShield();
    });
  }

  void _initBackgroundShield() {
    // 1. Hardware Volume Button Trigger
    ref.read(nativeBridgeProvider).init();

    // 2. Natively Throttled Free-fall Sensor Trigger
    // Handled globally in SosController to ensure consistent behavior
  }

  @override
  void dispose() {
    _fallSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider);

    // Hardening: Use ref.listen instead of ref.watch for coordinate streams.
    // This stops high-frequency GPS telemetry from rebuilding the entire map engine every millisecond,
    // which was snapping the center back and locking out all user gestures.
    ref.listen<AsyncValue<LatLng>>(studentLiveLocationProvider, (previous, next) {
      next.whenData((loc) {
        final double distance = Geolocator.distanceBetween(
          _currentLocation.latitude,
          _currentLocation.longitude,
          loc.latitude,
          loc.longitude,
        );

        // WRITE TO FIREBASE FOR CROWD TRACKING (Live Crowd Monitoring Feature)
        if (user != null) {
          FirebaseFirestore.instance.collection('crowd_tracking').doc(user.uid).set({
            'uid': user.uid,
            'name': user.fullName,
            'role': 'student',
            'location': GeoPoint(loc.latitude, loc.longitude),
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }

        // Only update coordinate state if first time or student has physically moved > 3 meters (ignores static GPS jitter)
        if (!_hasReceivedInitialLocation || distance >= 3.0) {
          _hasReceivedInitialLocation = true;
          setState(() {
            _currentLocation = loc;
          });
        }
      });
    });

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      body: Stack(
        children: [
          // ── 1. OPENSTREETMAP CARTODB DARK TILE LAYER (BELAGAVI CITY) ──
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation,
              initialZoom: 18.0,
              maxZoom: 19,
              minZoom: 10,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all, // Hardening: Explicitly authorize all pan, pinch-zoom, and rotate gestures
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.campulse.belagavi.studentmap',
                maxZoom: 19,
              ),

              // Campus Buildings Overlay & Live Student GPS Pin
              MarkerLayer(
                markers: [
                  // Live Student GPS Pin
                  Marker(
                    point: _currentLocation, width: 120, height: 120,
                    child: _LiveStudentGpsBeacon(name: user?.fullName ?? 'Student'),
                  ),
                ],
              ),
            ],
          ),

          // ── 2. TOP GLASSMORPHIC HUD HEADER ──
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 20, right: 20,
            child: _buildTopHudHeader(user?.fullName ?? 'Student', user?.usn ?? 'GIT01'),
          ),

          // ── 4. FLOATING MAP CONTROLS ──
          Positioned(
            right: 20, bottom: 40,
            child: _buildFloatingControls(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHudHeader(String studentName, String usn) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.only(left: 12, right: 20, top: 14, bottom: 14), // Hardening: Adjust left padding for back button alignment
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
          ),
          child: Row(
            children: [
              // Hardening: Inline back button that cannot be overlapped by Stack parents
              IconButton(
                icon: const Icon(LucideIcons.arrowLeft, color: Colors.white, size: 20),
                onPressed: () => Navigator.pop(context),
                tooltip: 'Back to Dashboard',
              ),
              const SizedBox(width: 8),

              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle))
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fadeOut(duration: const Duration(milliseconds: 600)),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BELAGAVI LIVE CITY MAP',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.5),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$studentName ($usn) • OpenStreetMap • Live GPS Active',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontWeight: FontWeight.w600, fontSize: 11),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.green, width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.green.withValues(alpha: 0.3), blurRadius: 8)],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.satellite, color: Colors.green, size: 16),
                      const SizedBox(width: 8),
                      Flexible(child: Text('LIVE GPS ENABLED & TRACKING', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 0.5), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingControls() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: const Icon(LucideIcons.plus, color: Colors.white), onPressed: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1)),
              Container(height: 1, width: 32, color: Colors.white.withValues(alpha: 0.15)),
              IconButton(icon: const Icon(LucideIcons.minus, color: Colors.white), onPressed: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1)),
              Container(height: 1, width: 32, color: Colors.white.withValues(alpha: 0.15)),
              IconButton(
                icon: const Icon(LucideIcons.rotateCw, color: Colors.white),
                onPressed: () => _mapController.rotate((_mapController.camera.rotation + 90) % 360),
                tooltip: 'Rotate Map 90°',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendRow({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _BuildingMarker extends StatelessWidget {
  final CampusBuilding building;
  const _BuildingMarker({required this.building});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: building.color, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 8)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(building.icon, color: building.color, size: 12),
              const SizedBox(width: 6),
              Flexible(child: Text(building.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 9), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Container(width: 2, height: 10, color: building.color),
        Container(
          width: 10, height: 10,
          decoration: BoxDecoration(color: building.color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
        ),
      ],
    );
  }
}

class _LiveStudentGpsBeacon extends StatefulWidget {
  final String name;
  const _LiveStudentGpsBeacon({required this.name});

  @override
  State<_LiveStudentGpsBeacon> createState() => _LiveStudentGpsBeaconState();
}

class _LiveStudentGpsBeaconState extends State<_LiveStudentGpsBeacon> with SingleTickerProviderStateMixin {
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
    final String initials = widget.name.trim().split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 120 * _controller.value, height: 120 * _controller.value,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.blueAccent.withValues(alpha: 1 - _controller.value), width: 3)),
            ),
            Container(
              width: 70 * _controller.value, height: 70 * _controller.value,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.blueAccent.withValues(alpha: 1 - _controller.value), width: 2)),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.blueAccent, width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 8)],
                  ),
                  child: const Text('MY LIVE GPS', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 10)),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.blueAccent, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: [BoxShadow(color: Colors.blueAccent.withValues(alpha: 0.6), blurRadius: 12)],
                  ),
                  child: Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13))),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

extension _DevSimulationHudExtension on _CampusMapScreenState {
  Widget _buildDevSimulationControls() {
    final safetyState = ref.watch(safetyStateManagerProvider);
    final notifier = ref.read(safetyStateManagerProvider.notifier);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.shieldAlert, color: Colors.orangeAccent, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    "DEV SIMULATION TOOLKIT",
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w900, fontSize: 9, letterSpacing: 0.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Simulate Offline Mode
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: safetyState.isOffline ? Colors.redAccent.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.1),
                      foregroundColor: safetyState.isOffline ? Colors.redAccent : Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      elevation: 0,
                    ),
                    icon: Icon(LucideIcons.wifiOff, size: 10, color: safetyState.isOffline ? Colors.redAccent : Colors.white70),
                    label: const Text("Sim Offline", style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800)),
                    onPressed: () {
                      notifier.simulateOfflineMode();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Simulated offline cell network drop successfully!")),
                      );
                    },
                  ),
                  const SizedBox(width: 8),

                  // Simulate Location Drop
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: safetyState.simulateLocationDropActive ? Colors.purpleAccent.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.1),
                      foregroundColor: safetyState.simulateLocationDropActive ? Colors.purpleAccent : Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      elevation: 0,
                    ),
                    icon: Icon(LucideIcons.mapPin, size: 10, color: safetyState.simulateLocationDropActive ? Colors.purpleAccent : Colors.white70),
                    label: Text(
                      safetyState.simulateLocationDropActive ? "Live GPS" : "Sim GPS Drop",
                      style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800),
                    ),
                    onPressed: () {
                      notifier.simulateLocationDrop(!safetyState.simulateLocationDropActive);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(safetyState.simulateLocationDropActive ? "Resumed standard live student telemetry feed." : "GPS dead-zone drop simulation triggered.")),
                      );
                    },
                  ),
                  const SizedBox(width: 8),

                  // Simulate SOS Trigger
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber[700]!.withValues(alpha: 0.2),
                      foregroundColor: Colors.amberAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      elevation: 0,
                    ),
                    icon: const Icon(LucideIcons.flame, size: 10, color: Colors.amberAccent),
                    label: const Text("Sim SOS", style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800)),
                    onPressed: () {
                      notifier.simulateSOSTrigger();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Simulated Student SOS Alert active state!")),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: const Duration(milliseconds: 400)).slideY(begin: 0.1);
  }
}
