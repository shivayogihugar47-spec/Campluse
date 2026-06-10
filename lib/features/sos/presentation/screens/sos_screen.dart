import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:ui';
import 'dart:math' as math;
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/sos_providers.dart';
import '../../domain/entities/sos_incident.dart';
import '../widgets/countdown_overlay.dart';
import '../../data/services/sms_backup_service.dart';

class SosScreen extends ConsumerWidget {
  const SosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sosState = ref.watch(sosControllerProvider);
    final isOffline = ref.watch(offlineModeProvider);

    // Auto-navigate if state changes to active
    ref.listen(sosControllerProvider, (previous, next) {
      if (next == SosState.active) {
        context.pushReplacement('/active-emergency');
      } else if (next == SosState.awaitingSimulation && previous != SosState.awaitingSimulation) {
        _showSimulationMap(context);
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // 1. Professional clean background gradient
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // 2. Main Content
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  _Header(),
                  const SizedBox(height: 28),
                  _EmergencyTypeSelector(),
                  const SizedBox(height: 40),
                  _GiantSosCenterpiece(),
                  const SizedBox(height: 48),
                  _InstitutionalContactsSection(),
                  const SizedBox(height: 40),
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
  const _Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: IconButton(
            icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF0F172A)),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.sosSuccess,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Emergency Response: ONLINE',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Avg. response: 3m 42s',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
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
          icon: LucideIcons.car,
          label: 'Accident',
          isSelected: selectedType == 'Accident',
          onTap: () => ref.read(sosControllerProvider.notifier).selectEmergencyType('Accident'),
        ),
        _TypeCard(
          icon: LucideIcons.flame,
          label: 'Fire',
          isSelected: selectedType == 'Fire',
          onTap: () => ref.read(sosControllerProvider.notifier).selectEmergencyType('Fire'),
        ),
        _TypeCard(
          icon: LucideIcons.mic,
          label: 'Record Msg',
          isSelected: selectedType == 'Record Msg',
          onTap: () => ref.read(sosControllerProvider.notifier).selectEmergencyType('Record Msg'),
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
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.sosRed : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected ? AppColors.sosRed : const Color(0xFFE2E8F0),
                    width: 1.5,
                  ),
                  boxShadow: isSelected
                      ? [BoxShadow(color: AppColors.sosRed.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))]
                      : [BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Center(
                  child: Icon(
                    icon,
                    color: isSelected ? Colors.white : const Color(0xFF64748B),
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GiantSosCenterpiece extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sosState = ref.watch(sosControllerProvider);
    final holdProgress = ref.watch(sosControllerProvider.notifier).holdProgress;
    final selectedType = ref.watch(sosControllerProvider.notifier).selectedType;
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
                        color: AppColors.sosRed.withValues(alpha: 0.25),
                        blurRadius: 50,
                        spreadRadius: 15,
                      ),
                    ],
                  ),
                ).animate(onPlay: (c) => c.repeat()).scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.08, 1.08),
                  duration: 2500.ms,
                  curve: Curves.easeInOut,
                ).fadeIn(duration: 1250.ms).then().fadeOut(duration: 1250.ms),

              // Progress Ring
              SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(
                  painter: _HoldProgressPainter(
                    progress: holdProgress,
                    color: AppColors.sosSuccess,
                  ),
                ),
              ),

              // Main Button
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isHolding ? 290 : 280,
                height: isHolding ? 290 : 280,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF3B3B), Color(0xFFB91C1C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.4),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      selectedType == 'Record Msg' ? LucideIcons.mic : LucideIcons.alertTriangle,
                      color: Colors.white,
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      selectedType == 'Record Msg' ? '🎙️ RECORD' : '🚨 SOS',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isHolding 
                        ? (selectedType == 'Record Msg' ? 'RECORDING AUDIO...' : 'HOLDING...') 
                        : (selectedType == 'Record Msg' ? 'Hold to Record Msg' : 'Hold to Alert'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ).animate(onPlay: (c) => c.repeat()).scale(
                begin: const Offset(1.0, 1.0),
                end: const Offset(1.02, 1.02),
                duration: 2500.ms,
                curve: Curves.easeInOut,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Press and hold for 2 seconds to confirm broadcast',
          style: TextStyle(
            color: Color(0xFF64748B),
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
      ..strokeWidth = 10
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

class _InstitutionalContactsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EMERGENCY HELPLINES',
          style: TextStyle(
            color: const Color(0xFF0F172A).withValues(alpha: 0.4),
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 16),
        _ContactCard(
          name: 'City Security Officer',
          role: 'Immediate Response • 24/7 Command',
          icon: LucideIcons.shieldAlert,
          iconColor: AppColors.sosRed,
          phoneNumber: '112',
        ),
        const SizedBox(height: 12),
        _ContactCard(
          name: 'CSO Officer Ramesh',
          role: 'Chief Security Officer • Quick Response',
          icon: LucideIcons.userCheck,
          iconColor: AppColors.accent,
          phoneNumber: '112',
        ),
        const SizedBox(height: 12),
        _ContactCard(
          name: 'Police Emergency Dispatch',
          role: 'Local Law Enforcement Relay',
          icon: LucideIcons.phoneCall,
          iconColor: AppColors.sosSuccess,
          phoneNumber: '112',
        ),
      ],
    );
  }
}

class _ContactCard extends StatelessWidget {
  final String name;
  final String role;
  final IconData icon;
  final Color iconColor;
  final String phoneNumber;

  const _ContactCard({
    required this.name,
    required this.role,
    required this.icon,
    required this.iconColor,
    required this.phoneNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: () async {
              final uri = Uri.parse('tel:$phoneNumber');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Could not launch call to $phoneNumber"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            icon: const Icon(LucideIcons.phone, color: AppColors.sosSuccess, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.sosSuccess.withValues(alpha: 0.12),
              padding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.2);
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
                _SimTypeBtn(icon: LucideIcons.mic, label: 'RECORD MSG', color: Colors.purpleAccent, onTap: () {
                  Navigator.pop(context); // close sheet
                  Navigator.pop(context); // close dialog
                  ref.read(sosControllerProvider.notifier).triggerSimulatedSOS(position.latitude, position.longitude, 'Record Msg');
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
              initialCenter: LatLng(15.8152, 74.4875),
              initialZoom: 16.5,
              maxZoom: 19,
              minZoom: 14.5,
              cameraConstraint: CameraConstraint.contain(
                bounds: LatLngBounds(LatLng(15.8120, 74.4840), LatLng(15.8180, 74.4910)),
              ),
              onLongPress: (tapPosition, point) => _simulateIncident(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.campulse',
              ),
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: _maskHole[0],
                    holePointsList: [_maskHole[1]],
                    color: Colors.white.withValues(alpha: 0.5),
                    borderColor: Colors.blueAccent.withValues(alpha: 0.2),
                    borderStrokeWidth: 2,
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
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle, border: Border.all(color: color.withValues(alpha: 0.3))),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
        ],
      ),
    );
  }
}

