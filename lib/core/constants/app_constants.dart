/// Centralized application-wide constants.
/// Auth-specific constants live in features/auth/constants/auth_constants.dart
class AppConstants {
  // ── App identity ─────────────────────────────────────────────────────────
  static const String appName    = 'CAMPULSE';
  static const String appTagline = 'Campus Safety Platform';
  static const String appVersion = '1.0.0';

  // ── Onboarding storage key (shared with AuthConstants for DRY read) ───────
  static const String keyOnboardingComplete = 'onboarding_complete';

  // ── Firestore collections ─────────────────────────────────────────────────
  static const String usersCollection      = 'users';
  static const String respondersCollection = 'responders';
  static const String adminsCollection     = 'admins';
  // Future emergency modules:
  static const String incidentsCollection  = 'incidents';
  static const String alertsCollection     = 'alerts';
}
