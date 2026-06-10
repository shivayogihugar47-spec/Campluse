import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:campulse/core/theme/app_colors.dart';
import 'package:campulse/features/auth/presentation/providers/auth_provider.dart';
import 'package:campulse/features/auth/domain/entities/app_user.dart';
import '../../core/routes/app_router.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: user == null
            ? const Center(child: CircularProgressIndicator())
            : _Dashboard(user: user),
      ),
    );
  }
}

// ================= DASHBOARD =================

class _Dashboard extends ConsumerStatefulWidget {
  final AppUser user;
  const _Dashboard({required this.user});

  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  bool _isFlashlightOn = false;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ── Main Dashboard ────────────────
        AnimatedPadding(
          duration: const Duration(milliseconds: 300),
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
        // Professional clean background gradient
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

        // Main Content Scrollable
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              _Header(user: widget.user),
              const SizedBox(height: 24),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Live Telemetry / System Status Banner
                      _SystemStatusBanner(),
                      const SizedBox(height: 28),

                      // Bento Grid Section
                      Text(
                        "SECURITY MODULES",
                        style: TextStyle(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.4),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _BentoGrid(onSOS: () => context.push(AppRoutes.sos)),
                      const SizedBox(height: 32),

                      // FEATURE EXPLANATION
                      Text(
                        "CAMPULSE APP FEATURES",
                        style: TextStyle(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.4),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            _FeatureRow(icon: LucideIcons.siren, title: "Smart SOS", desc: "Instantly alerts nearest security and starts live tracking."),
                            const SizedBox(height: 16),
                            _FeatureRow(icon: LucideIcons.map, title: "Live Map", desc: "View campus landmarks and real-time security locations."),
                            const SizedBox(height: 16),
                            _FeatureRow(icon: LucideIcons.users, title: "Crowd Monitoring", desc: "Detects crowd formation and dangerous density areas."),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // OFFLINE ADVERTISEMENT
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(LucideIcons.wifiOff, color: Colors.amber, size: 24),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                "Offline backup will be live soon!",
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),

                      // FOOTER
                      const Center(
                        child: Text(
                          "Built with passion by team Hack Horizon",
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
            ],
          ), // inner Stack
        ),   // AnimatedPadding
      ],
    );     // outer Stack
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// (Removed _CityBroadcastBanner, moved to global wrapper)
// ─────────────────────────────────────────────────────────────────────────────

// ================= HEADER =================

class _Header extends ConsumerWidget {
  final AppUser user;
  const _Header({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Control Center",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Welcome back, ${user.fullName.split(' ')[0]}",
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: () => context.push(AppRoutes.profile),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF0F172A).withValues(alpha: 0.1), width: 2),
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF0F172A),
                  child: Text(
                    user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
              icon: const Icon(LucideIcons.logOut, color: Color(0xFF64748B), size: 22),
            ),
          ],
        )
      ],
    );
  }
}

// ================= SYSTEM STATUS BANNER =================

class _SystemStatusBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.sosSuccess.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(LucideIcons.shieldCheck, color: AppColors.sosSuccess, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "CITY SECURE",
                  style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.5),
                ),
                const SizedBox(height: 2),
                Text(
                  "AI Threat Engine & Patrols active",
                  style: TextStyle(color: const Color(0xFF64748B), fontSize: 11, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.sosSuccess.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              "STABLE",
              style: TextStyle(color: AppColors.sosSuccess, fontWeight: FontWeight.w900, fontSize: 11),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideX(begin: -0.1);
  }
}

// ================= TACTICAL TOGGLE =================

class _TacticalToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _TacticalToggle({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: isActive ? activeColor.withValues(alpha: 0.12) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? activeColor : const Color(0xFFE2E8F0),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.02),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: isActive ? activeColor : const Color(0xFF64748B), size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? activeColor : const Color(0xFF64748B),
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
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

// ================= BENTO GRID =================

class _BentoGrid extends StatelessWidget {
  final VoidCallback onSOS;
  const _BentoGrid({required this.onSOS});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                flex: 11,
                child: _BentoCard(
                  title: "SMART SOS",
                  desc: "Instant Broadcast",
                  icon: LucideIcons.siren,
                  isMajor: true,
                  onTap: onSOS,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 9,
                child: _BentoCard(
                  title: "Live Map",
                  desc: "Live GPS Tracking",
                  icon: LucideIcons.map,
                  iconColor: Colors.blueAccent,
                  onTap: () => context.push(AppRoutes.map),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                flex: 9,
                child: _BentoCard(
                  title: "Safe Route",
                  desc: "Navigate Anywhere",
                  icon: LucideIcons.navigation,
                  iconColor: AppColors.sosSuccess,
                  onTap: () => context.push(AppRoutes.safeRoute),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 11,
                child: _BentoCard(
                  title: "Crowd Map",
                  desc: "Live Density",
                  icon: LucideIcons.users,
                  iconColor: AppColors.accent,
                  onTap: () => context.push(AppRoutes.crowdHeatmap),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ================= BENTO CARD =================

class _BentoCard extends StatelessWidget {
  final String title;
  final String desc;
  final IconData icon;
  final bool isMajor;
  final Color? iconColor;
  final VoidCallback onTap;

  const _BentoCard({
    required this.title,
    required this.desc,
    required this.icon,
    required this.onTap,
    this.isMajor = false,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 140),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: isMajor
                ? const LinearGradient(
                    colors: [Color(0xFFFF3B3B), Color(0xFFB91C1C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isMajor ? null : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: isMajor ? null : Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: isMajor
                ? [
                    BoxShadow(color: Colors.red.withValues(alpha: 0.3), blurRadius: 25, offset: const Offset(0, 8)),
                  ]
                : [
                    BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.03), blurRadius: 15, offset: const Offset(0, 8)),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isMajor ? Colors.white.withValues(alpha: 0.25) : (iconColor ?? AppColors.accent).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: isMajor ? Colors.white : iconColor ?? AppColors.accent, size: 22),
              ).animate(onPlay: isMajor ? (c) => c.repeat(reverse: true) : null).scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1)),
              const SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isMajor ? Colors.white : const Color(0xFF0F172A),
                      fontWeight: FontWeight.w900,
                      fontSize: isMajor ? 18 : 15,
                      letterSpacing: -0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: TextStyle(
                      color: isMajor ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF64748B),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ).animate().fadeIn().slideY(begin: 0.2),
      ),
    );
  }
}

// ================= FEATURE ROW =================
 
class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
 
  const _FeatureRow({required this.icon, required this.title, required this.desc});
 
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.accent, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}