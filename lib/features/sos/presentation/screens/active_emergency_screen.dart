import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../providers/sos_providers.dart';
import '../../domain/entities/sos_incident.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import '../../../../core/theme/app_colors.dart';

class ActiveEmergencyScreen extends ConsumerWidget {
  const ActiveEmergencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incidentAsync = ref.watch(activeIncidentProvider);
    final locationsAsync = ref.watch(liveLocationProvider);

    return Scaffold(
      backgroundColor: AppColors.emergencyNavy,
      body: incidentAsync.when(
        data: (incident) {
          if (incident == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Color(0xFF06FFA5)),
                  const SizedBox(height: 24),
                  const Text(
                    'ESTABLISHING TACTICAL LINK...',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            );
          }

          if (incident.status == SosState.resolved) {
            Future.microtask(() => context.pushReplacement('/emergency-resolved'));
          }

          return Stack(
            children: [
              _EmergencyMapPlaceholder(locations: locationsAsync.value ?? []),
              _EmergencyOverlay(incident: incident),
              
              // Top Status Bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: EdgeInsets.only(
                        top: MediaQuery.of(context).padding.top + 10,
                        bottom: 15,
                        left: 20,
                        right: 20,
                      ),
                      color: AppColors.emergencyNavy.withOpacity(0.7),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ).animate(onPlay: (c) => c.repeat()).fadeIn(duration: 500.ms).then().fadeOut(duration: 500.ms),
                          const SizedBox(width: 12),
                          const Text(
                            'LIVE EMERGENCY BROADCAST',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF06FFA5))),
        error: (e, s) {
          debugPrint('[TACTICAL] Firebase Sync Error: $e');
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.wifiOff, color: Colors.redAccent, size: 48),
                const SizedBox(height: 24),
                Text(
                  'SYNC ERROR: ${e.toString().toUpperCase()}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('DISCONNECT & TRY AGAIN', style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmergencyMapPlaceholder extends StatelessWidget {
  final List<SosTrackingLocation> locations;
  const _EmergencyMapPlaceholder({required this.locations});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.emergencyNavy,
      child: Stack(
        children: [
          // Animated map-like grid lines
          Positioned.fill(
            child: Opacity(
              opacity: 0.05,
              child: CustomPaint(painter: _GridPainter()),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.mapPin, color: AppColors.sosCoral, size: 64)
                    .animate(onPlay: (c) => c.repeat())
                    .scale(begin: const Offset(1, 1), end: const Offset(1.2, 1.2), duration: 1.seconds)
                    .then()
                    .scale(begin: const Offset(1.2, 1.2), end: const Offset(1, 1)),
                const SizedBox(height: 24),
                const Text(
                  'ENCRYPTED TELEMETRY SYNC',
                  style: TextStyle(
                    color: Colors.white24,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                if (locations.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${locations.first.latitude.toStringAsFixed(6)}, ${locations.first.longitude.toStringAsFixed(6)}',
                      style: const TextStyle(
                        color: Color(0xFF06FFA5),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ).animate().fadeIn(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white..strokeWidth = 1;
    for (double i = 0; i < size.width; i += 50) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += 50) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EmergencyOverlay extends ConsumerWidget {
  final SosIncident incident;
  const _EmergencyOverlay({required this.incident});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
        decoration: const BoxDecoration(
          color: Color(0xFF1E1B3E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
          boxShadow: [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 40,
              offset: Offset(0, -10),
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.sosSuccess.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'SIGNAL ACTIVE',
                    style: TextStyle(
                      color: Color(0xFF06FFA5),
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'ID: ${incident.incidentId.toUpperCase().substring(0, 8)}',
                  style: const TextStyle(
                    color: Colors.white24,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              incident.assignedResponderId != null 
                ? 'Officer is En Route'
                : (incident.emergencyType == 'Talk' ? 'Counselor Connecting' : 'Security Dispatch Active'),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 8),
            if (incident.assignedResponderId != null)
              _ResponderCard(responderId: incident.assignedResponderId!),
            if (incident.assignedResponderId == null)
              Text(
                'Your real-time location is being shared with campus responders. Help is coming.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            const SizedBox(height: 32),
            _StatusTimeline(status: incident.status),
            const SizedBox(height: 32),
            
            // New Two-Way Communication
            Row(
              children: [
                Expanded(
                  child: _ContactAction(
                    icon: LucideIcons.messageSquare,
                    label: 'Chat with Dispatch',
                    color: AppColors.accent,
                    onTap: () {},
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ContactAction(
                    icon: LucideIcons.phone,
                    label: 'Voice Call',
                    color: Colors.green,
                    onTap: () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            ElevatedButton(
              onPressed: () => ref.read(sosControllerProvider.notifier).cancelIncident(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.05),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 64),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                side: const BorderSide(color: Colors.white12),
              ),
              child: const Text('CANCEL EMERGENCY', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
            ),
          ],
        ),
      ),
    ).animate().slideY(begin: 1.0, duration: 800.ms, curve: Curves.easeOutQuart);
  }
}

class _ResponderCard extends StatelessWidget {
  final String responderId;
  const _ResponderCard({required this.responderId});

  @override
  Widget build(BuildContext context) {
    // In a real app, we'd fetch this from a Responders collection
    final name = responderId == 'G1' ? 'Officer Vikram' : 'Officer Anita';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF06FFA5).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(color: Color(0xFF06FFA5), shape: BoxShape.circle),
            child: Icon(LucideIcons.shield, color: AppColors.emergencyNavy, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                const Text('Campus Security Unit', style: TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('ETA', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w900)),
              Text('2 MIN', style: TextStyle(color: Color(0xFF06FFA5), fontWeight: FontWeight.w900, fontSize: 18)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ContactAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  final SosState status;
  const _StatusTimeline({required this.status});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TimelineStep(label: 'Broadcast', isActive: true, isComplete: true),
        _TimelineDivider(isComplete: status != SosState.active),
        _TimelineStep(
          label: 'Assigned', 
          isActive: status == SosState.responderAssigned, 
          isComplete: status == SosState.resolved,
        ),
        _TimelineDivider(isComplete: status == SosState.resolved),
        _TimelineStep(
          label: 'Resolved', 
          isActive: status == SosState.resolved, 
          isComplete: status == SosState.resolved,
        ),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String label;
  final bool isActive;
  final bool isComplete;
  const _TimelineStep({required this.label, required this.isActive, required this.isComplete});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isComplete 
                ? const Color(0xFF06FFA5) 
                : (isActive ? AppColors.sosCoral : Colors.white10),
            shape: BoxShape.circle,
            border: Border.all(
              color: isComplete ? const Color(0xFF06FFA5) : (isActive ? AppColors.sosCoral : Colors.white24),
              width: 2,
            ),
          ),
          child: isComplete 
              ? Icon(LucideIcons.check, color: AppColors.emergencyNavy, size: 16) 
              : (isActive ? const Icon(LucideIcons.radio, color: Colors.white, size: 14) : null),
        ),
        const SizedBox(height: 8),
        Text(
          label, 
          style: TextStyle(
            fontSize: 10, 
            fontWeight: FontWeight.w900, 
            color: isActive || isComplete ? Colors.white : Colors.white24,
          ),
        ),
      ],
    );
  }
}

class _TimelineDivider extends StatelessWidget {
  final bool isComplete;
  const _TimelineDivider({required this.isComplete});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        color: isComplete ? const Color(0xFF06FFA5) : Colors.white10,
        margin: const EdgeInsets.only(bottom: 18),
      ),
    );
  }
}
