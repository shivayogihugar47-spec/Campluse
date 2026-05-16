import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:ui';
import 'dart:math' as math;

import '../../../../core/theme/app_colors.dart';
import '../providers/sos_providers.dart';
import '../../domain/entities/sos_incident.dart';
import '../widgets/countdown_overlay.dart';

class SosScreen extends ConsumerWidget {
  const SosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sosState = ref.watch(sosControllerProvider);

    // Auto-navigate if state changes to active
    ref.listen(sosControllerProvider, (previous, next) {
      if (next == SosState.active) {
        context.pushReplacement('/active-emergency');
      } else if (next == SosState.awaitingSimulation && previous != SosState.awaitingSimulation) {
        _showSimulationMap(context);
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          // 1. Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.emergencyGradient,
            ),
          ),

          // 2. Main Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  _Header(),
                  const SizedBox(height: 32),
                  _EmergencyTypeSelector(),
                  const SizedBox(height: 48),
                  _GiantSosCenterpiece(),
                  const SizedBox(height: 48),
                  _TrustedContactsSection(),
                  const SizedBox(height: 32),
                  _SafetyNetworkFooter(),
                ],
              ),
            ),
          ),

          // 3. Overlays
          if (sosState == SosState.countdown) const CountdownOverlay(),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.white70),
          onPressed: () => Navigator.of(context).pop(),
        ),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF06FFA5),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Campus Security: ONLINE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const Text(
              'Avg. response: 3m 42s',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmergencyTypeSelector extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedType = ref.watch(sosControllerProvider.notifier).selectedType;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _TypeCard(
          icon: LucideIcons.heartPulse,
          label: 'Medical',
          isSelected: selectedType == 'Medical',
          onTap: () => ref.read(sosControllerProvider.notifier).selectEmergencyType('Medical'),
        ),
        _TypeCard(
          icon: LucideIcons.shieldAlert,
          label: 'Threat',
          isSelected: selectedType == 'Threat',
          onTap: () => ref.read(sosControllerProvider.notifier).selectEmergencyType('Threat'),
        ),
        _TypeCard(
          icon: LucideIcons.flame,
          label: 'Fire',
          isSelected: selectedType == 'Fire',
          onTap: () => ref.read(sosControllerProvider.notifier).selectEmergencyType('Fire'),
        ),
        _TypeCard(
          icon: LucideIcons.messageCircle,
          label: 'Talk',
          isSelected: selectedType == 'Talk',
          onTap: () => ref.read(sosControllerProvider.notifier).selectEmergencyType('Talk'),
        ),
      ],
    );
  }
}

class _TypeCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeCard({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: isSelected 
                      ? Colors.white.withOpacity(0.2) 
                      : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected 
                        ? Colors.white.withOpacity(0.4) 
                        : Colors.white.withOpacity(0.1),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.white60,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white54,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _GiantSosCenterpiece extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sosState = ref.watch(sosControllerProvider);
    final holdProgress = ref.watch(sosControllerProvider.notifier).holdProgress;
    final isHolding = sosState == SosState.holding;

    return Column(
      children: [
        GestureDetector(
          onTapDown: (_) => ref.read(sosControllerProvider.notifier).startHolding(),
          onTapUp: (_) => ref.read(sosControllerProvider.notifier).stopHolding(),
          onTapCancel: () => ref.read(sosControllerProvider.notifier).stopHolding(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Breathing Glow
              if (!isHolding)
                Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.sosCoral.withOpacity(0.4),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                ).animate(onPlay: (c) => c.repeat()).scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.05, 1.05),
                  duration: 3000.ms,
                  curve: Curves.easeInOut,
                ).fadeIn(duration: 1500.ms).then().fadeOut(duration: 1500.ms),

              // Progress Ring
              SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(
                  painter: _HoldProgressPainter(
                    progress: holdProgress,
                    color: const Color(0xFF06FFA5),
                  ),
                ),
              ),

              // Main Button
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isHolding ? 290 : 280,
                height: isHolding ? 290 : 280,
                decoration: BoxDecoration(
                  color: isHolding ? AppColors.sosRed : AppColors.sosCoral,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      LucideIcons.alertTriangle,
                      color: Colors.white,
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '🚨 SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isHolding ? 'HOLDING...' : 'Hold to Alert',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ).animate(onPlay: (c) => c.repeat()).scale(
                begin: const Offset(1.0, 1.0),
                end: const Offset(1.03, 1.03),
                duration: 3000.ms,
                curve: Curves.easeInOut,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Press and hold for 2 seconds to confirm',
          style: TextStyle(
            color: Colors.white38,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HoldProgressPainter extends CustomPainter {
  final double progress;
  final Color color;

  _HoldProgressPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;
    
    final paint = Paint()
      ..color = color
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _HoldProgressPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _TrustedContactsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TRUSTED CONTACTS',
          style: TextStyle(
            color: Colors.white38,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _ContactAvatar(name: 'Mom', isOnline: true),
            _ContactAvatar(name: 'Roommate', isOnline: true),
            _ContactAvatar(name: 'RA Sarah', isOnline: false),
            _AddContactButton(),
          ],
        ),
      ],
    );
  }
}

class _ContactAvatar extends StatelessWidget {
  final String name;
  final bool isOnline;

  const _ContactAvatar({required this.name, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white12, width: 2),
              ),
              child: Center(
                child: Text(
                  name[0],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: isOnline ? const Color(0xFF06FFA5) : Colors.grey,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.emergencyNavy, width: 2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          name,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AddContactButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            shape: BoxShape.circle,
          ),
          child: const Icon(LucideIcons.plus, color: Colors.white38),
        ),
        const SizedBox(height: 8),
        const Text(
          'Add',
          style: TextStyle(
            color: Colors.white38,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SafetyNetworkFooter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _FooterAction(
          icon: LucideIcons.mapPin,
          label: 'Simulate Campus Incident',
          desc: 'Report emergency at a specific spot',
          onTap: () => _showSimulationMap(context),
        ),
        const SizedBox(height: 16),
        _FooterAction(
          icon: LucideIcons.navigation,
          label: 'Walking Home Mode',
          desc: 'Share live location for 30 min',
          onTap: () {},
        ),
        const SizedBox(height: 16),
        _FooterAction(
          icon: LucideIcons.settings,
          label: 'Emergency Settings',
          desc: 'Manage triggers and contacts',
          onTap: () {},
        ),
      ],
    );
  }
}

class _FooterAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final String desc;
  final VoidCallback onTap;

  const _FooterAction({
    required this.icon,
    required this.label,
    required this.desc,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight, color: Colors.white24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _showSimulationMap(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: _SimulationMapDialog(),
    ),
  );
}

class _SimulationMapDialog extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SimulationMapDialog> createState() => _SimulationMapDialogState();
}

class _SimulationMapDialogState extends ConsumerState<_SimulationMapDialog> {
  final MapController _mapController = MapController();
  
  void _simulateIncident(LatLng position) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xFF0F172A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            const Text('SELECT INCIDENT TYPE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 2)),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _SimTypeBtn(icon: LucideIcons.shieldAlert, label: 'SECURITY', color: Colors.redAccent, onTap: () {
                  Navigator.pop(context); // close sheet
                  Navigator.pop(context); // close dialog
                  ref.read(sosControllerProvider.notifier).triggerSimulatedSOS(position.latitude, position.longitude, 'SECURITY');
                }),
                _SimTypeBtn(icon: LucideIcons.zap, label: 'FIRE', color: Colors.orangeAccent, onTap: () {
                  Navigator.pop(context); // close sheet
                  Navigator.pop(context); // close dialog
                  ref.read(sosControllerProvider.notifier).triggerSimulatedSOS(position.latitude, position.longitude, 'FIRE');
                }),
                _SimTypeBtn(icon: LucideIcons.activity, label: 'MEDICAL', color: Colors.blueAccent, onTap: () {
                  Navigator.pop(context); // close sheet
                  Navigator.pop(context); // close dialog
                  ref.read(sosControllerProvider.notifier).triggerSimulatedSOS(position.latitude, position.longitude, 'MEDICAL');
                }),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text('TACTICAL SIMULATION', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
        leading: IconButton(icon: const Icon(LucideIcons.x, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(15.8230, 74.4850),
              initialZoom: 16.5,
              onLongPress: (tapPosition, point) => _simulateIncident(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.campulse',
              ),
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: [LatLng(-90, -180), LatLng(90, -180), LatLng(90, 180), LatLng(-90, 180)],
                    holePointsList: [[
                      LatLng(15.8280, 74.4820), LatLng(15.8280, 74.4880), LatLng(15.8180, 74.4880), LatLng(15.8180, 74.4820),
                    ]],
                    color: Colors.white.withOpacity(0.6),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'LONG-PRESS ON KLS GIT CAMPUS TO REPORT INCIDENT',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SimTypeBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SimTypeBtn({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle, border: Border.all(color: color.withOpacity(0.3))),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
        ],
      ),
    );
  }
}
