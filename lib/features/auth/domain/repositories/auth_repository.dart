import 'package:firebase_auth/firebase_auth.dart';
import '../entities/app_user.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AuthRepository interface  (Domain Layer)
//
// The UI and controllers depend ONLY on this abstract contract.
// Firebase, REST, or any other backend can be swapped in the Data Layer
// without touching a single line of presentation code.
// ─────────────────────────────────────────────────────────────────────────────
abstract class AuthRepository {
  // ── Reactive auth stream ─────────────────────────────────────────────────
  /// Raw Firebase user stream — drives the router notifier.
  Stream<User?> get authStateChanges;

  // ── Session hydration ────────────────────────────────────────────────────
  /// Fetches the Firestore AppUser document for [uid].
  /// Returns null if the document does not yet exist.
  Future<AppUser?> getCurrentUserData(String uid);

  // ── Auth operations ──────────────────────────────────────────────────────
  /// Sign in with email + password.
  /// Throws [AuthFailure] on any error.
  Future<void> signIn({required String email, required String password});

  /// Create Firebase Auth account, persist Firestore document, send verification.
  /// [user] must have all required profile fields populated.
  Future<void> signUp({required AppUser user, required String password});

  /// Sign out the current session and clear any cached tokens.
  Future<void> signOut();

  // ── Password recovery ────────────────────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email);

  // ── Email verification ───────────────────────────────────────────────────
  /// Re-send the verification email to the currently signed-in user.
  Future<void> sendEmailVerification();

  /// Reload the Firebase user and return whether email is now verified.
  Future<bool> refreshAndCheckVerification();

  // ── Profile management ───────────────────────────────────────────────────
  /// Merge [fields] into the Firestore user document atomically.
  Future<void> updateUserFields(String uid, Map<String, dynamic> fields);
}
