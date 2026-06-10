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
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campulse/features/sos/data/services/native_bridge_service.dart';
import 'package:campulse/features/map/data/services/route_service.dart';
import 'package:campulse/features/map/data/services/geocoding_service.dart';
import 'package:campulse/features/map/domain/map_search_result.dart';
import 'package:campulse/features/map/presentation/screens/campus_map_screen.dart' show studentLiveLocationProvider;

// NOTE: studentLiveLocationProvider is defined in campus_map_screen.dart and shared.

class SafeRouteScreen extends ConsumerStatefulWidget {
  const SafeRouteScreen({super.key});

  @override
  ConsumerState<SafeRouteScreen> createState() => _SafeRouteScreenState();
}

class _SafeRouteScreenState extends ConsumerState<SafeRouteScreen> {
  final MapController _mapController = MapController();
  LatLng _currentLocation = LatLng(15.8536, 74.5106);
  bool _hasReceivedInitialLocation = false;
  StreamSubscription? _fallSubscription;

  // Routing state
  MapSearchResult? _selectedDestination;
  List<LatLng> _currentRoute = [];
  bool _isFetchingRoute = false;

  // Navigation state (Google Maps-style live tracking)
  bool _isNavigating = false;
  Timer? _rerouteTimer;
  double _distanceToDestination = 0.0;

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
    _rerouteTimer?.cancel();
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
          // During active navigation, follow user on the map
          if (_isNavigating) {
            _mapController.move(loc, _mapController.camera.zoom);
            _updateDistanceToDestination();
          }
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
              initialZoom: 13.5,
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

              // Active Safe Route Layer
              if (_currentRoute.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _currentRoute,
                      strokeWidth: 6.0,
                      color: Colors.blueAccent.withValues(alpha: 0.8),
                    ),
                  ],
                ),

              // Live Student GPS Pin Marker Layer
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
            right: 20,
            bottom: _isNavigating ? 180 : (_selectedDestination != null ? 130 : 40),
            child: _buildFloatingControls(),
          ),

          // ── 5. ROUTING CONTROLS / SEARCH BAR ──
          if (!_isNavigating)
            Positioned(
              left: 20, right: 80, bottom: 40,
              child: GestureDetector(
                onTap: _showDestinationSelector,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.search, color: Colors.white.withValues(alpha: 0.6), size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedDestination?.name ?? "Where to?",
                          style: TextStyle(
                            color: _selectedDestination != null ? Colors.blueAccent : Colors.white.withValues(alpha: 0.6),
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_isFetchingRoute)
                        const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blueAccent))
                      else if (_selectedDestination != null)
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedDestination = null;
                              _currentRoute = [];
                            });
                          },
                          child: const Icon(LucideIcons.xCircle, color: Colors.white54, size: 20),
                        )
                    ],
                  ),
                ),
              ),
            ),

          // ── 6. START NAVIGATION BUTTON (shown after route is calculated) ──
          if (_selectedDestination != null && _currentRoute.isNotEmpty && !_isNavigating && !_isFetchingRoute)
            Positioned(
              left: 20, right: 20, bottom: 96,
              child: GestureDetector(
                onTap: _startNavigation,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1D4ED8), Color(0xFF2563EB)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.blueAccent.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 6))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.navigation, color: Colors.white, size: 22),
                      const SizedBox(width: 12),
                      const Text('Start Navigation', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.3),
              ),
            ),

          // ── 7. LIVE NAVIGATION PANEL (shown during active navigation) ──
          if (_isNavigating && _selectedDestination != null)
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 20)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(LucideIcons.navigation2, color: Colors.blueAccent, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Navigating to',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                              Text(
                                _selectedDestination!.name,
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(LucideIcons.mapPin, color: Colors.blueAccent, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    _distanceToDestination < 1000
                                      ? '${_distanceToDestination.toStringAsFixed(0)} m away'
                                      : '${(_distanceToDestination / 1000).toStringAsFixed(1)} km away',
                                    style: const TextStyle(color: Colors.blueAccent, fontSize: 13, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: _endNavigation,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.redAccent),
                            ),
                            child: const Text('End Trip', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800, fontSize: 14)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Live rerouting indicator
                    Row(
                      children: [
                        Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.greenAccent, shape: BoxShape.circle))
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .fadeOut(duration: 800.ms),
                        const SizedBox(width: 8),
                        Text('Live route tracking active', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ).animate().slideY(begin: 1.0, duration: 400.ms, curve: Curves.easeOut),
            ),
        ],
      ),
    );
  }

  void _onDestinationSelected(MapSearchResult destination) async {
    setState(() {
      _selectedDestination = destination;
      _isFetchingRoute = true;
      _isNavigating = false; // reset navigation if re-searching
      _rerouteTimer?.cancel();
    });

    final route = await RouteService.getRoute(_currentLocation, destination.position);

    if (mounted) {
      setState(() {
        _currentRoute = route;
        _isFetchingRoute = false;
      });
      _updateDistanceToDestination();

      // Zoom to show full route from user to destination
      final bounds = LatLngBounds.fromPoints([_currentLocation, destination.position]);
      _mapController.fitCamera(CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(80.0),
      ));
    }
  }

  void _startNavigation() async {
    if (_selectedDestination == null) return;
    setState(() => _isNavigating = true);

    // ── Google Maps-style: Zoom out briefly, then fly into user's live position ──
    // Step 1: Briefly pull back to show both user and destination
    _mapController.move(_currentLocation, 12.0);
    await Future.delayed(const Duration(milliseconds: 600));

    // Step 2: Fly into user's live location at street-level zoom
    if (mounted && _isNavigating) {
      _mapController.move(_currentLocation, 17.5);
    }

    // Step 3: Start live rerouting every 8 seconds, following user
    _rerouteTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      if (!mounted || !_isNavigating || _selectedDestination == null) return;
      final newRoute = await RouteService.getRoute(_currentLocation, _selectedDestination!.position);
      if (mounted) {
        setState(() => _currentRoute = newRoute);
        _updateDistanceToDestination();
        // Keep map centered on user while navigating
        _mapController.move(_currentLocation, _mapController.camera.zoom);

        // Check if arrived (within 30 meters)
        if (_distanceToDestination < 30) {
          _arriveAtDestination();
        }
      }
    });
  }


  void _endNavigation() {
    _rerouteTimer?.cancel();
    setState(() {
      _isNavigating = false;
      _selectedDestination = null;
      _currentRoute = [];
      _distanceToDestination = 0.0;
    });
  }

  void _updateDistanceToDestination() {
    if (_selectedDestination == null) return;
    final dist = Geolocator.distanceBetween(
      _currentLocation.latitude, _currentLocation.longitude,
      _selectedDestination!.position.latitude, _selectedDestination!.position.longitude,
    );
    setState(() => _distanceToDestination = dist);
  }

  void _arriveAtDestination() {
    _rerouteTimer?.cancel();
    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(LucideIcons.mapPin, color: Colors.greenAccent),
              SizedBox(width: 12),
              Text('Arrived!', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: Text(
            'You have arrived at ${_selectedDestination?.name ?? "your destination"}.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _endNavigation();
              },
              child: const Text('Done', style: TextStyle(color: Colors.blueAccent)),
            ),
          ],
        ),
      );
    }
  }

  void _showDestinationSelector() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _DestinationSearchSheet(
          onSelected: (result) {
            Navigator.pop(context);
            _onDestinationSelected(result);
          },
        );
      },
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
                      'SAFE ROUTE NAVIGATOR',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.5),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$studentName ($usn) • OpenStreetMap • Route Search Active',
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

extension _DevSimulationHudExtension on _SafeRouteScreenState {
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

// ================= GLOBAL SEARCH BOTTOM SHEET =================

class _DestinationSearchSheet extends StatefulWidget {
  final Function(MapSearchResult) onSelected;
  const _DestinationSearchSheet({required this.onSelected});

  @override
  State<_DestinationSearchSheet> createState() => _DestinationSearchSheetState();
}

class _DestinationSearchSheetState extends State<_DestinationSearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<MapSearchResult> _results = [];
  bool _isSearching = false;
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (query.trim().isEmpty) {
        setState(() {
          _results = [];
          _isSearching = false;
        });
        return;
      }

      setState(() => _isSearching = true);
      final results = await GeocodingService.searchPlaces(query);
      
      if (mounted) {
        setState(() {
          _results = results;
          _isSearching = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Determine bottom padding for keyboard
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Search any location (e.g. Taj Mahal)",
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                    prefixIcon: const Icon(LucideIcons.search, color: Colors.blueAccent),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: _onSearchChanged,
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(LucideIcons.x, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (_isSearching)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(color: Colors.blueAccent),
              ),
            )
          else if (_results.isEmpty && _searchController.text.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text(
                  "No results found",
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _results.length,
                separatorBuilder: (_, __) => Divider(color: Colors.white.withValues(alpha: 0.1)),
                itemBuilder: (context, index) {
                  final result = _results[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(LucideIcons.mapPin, color: Colors.blueAccent, size: 18),
                    ),
                    title: Text(result.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: result.description.isNotEmpty 
                      ? Text(
                          result.description, 
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
                          maxLines: 2, 
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                    onTap: () => widget.onSelected(result),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
