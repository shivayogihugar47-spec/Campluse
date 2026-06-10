import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../services/auth_failure_mapper.dart';
import '../../../../core/constants/app_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AuthRepositoryImpl  (Data Layer)
//
// This is the ONLY file that imports Firebase packages.
// All raw Firebase exceptions are caught here and re-thrown as typed
// AuthFailure objects — the Domain + Presentation layers stay clean.
// ─────────────────────────────────────────────────────────────────────────────
class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthRepositoryImpl(this._auth, this._firestore);

  // ── Helpers ───────────────────────────────────────────────────────────────
  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection(AppConstants.usersCollection);

  // ── Reactive stream ───────────────────────────────────────────────────────
  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ── Read ──────────────────────────────────────────────────────────────────
  @override
  Future<AppUser?> getCurrentUserData(String uid) async {
    try {
      final doc = await _usersCol.doc(uid).get();
      if (!doc.exists || doc.data() == null) return null;
      return AppUser.fromJson(doc.data()!);
    } catch (e) {
      throw AuthFailureMapper.fromGenericException(e);
    }
  }

  // ── Sign-in ───────────────────────────────────────────────────────────────
  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuthException(e);
    }
  }

  // ── Registration ──────────────────────────────────────────────────────────
  @override
  Future<void> signUp({
    required AppUser user,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: user.normalizedEmail,
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthFailure(
          code: 'null-user',
          message: 'Account creation failed. Please try again.',
        );
      }

      // Determine role based on email/domain
      UserRole finalRole = UserRole.student;
      bool skipVerification = false;

      if (user.normalizedEmail == 'admin@admin.git.edu') {
        finalRole = UserRole.admin;
        skipVerification = true;
      } else if (user.normalizedEmail.endsWith('@saftey.git.edu')) {
        finalRole = UserRole.security;
        skipVerification = true;
      }

      final now = DateTime.now();
      final persistedUser = user.copyWith(
        uid: firebaseUser.uid,
        role: finalRole,
        emailVerified: skipVerification,
        verificationCompleted: skipVerification,
        createdAt: now,
        updatedAt: now,
      );

      await _usersCol.doc(firebaseUser.uid).set(persistedUser.toJson());

      // Only send verification if not skipped
      if (!skipVerification) {
        await firebaseUser.sendEmailVerification();
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuthException(e);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailureMapper.fromGenericException(e);
    }
  }

  // ── Sign-out ──────────────────────────────────────────────────────────────
  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuthException(e);
    }
  }

  // ── Password reset ────────────────────────────────────────────────────────
  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email.trim().toLowerCase(),
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuthException(e);
    }
  }

  // ── Verification email ────────────────────────────────────────────────────
  @override
  Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthFailure(
          code: 'no-session',
          message: 'No active session. Please sign in again.',
        );
      }
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuthException(e);
    } on AuthFailure {
      rethrow;
    }
  }

  // ── Refresh + check verification ──────────────────────────────────────────
  @override
  Future<bool> refreshAndCheckVerification() async {
    try {
      await _auth.currentUser?.reload();
      final verified = _auth.currentUser?.emailVerified ?? false;

      // Mirror the verified flag to Firestore so security rules can use it.
      if (verified && _auth.currentUser != null) {
        await _usersCol.doc(_auth.currentUser!.uid).update({
          'emailVerified': true,
          'verificationCompleted': true,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      }
      return verified;
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuthException(e);
    }
  }

  // ── Profile update ────────────────────────────────────────────────────────
  @override
  Future<void> updateUserFields(String uid, Map<String, dynamic> fields) async {
    try {
      await _usersCol.doc(uid).update({
        ...fields,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw AuthFailureMapper.fromGenericException(e);
    }
  }
}
