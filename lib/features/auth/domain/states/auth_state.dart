import 'package:freezed_annotation/freezed_annotation.dart';
import '../entities/app_user.dart';
import '../../services/auth_failure_mapper.dart';

part 'auth_state.freezed.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AuthStatus — exhaustive sealed enum
//
// Every possible lifecycle position of the auth session is captured here.
// The UI switches on this — no boolean flags, no nullable checks scattered
// across multiple files.
// ─────────────────────────────────────────────────────────────────────────────
enum AuthStatus {
  /// App is cold-starting; Firebase auth not yet hydrated.
  initial,

  /// An async operation is in-flight (sign-in, register, reload…).
  loading,

  /// Firebase user present + email verified + Firestore profile loaded.
  authenticated,

  /// No Firebase session.
  unauthenticated,

  /// Firebase session exists but email link not yet clicked.
  emailVerificationPending,

  /// First-run; SharedPreferences onboarding flag not set.
  onboardingIncomplete,

  /// Firebase session existed but was invalidated (token expiry).
  sessionExpired,

  /// A terminal failure — [AuthState.failure] carries the details.
  error,
}

// ─────────────────────────────────────────────────────────────────────────────
// AuthState  — Immutable Freezed union
//
// Why a Freezed union instead of a single class with nullable fields?
//  • Every state is self-documenting — the type tells you everything.
//  • Pattern-matching (when/maybeWhen) is exhaustive and compiler-checked.
//  • No accidental null-access: authenticated.user is non-nullable.
//  • Copying is trivial via generated copyWith.
// ─────────────────────────────────────────────────────────────────────────────
@freezed
abstract class AuthState with _$AuthState {
  const AuthState._();

  // ── Cold-start placeholder ────────────────────────────────────────────
  const factory AuthState.initial() = AuthStateInitial;

  // ── In-flight async op ────────────────────────────────────────────────
  const factory AuthState.loading() = AuthStateLoading;

  // ── Fully signed-in, verified, profile loaded ─────────────────────────
  const factory AuthState.authenticated({
    required AppUser user,
  }) = AuthStateAuthenticated;

  // ── No active session ─────────────────────────────────────────────────
  const factory AuthState.unauthenticated() = AuthStateUnauthenticated;

  // ── Signed up but verification email not clicked ───────────────────────
  const factory AuthState.emailVerificationPending({
    required String email,    // shown on the verification screen
  }) = AuthStateEmailVerificationPending;

  // ── App installed but onboarding slides not completed ─────────────────
  const factory AuthState.onboardingIncomplete() = AuthStateOnboardingIncomplete;

  // ── Firebase session expired mid-session ──────────────────────────────
  const factory AuthState.sessionExpired() = AuthStateSessionExpired;

  // ── Hard failure with typed AuthFailure ───────────────────────────────
  const factory AuthState.error({
    required AuthFailure failure,
  }) = AuthStateError;
}

// ─────────────────────────────────────────────────────────────────────────────
// Convenience extension on AuthState
// Keeps widgets clean — no nested when() calls for basic queries.
// ─────────────────────────────────────────────────────────────────────────────
extension AuthStateX on AuthState {
  bool get isLoading => this is AuthStateLoading;
  bool get isAuthenticated => this is AuthStateAuthenticated;

  AppUser? get currentUser =>
      maybeWhen(authenticated: (u) => u, orElse: () => null);

  AuthStatus get status => when(
        initial: () => AuthStatus.initial,
        loading: () => AuthStatus.loading,
        authenticated: (_) => AuthStatus.authenticated,
        unauthenticated: () => AuthStatus.unauthenticated,
        emailVerificationPending: (_) => AuthStatus.emailVerificationPending,
        onboardingIncomplete: () => AuthStatus.onboardingIncomplete,
        sessionExpired: () => AuthStatus.sessionExpired,
        error: (_) => AuthStatus.error,
      );
}
