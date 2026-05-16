import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/routes/app_router.dart';
import '../auth/presentation/providers/auth_provider.dart';
import '../auth/domain/entities/app_user.dart';
import '../sos/presentation/providers/sos_providers.dart';
import '../sos/data/services/safety_intelligence_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isFlashlightOn = false;

  void _triggerSOS() {
    context.push(AppRoutes.sos);
  }

  void _callPolice() async {
    final Uri url = Uri.parse('tel:911');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      extendBody: true,
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : _FunctionalHomeBody(
              user: user,
              isFlashlightOn: _isFlashlightOn,
              onToggleFlashlight: () => setState(() => _isFlashlightOn = !_isFlashlightOn),
              onSOS: _triggerSOS,
              onCallPolice: _callPolice,
            ),
      bottomNavigationBar: _GlassNavbar(),
    );
  }
}

class _FunctionalHomeBody extends StatelessWidget {
  final AppUser user;
  final bool isFlashlightOn;
  final VoidCallback onToggleFlashlight;
  final VoidCallback onSOS;
  final VoidCallback onCallPolice;

  const _FunctionalHomeBody({
    required this.user,
    required this.isFlashlightOn,
    required this.onToggleFlashlight,
    required this.onSOS,
    required this.onCallPolice,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Background Mesh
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
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 20, 24, 140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FunctionalHeader(user: user),
              const SizedBox(height: 32),
              
              _ProactiveSafetyCard(),
              const SizedBox(height: 32),

              _SectionLabel(label: 'Tactical Actions'),
              const SizedBox(height: 16),
              Row(
                children: [
                  _QuickAction(
                    icon: isFlashlightOn ? LucideIcons.zap : LucideIcons.flashlight,
                    label: 'Light',
                    color: Colors.amber,
                    isActive: isFlashlightOn,
                    onTap: onToggleFlashlight,
                  ),
                  const SizedBox(width: 12),
                  _QuickAction(icon: LucideIcons.bell, label: 'Whistle', color: AppColors.sosCoral, onTap: () {}),
                  const SizedBox(width: 12),
                  _QuickAction(icon: LucideIcons.phoneCall, label: 'Police', color: AppColors.accent, onTap: onCallPolice),
                ],
              ),
              const SizedBox(height: 40),
              _SectionLabel(label: 'Security Modules'),
              const SizedBox(height: 20),
              _FunctionalBentoGrid(onSOS: onSOS),
              const SizedBox(height: 40),
              _SectionLabel(label: 'Live Telemetry'),
              const SizedBox(height: 20),
              _TelemetryCard(),
            ],
          ),
        ),
      ],
    );
  }
}

class _FunctionalHeader extends ConsumerWidget {
  final AppUser user;
  const _FunctionalHeader({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riskScore = ref.watch(sosControllerProvider.notifier).riskScore;
    final riskLabel = ref.watch(safetyIntelligenceServiceProvider).getRiskLabel(riskScore);
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('SYSTEM ACTIVE', style: TextStyle(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: riskScore > 0.5 ? const Color(0xFFFFE4E6) : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    riskLabel,
                    style: TextStyle(
                      color: riskScore > 0.5 ? const Color(0xFFE11D48) : const Color(0xFF16A34A),
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Hello, ${user.fullName.split(' ')[0]}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: -1.2)),
          ],
        ),
        GestureDetector(
          onTap: () => context.push(AppRoutes.profile),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF0F172A).withOpacity(0.05), width: 1.5),
            ),
            child: CircleAvatar(
              radius: 26, 
              backgroundColor: const Color(0xFF0F172A), 
              child: Text(user.fullName[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap, this.isActive = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: isActive ? color.withOpacity(0.1) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isActive ? color : const Color(0xFF0F172A).withOpacity(0.05), 
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: isActive ? color : const Color(0xFF475569), size: 22),
              const SizedBox(height: 8),
              Text(
                label, 
                style: TextStyle(
                  fontSize: 11, 
                  fontWeight: FontWeight.w900, 
                  color: isActive ? color : const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FunctionalBentoGrid extends StatelessWidget {
  final VoidCallback onSOS;
  const _FunctionalBentoGrid({required this.onSOS});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _ActionCard(
                title: 'SOS Emergency',
                desc: 'Tap to trigger alert',
                icon: LucideIcons.megaphone,
                color: Colors.redAccent,
                isMajor: true,
                onTap: onSOS,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _ActionCard(
                title: 'Live Track',
                desc: 'Tactical View',
                icon: LucideIcons.map,
                color: Colors.blueAccent,
                isTall: true,
                onTap: () => context.push(AppRoutes.map),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                title: 'Safe Path',
                desc: 'Verified',
                icon: LucideIcons.shield,
                color: Colors.greenAccent,
                onTap: () {},
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _ActionCard(
                title: 'Police Hub',
                desc: 'Direct line',
                icon: LucideIcons.phone,
                color: Colors.indigoAccent,
                onTap: () {},
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final bool isMajor;
  final bool isTall;
  final VoidCallback onTap;

  const _ActionCard({required this.title, required this.desc, required this.icon, required this.color, required this.onTap, this.isMajor = false, this.isTall = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: isMajor ? 180 : (isTall ? 180 : 140),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isMajor ? color : Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: (isMajor ? color : Colors.black).withOpacity(0.05), 
              blurRadius: 20, 
              offset: const Offset(0, 10),
            ),
          ],
          border: isMajor ? null : Border.all(color: const Color(0xFF0F172A).withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isMajor ? Colors.white.withOpacity(0.2) : color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: isMajor ? Colors.white : color, size: 20),
            ),
            const Spacer(),
            Text(
              title, 
              style: TextStyle(
                color: isMajor ? Colors.white : const Color(0xFF0F172A), 
                fontSize: 18, 
                fontWeight: FontWeight.w900, 
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              desc, 
              style: TextStyle(
                color: isMajor ? Colors.white70 : const Color(0xFF64748B), 
                fontSize: 11, 
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SOSActivationSheet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 32),
          const Icon(LucideIcons.megaphone, color: Colors.redAccent, size: 64).animate(onPlay: (c) => c.repeat()).scale(begin: const Offset(1, 1), end: const Offset(1.2, 1.2)).then().scale(begin: const Offset(1.2, 1.2), end: const Offset(1, 1)),
          const SizedBox(height: 24),
          const Text('SOS EMERGENCY', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.redAccent)),
          const SizedBox(height: 8),
          const Text('Broadcasting your location to campus security...', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w600)),
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 60),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text('CANCEL ALERT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2, color: Colors.black26));
  }
}

class _TelemetryCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.black.withValues(alpha: 0.05))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Security Connectivity', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.greenAccent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: const Text('STABLE', style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _GlassNavbar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      margin: const EdgeInsets.fromLTRB(32, 0, 32, 32),
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(LucideIcons.home, color: Colors.white, size: 22),
          Icon(LucideIcons.search, color: Colors.white24, size: 22),
          Icon(LucideIcons.shieldAlert, color: Colors.white24, size: 22),
          Icon(LucideIcons.user, color: Colors.white24, size: 22),
        ],
      ),
    );
  }
}

class _ProactiveSafetyCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.emergencyNavy,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.emergencyNavy.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.moon, color: Colors.white70, size: 20),
              const SizedBox(width: 12),
              const Text(
                'It\'s 11:47 PM',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Walking alone? Use SafeWalk:',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: const Row(
              children: [
                Icon(LucideIcons.userPlus, color: Color(0xFF06FFA5), size: 18),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Request Security Escort',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '5 min wait',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
