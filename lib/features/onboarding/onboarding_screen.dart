import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../auth/presentation/providers/auth_provider.dart';

// ─── Data model ────────────────────────────────────────────────────────────────
class _OnboardingPage {
  final IconData icon;
  final String title;
  final String body;
  final List<Color> gradient;
  final Color glowColor;
  final String tag;

  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.body,
    required this.gradient,
    required this.glowColor,
    required this.tag,
  });
}

// ─── Screen ────────────────────────────────────────────────────────────────────
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _controller = PageController();
  int _page = 0;

  late AnimationController _bgAnimCtrl;
  late AnimationController _pulseCtrl;

  static const _pages = [
    _OnboardingPage(
      icon: LucideIcons.shieldCheck,
      title: 'Citizen\nSafety',
      body:
          'CAMPULSE provides a verified security network designed exclusively for your university campus.',
      gradient: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
      glowColor: Color(0xFF6366F1),
      tag: 'PROTECTED',
    ),
    _OnboardingPage(
      icon: LucideIcons.bellRing,
      title: 'Coordinated\nAlerts',
      body:
          'Receive instant notifications and coordinate with responders during critical situations.',
      gradient: [Color(0xFF0A1628), Color(0xFF0C2744), Color(0xFF1E3A5F)],
      glowColor: Color(0xFF06B6D4),
      tag: 'REAL-TIME',
    ),
    _OnboardingPage(
      icon: LucideIcons.graduationCap,
      title: 'Verified\nAccess',
      body:
          'Your institutional identity ensures a trusted environment for all students and staff.',
      gradient: [Color(0xFF0F1923), Color(0xFF0D2818), Color(0xFF14532D)],
      glowColor: Color(0xFF10B981),
      tag: 'TRUSTED',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _bgAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgAnimCtrl.dispose();
    _pulseCtrl.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(authNotifierProvider.notifier).completeOnboarding();
  }

  void _next() {
    if (_page < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_page];

    return Scaffold(
      body: AnimatedBuilder(
        animation: _bgAnimCtrl,
        builder: (context, _) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: page.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
            child: Stack(
              children: [
                // ── Floating orb decorations ──────────────────────────────
                _FloatingOrb(
                  color: page.glowColor,
                  size: 300,
                  top: -60,
                  right: -80,
                  opacity: 0.12 + 0.04 * _bgAnimCtrl.value,
                ),
                _FloatingOrb(
                  color: page.glowColor,
                  size: 200,
                  bottom: 80,
                  left: -60,
                  opacity: 0.08 + 0.03 * _bgAnimCtrl.value,
                ),
                _FloatingOrb(
                  color: Colors.white,
                  size: 120,
                  top: 200,
                  left: 30,
                  opacity: 0.03 + 0.02 * _bgAnimCtrl.value,
                ),

                // ── Dot grid overlay ──────────────────────────────────────
                const _DotGrid(),

                // ── Main content ──────────────────────────────────────────
                SafeArea(
                  child: Column(
                    children: [
                      // Skip button
                      _buildTopBar(page),

                      // Page content
                      Expanded(
                        child: PageView.builder(
                          controller: _controller,
                          itemCount: _pages.length,
                          onPageChanged: (i) => setState(() => _page = i),
                          itemBuilder: (_, i) => _PageContent(
                            data: _pages[i],
                            pulseAnim: _pulseCtrl,
                          ),
                        ),
                      ),

                      // Bottom controls
                      _buildBottomBar(page),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(_OnboardingPage page) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Brand badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: page.glowColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: page.glowColor.withValues(alpha: 0.6),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'CAMPULSE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),

          // Skip
          GestureDetector(
            onTap: _finish,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Text(
                'Skip',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms);
  }

  Widget _buildBottomBar(_OnboardingPage page) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 48),
      child: Column(
        children: [
          // Page indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_pages.length, (i) {
              final isActive = i == _page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                height: 4,
                width: isActive ? 32 : 8,
                decoration: BoxDecoration(
                  color: isActive
                      ? page.glowColor
                      : Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: page.glowColor.withValues(alpha: 0.6),
                            blurRadius: 8,
                          )
                        ]
                      : null,
                ),
              );
            }),
          ),
          const SizedBox(height: 28),

          // Next / Start button
          Row(
            children: [
              // Back button (hidden on first page)
              AnimatedOpacity(
                opacity: _page > 0 ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: GestureDetector(
                  onTap: _page > 0
                      ? () => _controller.previousPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOutCubic,
                          )
                      : null,
                  child: Container(
                    width: 56,
                    height: 56,
                    margin: const EdgeInsets.only(right: 16),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    child: Icon(
                      LucideIcons.arrowLeft,
                      color: Colors.white.withValues(alpha: 0.7),
                      size: 20,
                    ),
                  ),
                ),
              ),

              // Next/Start CTA
              Expanded(
                child: GestureDetector(
                  onTap: _next,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          page.glowColor,
                          page.glowColor.withValues(alpha: 0.7),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: page.glowColor.withValues(alpha: 0.45),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _page == _pages.length - 1
                              ? 'Get Started'
                              : 'Continue',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(LucideIcons.arrowRight,
                            color: Colors.white, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Page content ───────────────────────────────────────────────────────────────
class _PageContent extends StatelessWidget {
  final _OnboardingPage data;
  final AnimationController pulseAnim;

  const _PageContent({required this.data, required this.pulseAnim});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // ── Glow icon section ────────────────────────────────────────────
          AnimatedBuilder(
            animation: pulseAnim,
            builder: (context, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glow ring 2
                  Container(
                    width: 200 + 12 * pulseAnim.value,
                    height: 200 + 12 * pulseAnim.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: data.glowColor
                            .withValues(alpha: 0.08 * (1 - pulseAnim.value)),
                        width: 1,
                      ),
                    ),
                  ),
                  // Outer glow ring 1
                  Container(
                    width: 168 + 8 * pulseAnim.value,
                    height: 168 + 8 * pulseAnim.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: data.glowColor
                            .withValues(alpha: 0.15 * (1 - pulseAnim.value)),
                        width: 1.5,
                      ),
                    ),
                  ),
                  // Glass icon container
                  Container(
                    width: 136,
                    height: 136,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          data.glowColor.withValues(alpha: 0.25),
                          data.glowColor.withValues(alpha: 0.08),
                        ],
                      ),
                      border: Border.all(
                        color: data.glowColor.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: data.glowColor.withValues(
                              alpha: 0.3 + 0.1 * pulseAnim.value),
                          blurRadius: 40 + 10 * pulseAnim.value,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: Icon(
                      data.icon,
                      size: 56,
                      color: Colors.white,
                    ),
                  ),
                ],
              );
            },
          )
              .animate()
              .scale(
                duration: 700.ms,
                curve: Curves.easeOutBack,
                begin: const Offset(0.6, 0.6),
              )
              .fadeIn(duration: 500.ms),

          const SizedBox(height: 20),

          // ── Feature tag ──────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: data.glowColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: data.glowColor.withValues(alpha: 0.3)),
            ),
            child: Text(
              data.tag,
              style: TextStyle(
                color: data.glowColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.0,
              ),
            ),
          ).animate(delay: 100.ms).fadeIn().slideY(begin: 0.3),

          const SizedBox(height: 24),

          // ── Title ────────────────────────────────────────────────────────
          Text(
            data.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              height: 1.1,
              letterSpacing: -1.0,
            ),
            textAlign: TextAlign.center,
          ).animate(delay: 200.ms).fadeIn().slideY(begin: 0.2),

          const SizedBox(height: 20),

          // ── Divider line ─────────────────────────────────────────────────
          Container(
            width: 48,
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  data.glowColor,
                  data.glowColor.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ).animate(delay: 300.ms).fadeIn().scaleX(begin: 0),

          const SizedBox(height: 20),

          // ── Body text ────────────────────────────────────────────────────
          Text(
            data.body,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 16,
              height: 1.65,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.1,
            ),
            textAlign: TextAlign.center,
          ).animate(delay: 400.ms).fadeIn(),
        ],
      ),
    );
  }
}

// ─── Floating orb helper ────────────────────────────────────────────────────────
class _FloatingOrb extends StatelessWidget {
  final Color color;
  final double size;
  final double opacity;
  final double? top, bottom, left, right;

  const _FloatingOrb({
    required this.color,
    required this.size,
    required this.opacity,
    this.top,
    this.bottom,
    this.left,
    this.right,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Dot grid overlay ─────────────────────────────────────────────────────────
class _DotGrid extends StatelessWidget {
  const _DotGrid();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(painter: _DotGridPainter()),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;
    const spacing = 28.0;
    const dotRadius = 1.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) => false;
}
