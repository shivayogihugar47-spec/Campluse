import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/states/auth_state.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

// ── Screen imports ────────────────────────────────────────────────────────────
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/verification_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/sos/presentation/screens/sos_screen.dart';
import '../../features/sos/presentation/screens/active_emergency_screen.dart';
import '../../features/sos/presentation/screens/emergency_resolved_screen.dart';
import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/security/presentation/screens/security_dashboard_screen.dart';
import '../../features/security/presentation/screens/responder_tracking_screen.dart';
import '../../features/map/presentation/screens/campus_map_screen.dart';
import '../../features/map/presentation/screens/safe_route_screen.dart';
import '../../features/map/presentation/screens/crowd_heatmap_screen.dart';
import '../../features/auth/domain/entities/app_user.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AppRoutes — named constants prevent magic-string typos
// ─────────────────────────────────────────────────────────────────────────────
abstract class AppRoutes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const profile = '/profile';
  static const sos = '/sos';
  static const activeEmergency = '/active-emergency';
  static const emergencyResolved = '/emergency-resolved';
  static const adminDashboard = '/admin-dashboard';
  static const securityDashboard = '/security-dashboard';
  static const responderTracking = '/responder-tracking/:id';
  static const map = '/map';
  static const safeRoute = '/safe-route';
  static const crowdHeatmap = '/crowd-heatmap';
}

// ─────────────────────────────────────────────────────────────────────────────
// RouterNotifier
//
// Bridges Riverpod → GoRouter's refreshListenable.
// Watches authNotifierProvider: any AuthState change triggers a re-evaluation
// of the redirect guard — keeping the router and auth state in lock-step.
// ─────────────────────────────────────────────────────────────────────────────
class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    // Listen to the typed AuthState — not the raw Firebase stream.
    _ref.listen<AuthState>(authNotifierProvider, (_, __) {
      notifyListeners();
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// routerProvider
//
// Guard logic (redirect):
//  AuthState.initial/loading → splash (show animated logo, wait for hydration)
//  AuthState.onboardingIncomplete → onboarding
//  AuthState.unauthenticated / sessionExpired → login
//  AuthState.emailVerificationPending → verify-email
//  AuthState.authenticated → home  (or wherever they were going)
//  AuthState.error → login  (safe fallback; controller shows error snackbar)
//
// Splash is deliberately excluded from the redirect loop — it initiates
// routing itself after displaying the animation.
// ─────────────────────────────────────────────────────────────────────────────
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: RouterNotifier(ref),
    redirect: (context, routerState) {
      final authState = ref.read(authNotifierProvider);
      final location = routerState.matchedLocation;

      // ── Splash is self-managing ──────────────────────────────────────────
      if (location == AppRoutes.splash) return null;

      // ── Public-only routes (reachable only when unauthenticated) ─────────
      final isPublicRoute = {
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
        AppRoutes.onboarding,
      }.contains(location);

      return authState.when(
        // Still cold-starting → go to splash to show hydration animation
        initial: () => AppRoutes.splash,
        loading: () {
          if (isPublicRoute) return null;
          return AppRoutes.splash;
        },

        onboardingIncomplete: () {
          if (location == AppRoutes.onboarding) return null;
          return AppRoutes.onboarding;
        },

        unauthenticated: () {
          if (location == AppRoutes.onboarding) return AppRoutes.login;
          if (isPublicRoute) return null;
          return AppRoutes.login;
        },

        sessionExpired: () => AppRoutes.login,

        emailVerificationPending: (_) {
          if (location == AppRoutes.verifyEmail) return null;
          return AppRoutes.verifyEmail;
        },

        authenticated: (user) {
          // Prevent authenticated users from landing on auth screens
          if (isPublicRoute || location == AppRoutes.verifyEmail) {
            // Role-based redirection for the initial landing
            if (user.role == UserRole.admin) return AppRoutes.adminDashboard;
            if (user.role == UserRole.security) return AppRoutes.securityDashboard;
            return AppRoutes.home;
          }
          
          // Cross-role protection (Optional: prevent students from hitting admin routes)
          if (location == AppRoutes.adminDashboard && user.role != UserRole.admin) return AppRoutes.home;
          if (location == AppRoutes.securityDashboard && user.role != UserRole.security) return AppRoutes.home;
          
          // Proactive role redirection from Home
          if (location == AppRoutes.home && user.role == UserRole.admin) return AppRoutes.adminDashboard;
          if (location == AppRoutes.home && user.role == UserRole.security) return AppRoutes.securityDashboard;
          
          return null; // Allow access to protected routes
        },

        error: (_) {
          if (isPublicRoute) return null;
          return AppRoutes.login;
        },
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (_, __) => const VerificationScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.sos,
        builder: (_, __) => const SosScreen(),
      ),
      GoRoute(
        path: AppRoutes.activeEmergency,
        builder: (_, __) => const ActiveEmergencyScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergencyResolved,
        builder: (_, __) => const EmergencyResolvedScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminDashboard,
        builder: (_, __) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.securityDashboard,
        builder: (_, __) => const SecurityDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.responderTracking,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return ResponderTrackingScreen(incidentId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.map,
        builder: (_, __) => const CampusMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.safeRoute,
        builder: (_, __) => const SafeRouteScreen(),
      ),
      GoRoute(
        path: AppRoutes.crowdHeatmap,
        builder: (_, __) => const CrowdHeatmapScreen(),
      ),
    ],
  );
});
