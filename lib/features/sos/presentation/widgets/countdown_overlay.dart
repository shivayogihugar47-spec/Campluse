import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/sos_providers.dart';
import '../../../../core/theme/app_colors.dart';

class CountdownOverlay extends ConsumerWidget {
  const CountdownOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(sosControllerProvider.notifier);
    final seconds = controller.countdownSeconds;
    final emergencyType = controller.selectedType;

    return Container(
      color: AppColors.sosRedDeep,
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background Pulse Animation
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withOpacity(0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ).animate(onPlay: (c) => c.repeat()).scale(
              begin: const Offset(0.8, 0.8),
              end: const Offset(1.2, 1.2),
              duration: 1000.ms,
              curve: Curves.easeOut,
            ).fadeOut(duration: 1000.ms),
          ),

          // Screen Edge Flash (Every Second)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 20,
                ),
              ),
            ).animate(key: ValueKey(seconds)).fadeIn(duration: 100.ms).fadeOut(duration: 400.ms),
          ),

          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'TRIGGERING ${emergencyType.toUpperCase()} ALERT',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 20),
              
              // Countdown Number
              Text(
                '$seconds',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 200,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                  shadows: [
                    Shadow(
                      color: Colors.black26,
                      offset: Offset(0, 10),
                      blurRadius: 20,
                    ),
                  ],
                ),
              ).animate(key: ValueKey(seconds))
                .scale(duration: 400.ms, begin: const Offset(0.8, 0.8), curve: Curves.elasticOut)
                .fadeIn(duration: 200.ms),

              const SizedBox(height: 20),
              const Text(
                'Help is being prepared...',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ).animate().fadeIn(delay: 500.ms),

              const SizedBox(height: 80),

              // Huge Cancel Button
              GestureDetector(
                onTap: () => controller.cancelCountdown(),
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.7,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 30,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'STOP ALERT',
                      style: TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ).animate().slideY(begin: 0.5, duration: 600.ms, curve: Curves.easeOutQuart),
              
              const SizedBox(height: 24),
              const Text(
                'Tap to cancel if accidental',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
