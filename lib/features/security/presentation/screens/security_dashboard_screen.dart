import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:campulse/features/sos/presentation/providers/sos_providers.dart';
import 'package:campulse/features/sos/domain/entities/sos_incident.dart';
import 'package:campulse/core/theme/app_colors.dart';
import 'package:campulse/features/auth/presentation/providers/auth_provider.dart';

import 'package:campulse/features/security/data/services/security_location_tracker.dart';

class OnDutyNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle(bool val) => state = val;
}

final onDutyProvider = NotifierProvider<OnDutyNotifier, bool>(OnDutyNotifier.new);

class SecurityDashboardScreen extends ConsumerStatefulWidget {
  const SecurityDashboardScreen({super.key});

  @override
  ConsumerState<SecurityDashboardScreen> createState() => _SecurityDashboardScreenState();
}

class _SecurityDashboardScreenState extends ConsumerState<SecurityDashboardScreen> {
  // Track which incidents we've already auto-navigated to, to prevent re-fires
  final Set<String> _autoNavigatedIds = {};

  @override
  Widget build(BuildContext context) {
    // ── ACTIVATE BACKGROUND NOTIFICATION LISTENER ──
    ref.watch(adminEmergencyListenerProvider);

    // Instantiate/Watch location tracker so it reacts to duty toggle
    ref.watch(securityLocationTrackerProvider);

    final activeIncidentsAsync = ref.watch(allActiveIncidentsProvider);
    final user = ref.watch(currentAppUserProvider);

    // ── AUTO-ACCEPT & NAVIGATE ──
    ref.listen<AsyncValue<List<SosIncident>>>(allActiveIncidentsProvider, (previous, next) {
      if (!mounted) return;
      final nextList = next.value ?? [];

      if (user != null) {
        for (final inc in nextList) {
          if (inc.assignedResponderId == user.uid &&
              inc.status != SosState.resolved &&
              !_autoNavigatedIds.contains(inc.incidentId)) {
            _autoNavigatedIds.add(inc.incidentId);
            HapticFeedback.vibrate();
            debugPrint('[CAMPULSE] Auto-accepting incident: ${inc.incidentId}');
            context.push('/responder-tracking/${inc.incidentId}');
            break;
          }
        }
      }
    });

    // ── SECURITY SOS REAL-TIME ALERT LISTENER ──
    ref.listen<AsyncValue<List<SosIncident>>>(allActiveIncidentsProvider, (previous, next) {
      if (!mounted) return;
      final prevList = previous?.value ?? [];
      final nextList = next.value ?? [];
      for (final inc in nextList) {
        final isNew = !prevList.any((p) => p.incidentId == inc.incidentId);
        if (isNew) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 10),
              backgroundColor: Colors.transparent,
              elevation: 0,
              content: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade800,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 12)],
                ),
                child: Row(
                  children: [
                    const Icon(LucideIcons.alertTriangle, color: Colors.white, size: 26)
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .fadeOut(duration: 500.ms),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🚨 SOS TRIGGERED — RESPOND NOW', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                          Text('${inc.studentName} • ${inc.emergencyType.toUpperCase()}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        context.push('/responder-tracking/${inc.incidentId}');
                      },
                      child: const Text('RESPOND', style: TextStyle(color: Colors.yellowAccent, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Text(
          'SECURITY HUB',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            fontSize: 16,
          ),
        ),
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final isOnDuty = ref.watch(onDutyProvider);
              return Row(
                children: [
                  Text(
                    isOnDuty ? 'ON DUTY' : 'OFF DUTY',
                    style: TextStyle(
                      color: isOnDuty ? AppColors.sosSuccess : Colors.white70,
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                    ),
                  ),
                  Switch(
                    value: isOnDuty,
                    activeColor: AppColors.sosSuccess,
                    onChanged: (val) => ref.read(onDutyProvider.notifier).toggle(val),
                  ),
                ],
              );
            },
          ),
          IconButton(
            onPressed: () => context.push('/profile'),
            icon: const Icon(LucideIcons.user, color: Colors.white70),
          ),
          IconButton(
            onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
            icon: const Icon(LucideIcons.logOut, color: Colors.white70),
          ),
        ],
      ),
      body: activeIncidentsAsync.when(
        data: (incidents) {
          return Column(
            children: [
              // ── PULSING SOS ALERT BANNER ──
              if (incidents.isNotEmpty)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.redAccent, width: 2),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.alertTriangle, color: Colors.redAccent, size: 22)
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .fadeOut(duration: 600.ms),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${incidents.length} ACTIVE SOS ALERT${incidents.length > 1 ? 'S' : ''} — IMMEDIATE RESPONSE REQUIRED',
                          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ).animate(onPlay: (c) => c.repeat(reverse: true)).shimmer(duration: 1.5.seconds, color: Colors.redAccent.withValues(alpha: 0.3)),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                child: _PatrolMap(incidents: incidents),
              ),
              Expanded(
                child: incidents.isEmpty
                    ? _EmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                        itemCount: incidents.length,
                        itemBuilder: (context, index) {
                          return _IncidentAlertCard(incident: incidents[index]);
                        },
                      ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }
}


class _PatrolMap extends ConsumerStatefulWidget {
  final List<SosIncident> incidents;
  const _PatrolMap({required this.incidents});

  @override
  ConsumerState<_PatrolMap> createState() => _PatrolMapState();
}

class _PatrolMapState extends ConsumerState<_PatrolMap> {
  late Stream<Position> _positionStream;
  Timer? _webTimer;
  StreamController<Position>? _webStreamController;

  @override
  void initState() {
    super.initState();
    _positionStream = _getWebSafePositionStream();
  }

  @override
  void dispose() {
    _webTimer?.cancel();
    _webStreamController?.close();
    super.dispose();
  }

  Stream<Position> _getWebSafePositionStream() {
    if (kIsWeb) {
      _webStreamController = StreamController<Position>.broadcast();
      _webTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
        try {
          final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
          if (_webStreamController?.isClosed == false) _webStreamController?.add(pos);
        } catch (_) {}
      });
      return _webStreamController!.stream;
    }
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOnDuty = ref.watch(onDutyProvider);

    return StreamBuilder<Position>(
      stream: _positionStream,
      builder: (context, snapshot) {
        final guardPos = snapshot.hasData
            ? LatLng(snapshot.data!.latitude, snapshot.data!.longitude)
            : const LatLng(15.8536, 74.5106);

        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 320,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
            ),
            child: Stack(
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: guardPos,
                    initialZoom: 16.0,
                    maxZoom: 19,
                    minZoom: 13.5,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                      subdomains: const ['a', 'b', 'c'],
                      userAgentPackageName: 'com.campulse.app',
                    ),

                    // ── STATIC DEMO HEATMAP (Always Visible) ──
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: const LatLng(15.8536, 74.5106),
                          color: Colors.redAccent.withValues(alpha: 0.3),
                          borderStrokeWidth: 1.5, borderColor: Colors.redAccent,
                          useRadiusInMeter: true, radius: 150,
                        ),
                        CircleMarker(
                          point: const LatLng(15.8515, 74.5085),
                          color: Colors.orangeAccent.withValues(alpha: 0.3),
                          borderStrokeWidth: 1.5, borderColor: Colors.orangeAccent,
                          useRadiusInMeter: true, radius: 200,
                        ),
                      ],
                    ),

                    // Fixed pins for demo (Admin)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: const LatLng(15.8536, 74.5106),
                          width: 40,
                          height: 40,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.indigoAccent,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                            ),
                            child: const Icon(LucideIcons.radio, color: Colors.white, size: 16),
                          ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1.5.seconds),
                        ),
                      ],
                    ),

                    // Active Student distress points
                    MarkerLayer(
                      markers: widget.incidents.map((inc) {
                        final lat = inc.location?.latitude ?? 15.8536;
                        final lng = inc.location?.longitude ?? 74.5106;
                        return Marker(
                          point: LatLng(lat, lng),
                          width: 40,
                          height: 40,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.sosRed,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                            ),
                            child: const Icon(LucideIcons.alertTriangle, color: Colors.white, size: 16),
                          ),
                        );
                      }).toList(),
                    ),

                    // Guard's own live marker
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: guardPos,
                          width: 44,
                          height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              color: isOnDuty ? AppColors.sosSuccess : AppColors.textSecondary,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                            ),
                            child: const Center(
                              child: Icon(LucideIcons.shield, color: Colors.white, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isOnDuty ? AppColors.sosSuccess : Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isOnDuty ? 'LIVE PATROL ACTIVE' : 'DUTY ON HOLD',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IncidentAlertCard extends ConsumerWidget {
  final SosIncident incident;
  const _IncidentAlertCard({required this.incident});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1.5),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.sosRed.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.alertTriangle, color: AppColors.sosRed, size: 28),
                ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1.seconds),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'EMERGENCY ALERT',
                        style: TextStyle(
                          color: AppColors.sosRed,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        incident.studentName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Student ID: ${incident.studentId}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      context.push('/responder-tracking/${incident.incidentId}');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.textPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: const Text('TRACK', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => ref.read(sosRepositoryProvider).resolveIncident(incident.incidentId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.sosSuccess,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('RESOLVE', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().slideY(begin: 0.1).fadeIn();
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.shieldCheck, color: AppColors.textMuted.withValues(alpha: 0.2), size: 100),
          const SizedBox(height: 24),
          Text(
            'City Secure',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No active SOS incidents detected.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
