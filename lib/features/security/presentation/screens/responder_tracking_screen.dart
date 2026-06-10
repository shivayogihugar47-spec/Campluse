import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:campulse/core/theme/app_colors.dart';
import 'package:campulse/features/sos/presentation/providers/sos_providers.dart';
import 'package:campulse/features/auth/presentation/providers/auth_provider.dart';
import 'package:campulse/features/security/data/services/security_location_tracker.dart';
import 'package:campulse/features/security/presentation/screens/security_dashboard_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campulse/features/sos/domain/entities/sos_incident.dart';

final studentDataProvider = FutureProvider.family<Map<String, dynamic>?, String>((ref, uid) async {
  final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
  return doc.data();
});

class ResponderTrackingScreen extends ConsumerStatefulWidget {
  final String incidentId;
  const ResponderTrackingScreen({super.key, required this.incidentId});

  @override
  ConsumerState<ResponderTrackingScreen> createState() => _ResponderTrackingScreenState();
}

class _ResponderTrackingScreenState extends ConsumerState<ResponderTrackingScreen> {
  bool _hasNavigatedAway = false;

  @override
  void initState() {
    super.initState();
    // Activate duty and start incident tracking after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(currentAppUserProvider);
      if (user != null) {
        ref.read(onDutyProvider.notifier).toggle(true);
        ref.read(securityLocationTrackerProvider).startIncidentTracking(widget.incidentId);
        ref.read(sosRepositoryProvider).assignResponder(widget.incidentId, user.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final incidentsAsync = ref.watch(allActiveIncidentsProvider);

    // Safe listener: only runs while widget is still mounted
    ref.listen<AsyncValue<List<SosIncident>>>(allActiveIncidentsProvider, (previous, next) {
      if (!mounted || _hasNavigatedAway) return;
      final prevList = previous?.value ?? [];
      final nextList = next.value ?? [];

      final wasPresent = prevList.any((i) => i.incidentId == widget.incidentId);
      final isPresent = nextList.any((i) => i.incidentId == widget.incidentId);

      if (wasPresent && !isPresent) {
        _showSuccessPopupAndNavigate();
      }
    });

    // Live streams of locations
    final studentLocsAsync = ref.watch(studentLocationsByIdProvider(widget.incidentId));
    final responderLocsAsync = ref.watch(responderLocationByIdProvider(widget.incidentId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'TACTICAL TRACKING',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 14,
            letterSpacing: 1,
          ),
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: AppColors.textPrimary),
          onPressed: () {
            if (mounted) context.pop();
          },
        ),
      ),
      body: incidentsAsync.when(
        data: (incidents) {
          final incidentList =
              incidents.where((i) => i.incidentId == widget.incidentId).toList();

          if (incidentList.isEmpty) {
            return const Center(child: Text('Incident not found or resolved.'));
          }

          final incident = incidentList.first;

          final studentDataAsync = ref.watch(studentDataProvider(incident.studentId));
          final studentPhone = studentDataAsync.value?['emergencyContact'] ?? 'No phone';

          // Default fallback locations
          final fallbackLat = incident.location?.latitude ?? 15.8152;
          final fallbackLng = incident.location?.longitude ?? 74.4875;
          LatLng studentPos = LatLng(fallbackLat, fallbackLng);
          LatLng responderPos = LatLng(fallbackLat - 0.0015, fallbackLng - 0.0015);

          // Use real live student location if available
          studentLocsAsync.whenData((locs) {
            if (locs.isNotEmpty) {
              studentPos = LatLng(locs.first.latitude, locs.first.longitude);
            }
          });

          // Use real live responder location if available
          responderLocsAsync.whenData((locs) {
            if (locs.isNotEmpty) {
              responderPos = LatLng(locs.first.latitude, locs.first.longitude);
            }
          });

          // Calculate real live distance -> ETA
          final distance = const Distance().as(
            LengthUnit.Meter,
            responderPos,
            studentPos,
          );

          final etaSeconds = (distance / 3.0).round();

          final routePointsQuery = '${responderPos.latitude},${responderPos.longitude}_${studentPos.latitude},${studentPos.longitude}';
          final routePointsAsync = ref.watch(routePointsProvider(routePointsQuery));
          final routePoints = routePointsAsync.value ?? [responderPos, studentPos];

          return Stack(
            children: [
              /// MAP
              FlutterMap(
                options: MapOptions(
                  initialCenter: studentPos,
                  initialZoom: 17.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    subdomains: const ['a', 'b', 'c'],
                    userAgentPackageName: 'com.campulse.app',
                  ),

                  /// ROUTE LINE
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: routePoints,
                        color: Colors.blueAccent,
                        strokeWidth: 5,
                        borderColor: Colors.blue.withValues(alpha: 0.3),
                        borderStrokeWidth: 3,
                      ),
                    ],
                  ),

                  /// STUDENT MARKER (PULSE)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: studentPos,
                        width: 70,
                        height: 70,
                        child: const _PulsingSOSMarker(),
                      ),
                    ],
                  ),

                  /// MOVING RESPONDER
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: responderPos,
                        width: 50,
                        height: 50,
                        child: const _ResponderMarker(),
                      ),
                    ],
                  ),
                ],
              ),

              /// STATUS BADGE
              Positioned(
                top: 20,
                left: 20,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: const Row(
                    children: [
                      Icon(LucideIcons.truck, color: Colors.white, size: 16),
                      SizedBox(width: 8),
                      Text(
                        "RESPONDER ON THE WAY",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              /// BOTTOM PANEL
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 20,
                        offset: Offset(0, -5),
                      )
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// HEADER
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                incident.studentName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                incident.emergencyType.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.sosRed,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),

                          /// ETA BOX
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.sosSuccess.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'ETA',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.sosSuccess,
                                  ),
                                ),
                                Text(
                                  '$etaSeconds sec',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.sosSuccess,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      /// BUTTONS
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                if (studentPhone != 'No phone') {
                                  final uri = Uri.parse('tel:$studentPhone');
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(uri);
                                  }
                                }
                              },
                              icon: const Icon(LucideIcons.phone),
                              label: const Text('CALL'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    AppColors.accent.withValues(alpha: 0.1),
                                foregroundColor: AppColors.accent,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                await ref
                                    .read(sosRepositoryProvider)
                                    .resolveIncident(widget.incidentId);
                                // The listener will handle the popup and navigation!
                              },
                              icon:
                                  const Icon(LucideIcons.checkCircle),
                              label: const Text('RESOLVE'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    AppColors.sosSuccess,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showSuccessPopupAndNavigate() {
    if (!mounted || _hasNavigatedAway) return;
    _hasNavigatedAway = true;

    // Stop tracking the incident
    ref.read(securityLocationTrackerProvider).stopIncidentTracking();

    // Capture the navigator before going async
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(LucideIcons.checkCircle, color: Colors.green),
            SizedBox(width: 10),
            Text('Well done officer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
          ],
        ),
        content: const Text('Incident resolved successfully. Returning to dashboard...', style: TextStyle(color: Colors.white70, fontSize: 14)),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      // Use the captured navigator so we don't depend on context being active
      if (navigator.canPop()) navigator.pop(); // Close dialog
      if (navigator.canPop()) navigator.pop(); // Go back to dashboard
    });
  }
}

//// 🔴 PULSING MARKER — properly disposes its AnimationController
class _PulsingSOSMarker extends StatefulWidget {
  const _PulsingSOSMarker();

  @override
  State<_PulsingSOSMarker> createState() => _PulsingSOSMarkerState();
}

class _PulsingSOSMarkerState extends State<_PulsingSOSMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose(); // ← critical: must dispose before super.dispose()
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: 1.4).animate(_controller),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.sosRed.withValues(alpha: 0.3),
          shape: BoxShape.circle,
        ),
        child: const Center(
          child: Icon(Icons.warning, color: Colors.white),
        ),
      ),
    );
  }
}

//// 🔵 RESPONDER MARKER
class _ResponderMarker extends StatelessWidget {
  const _ResponderMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.blueAccent,
        shape: BoxShape.circle,
      ),
      child: const Center(
        child: Icon(LucideIcons.shield, color: Colors.white, size: 20),
      ),
    );
  }
}