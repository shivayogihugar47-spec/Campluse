import 'package:firebase_auth/firebase_auth.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AuthFailure  — structured, typed failure object
//
// The raw Firebase error codes are internal implementation details.
// They must NEVER surface to the UI as-is.
// AuthFailureMapper converts them into typed AuthFailure values whose
// [message] is safe, institutional, and human-readable.
// ─────────────────────────────────────────────────────────────────────────────
class AuthFailure implements Exception {
  final String code;      // internal code for logging / analytics
  final String message;   // user-facing institutional message

  const AuthFailure({required this.code, required this.message});

  @override
  String toString() => 'AuthFailure[$code]: $message';
}

// ─────────────────────────────────────────────────────────────────────────────
// AuthFailureMapper
//
// Single responsibility: convert thrown exceptions → AuthFailure.
// This file owns every string that appears in an auth error dialog.
// ─────────────────────────────────────────────────────────────────────────────
class AuthFailureMapper {
  const AuthFailureMapper._();

  static AuthFailure fromFirebaseAuthException(FirebaseAuthException e) {
    switch (e.code) {
      // ── Registration ──────────────────────────────────────────────────
      case 'email-already-in-use':
        return const AuthFailure(
          code: 'email-already-in-use',
          message: 'An institutional account with this email already exists. '
              'Please sign in instead.',
        );
      case 'invalid-email':
        return const AuthFailure(
          code: 'invalid-email',
          message: 'The email address format is invalid.',
        );
      case 'weak-password':
        return const AuthFailure(
          code: 'weak-password',
          message: 'Password security requirements not met. '
              'Use at least 8 characters with letters and numbers.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          code: 'operation-not-allowed',
          message: 'Registration is temporarily unavailable. '
              'Please contact the campus administrator.',
        );

      // ── Sign-in ───────────────────────────────────────────────────────
      case 'user-not-found':
        return const AuthFailure(
          code: 'user-not-found',
          message: 'No institutional account found with this email. '
              'Please register first.',
        );
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthFailure(
          code: 'invalid-credential',
          message: 'Unable to sign in with the provided credentials. '
              'Please verify your email and password.',
        );
      case 'user-disabled':
        return const AuthFailure(
          code: 'user-disabled',
          message: 'This account has been suspended. '
              'Contact the campus administrator.',
        );

      // ── Rate-limiting ─────────────────────────────────────────────────
      case 'too-many-requests':
        return const AuthFailure(
          code: 'too-many-requests',
          message: 'Too many sign-in attempts detected. '
              'Please wait a few minutes and try again.',
        );

      // ── Network ───────────────────────────────────────────────────────
      case 'network-request-failed':
        return const AuthFailure(
          code: 'network-request-failed',
          message: 'Network connection failed. '
              'Check your internet connection and try again.',
        );

      // ── Verification ─────────────────────────────────────────────────
      case 'missing-email':
        return const AuthFailure(
          code: 'missing-email',
          message: 'No email address is associated with this session.',
        );

      // ── Session ───────────────────────────────────────────────────────
      case 'requires-recent-login':
        return const AuthFailure(
          code: 'requires-recent-login',
          message: 'Your session has expired for security. Please sign in again.',
        );

      default:
        return AuthFailure(
          code: e.code,
          message: 'An unexpected authentication error occurred. '
              'Please try again or contact support. [${e.code}]',
        );
    }
  }

  /// Maps any generic exception (network timeouts, Firestore errors, etc.)
  static AuthFailure fromGenericException(Object e) {
    if (e is FirebaseAuthException) {
      return fromFirebaseAuthException(e);
    }
    if (e is AuthFailure) return e;
    return AuthFailure(
      code: 'unknown',
      message: 'An unexpected error occurred. Please try again. [$e]',
    );
  }
}
