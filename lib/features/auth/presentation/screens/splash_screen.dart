import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/app_router.dart';
import '../providers/auth_provider.dart';
import '../../domain/states/auth_state.dart';
import '../../domain/entities/app_user.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigationScheduled = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), _resolveNavigation);
  }

  void _resolveNavigation() {
    if (_navigationScheduled || !mounted) return;
    _navigationScheduled = true;

    final authState = ref.read(authNotifierProvider);

    if (authState is AuthStateInitial || authState is AuthStateLoading) {
      _listenForReady();
      return;
    }
    _navigate(authState);
  }

  void _listenForReady() {
    late final ProviderSubscription sub;
    sub = ref.listenManual<AuthState>(authNotifierProvider, (_, next) {
      if (next is! AuthStateInitial && next is! AuthStateLoading) {
        sub.close();
        if (mounted) _navigate(next);
      }
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && !_navigationScheduled) {
        sub.close();
        context.go(AppRoutes.login);
      }
    });
  }

  void _navigate(AuthState state) {
    if (!mounted) return;
    state.when(
      initial: () => context.go(AppRoutes.login),
      loading: () => context.go(AppRoutes.login),
      onboardingIncomplete: () => context.go(AppRoutes.onboarding),
      unauthenticated: () => context.go(AppRoutes.login),
      sessionExpired: () => context.go(AppRoutes.login),
      emailVerificationPending: (_) => context.go(AppRoutes.verifyEmail),
      authenticated: (user) {
        if (user.role == UserRole.admin) {
          context.go(AppRoutes.adminDashboard);
        } else if (user.role == UserRole.security) {
          context.go(AppRoutes.securityDashboard);
        } else {
          context.go(AppRoutes.home);
        }
      },
      error: (_) => context.go(AppRoutes.login),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    size: 50,
                    color: AppColors.primary,
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  curve: Curves.easeOutBack,
                ),

            const SizedBox(height: 24),

            const Text(
              'CAMPULSE',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ).animate(delay: 300.ms).fadeIn().slideY(begin: 0.2),

            const SizedBox(height: 8),

            const Text(
              'Advanced Campus Safety',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ).animate(delay: 500.ms).fadeIn(),

            const SizedBox(height: 64),

            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ).animate(delay: 800.ms).fadeIn(),
          ],
        ),
      ),
    );
  }
}
