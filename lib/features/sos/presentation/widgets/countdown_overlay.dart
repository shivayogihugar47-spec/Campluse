import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/sos_providers.dart';

class CountdownOverlay extends ConsumerWidget {
  const CountdownOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the provider state to ensure we get notified on every tick (50ms interval)
    ref.watch(sosControllerProvider);
    final controller = ref.read(sosControllerProvider.notifier);
    final seconds = controller.countdownSeconds;
    final progress = controller.countdownProgress;
    final emergencyType = controller.selectedType;
    final isFall = controller.isFallTriggered;

    // Premium styling colors
    final Color themeColor = isFall ? const Color(0xFFFDE047) : Colors.white;
    final Color glowColor = isFall ? Colors.amberAccent : Colors.redAccent;

    return Stack(
      children: [
        // 1. Semi-transparent blurred backdrop (Premium Glassmorphism)
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              color: (isFall ? const Color(0xFF450A0A) : const Color(0xFF0F172A)).withValues(alpha: 0.88),
            ),
          ),
        ),

        // 2. Faint pulsing background light
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  glowColor.withValues(alpha: isFall ? 0.08 : 0.12),
                  Colors.transparent,
                ],
                radius: 1.2,
              ),
            ),
          ).animate(onPlay: (c) => c.repeat()).scale(
            begin: const Offset(0.8, 0.8),
            end: const Offset(1.3, 1.3),
            duration: 1500.ms,
            curve: Curves.easeInOut,
          ).fadeOut(duration: 1500.ms),
        ),

        // 3. Screen Edge Alert Flashing
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: glowColor.withValues(alpha: 0.15),
                width: 12,
              ),
            ),
          ).animate(key: ValueKey(seconds)).fadeIn(duration: 150.ms).fadeOut(duration: 500.ms),
        ),

        // 4. Main Countdown Layout
        SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Alert Header Icon & Text
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: glowColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: glowColor.withValues(alpha: 0.25),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          isFall ? LucideIcons.activity : LucideIcons.shieldAlert,
                          color: themeColor,
                          size: 32,
                        ),
                      ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                        begin: const Offset(1.0, 1.0),
                        end: const Offset(1.1, 1.1),
                        duration: 800.ms,
                        curve: Curves.easeInOut,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isFall ? 'AUTOMATIC FALL DETECTED' : 'BROADCASTING ${emergencyType.toUpperCase()}',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          color: themeColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                      ),
                      if (isFall) ...[
                        const SizedBox(height: 8),
                        Text(
                          'An impact was detected. Alerting security shortly.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.2),

                  const SizedBox(height: 48),

                  // Circular Progress Ring & Number Display
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Glow Underlay
                      Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: glowColor.withValues(alpha: 0.25),
                              blurRadius: 40,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                      ),
                      
                      // Progress ring
                      SizedBox(
                        width: 240,
                        height: 240,
                        child: CustomPaint(
                          painter: _CountdownProgressPainter(
                            progress: progress,
                            color: isFall ? const Color(0xFFFBBF24) : const Color(0xFFEF4444),
                          ),
                        ),
                      ),

                      // Countdown Number with scale transition
                      Container(
                        width: 190,
                        height: 190,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1E293B),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '$seconds',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 100,
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              shadows: [
                                Shadow(
                                  color: glowColor.withValues(alpha: 0.5),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ).animate(key: ValueKey(seconds))
                            .scale(duration: 300.ms, begin: const Offset(0.7, 0.7), curve: Curves.elasticOut)
                            .fadeIn(duration: 150.ms),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 48),

                  // Information Text
                  Text(
                    isFall ? 'Alert will trigger automatically' : 'Dispatching rescue units in...',
                    style: GoogleFonts.inter(
                      color: Colors.white60,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Redesigned Stop Button
                  GestureDetector(
                    onTap: () => controller.cancelCountdown(),
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.75,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                          BoxShadow(
                            color: glowColor.withValues(alpha: 0.2),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            LucideIcons.alertTriangle,
                            color: Color(0xFFDC2626),
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isFall ? 'I AM OKAY, CANCEL' : 'CANCEL EMERGENCY',
                            style: GoogleFonts.outfit(
                              color: const Color(0xFFDC2626),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ).animate().scale(
                    delay: 200.ms,
                    duration: 400.ms,
                    curve: Curves.easeOutBack,
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'Tap to abort the broadcast instantly',
                    style: GoogleFonts.inter(
                      color: Colors.white38,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CountdownProgressPainter extends CustomPainter {
  final double progress;
  final Color color;

  _CountdownProgressPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 12;
    
    // Draw background track
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    // Draw glow effect (wide, blurry line)
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      glowPaint,
    );

    // Draw main progress stroke
    final progressPaint = Paint()
      ..color = color
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CountdownProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
