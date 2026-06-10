import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/states/auth_state.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../services/auth_failure_mapper.dart';
import '../../services/institution_email_validator_service.dart';
import '../../../../core/storage/storage_service.dart';
import '../../../../core/constants/app_constants.dart';

// ── Infrastructure providers ────────────────────────────────────────────────
final firebaseAuthProvider =
    Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);

final firestoreProvider =
    Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.read(firebaseAuthProvider),
    ref.read(firestoreProvider),
  );
});

// Raw Firebase stream — drives RouterNotifier
final firebaseAuthStreamProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

// ─────────────────────────────────────────────────────────────────────────────
// AuthNotifier  — Orchestration Controller
// ─────────────────────────────────────────────────────────────────────────────
class AuthNotifier extends Notifier<AuthState> {
  StreamSubscription<User?>? _authSub;

  @override
  AuthState build() {
    _hydrate();
    ref.onDispose(() => _authSub?.cancel());
    return const AuthState.initial();
  }

  // ── Hydration ─────────────────────────────────────────────────────────────
  void _hydrate() {
    final repo = ref.read(authRepositoryProvider);
    _authSub = repo.authStateChanges.listen(
      _handleAuthUser,
      onError: (e) {
        state = AuthState.error(
          failure: AuthFailureMapper.fromGenericException(e),
        );
      },
    );
  }

  Future<void> _handleAuthUser(User? firebaseUser) async {
    final storage = ref.read(storageServiceProvider);
    final onboarded = storage.getBool(AppConstants.keyOnboardingComplete);

    if (!onboarded) {
      state = const AuthState.onboardingIncomplete();
      return;
    }

    if (firebaseUser == null) {
      state = const AuthState.unauthenticated();
      return;
    }

    if (!firebaseUser.emailVerified && 
        firebaseUser.email != 'admin@admin.git.edu' && 
        !(firebaseUser.email ?? '').endsWith('@saftey.git.edu')) {
      state = AuthState.emailVerificationPending(
        email: firebaseUser.email ?? '',
      );
      return;
    }

    try {
      final appUser = await ref
          .read(authRepositoryProvider)
          .getCurrentUserData(firebaseUser.uid);
      if (appUser == null) {
        state = const AuthState.unauthenticated();
        return;
      }
      state = AuthState.authenticated(user: appUser);
    } catch (e) {
      state = AuthState.error(
        failure: AuthFailureMapper.fromGenericException(e),
      );
    }
  }

  // ── Sign-in ───────────────────────────────────────────────────────────────
  Future<void> signIn({required String email, required String password}) async {
    state = const AuthState.loading();
    
    // ── Direct Admin Login Bypass (With Real Firebase Session) ──────────
    if (email.trim().toLowerCase() == 'admin@admin.git.edu' && password == 'adminstud') {
      try {
        final repo = ref.read(authRepositoryProvider);
        
        // Try signing in normally first
        try {
          // Attempt to sign in
          await repo.signIn(email: email, password: password);
        } catch (e) {
          // If sign in fails, it might not exist yet
          final adminUser = AppUser(
            uid: '', 
            email: email,
            normalizedEmail: email,
            institutionalDomain: 'admin.git.edu',
            studentId: 'ADMIN',
            fullName: 'Dean of Students',
            usn: 'ADMIN001',
            department: 'Administration',
            year: 'N/A',
            bloodGroup: 'N/A',
            emergencyContact: '000-000-0000',
            role: UserRole.admin,
            profileCompleted: true,
            verificationCompleted: true,
            createdAt: DateTime.now(),
          );
          await repo.signUp(user: adminUser, password: password);
        }

        // FORCE SYNC: Even if they were signed in, ensure the document exists with correct role
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          final adminSync = AppUser(
            uid: currentUser.uid,
            email: currentUser.email ?? email,
            normalizedEmail: currentUser.email ?? email,
            institutionalDomain: 'admin.git.edu',
            studentId: 'ADMIN',
            fullName: 'Dean of Students',
            usn: 'ADMIN001',
            department: 'Administration',
            year: 'N/A',
            bloodGroup: 'N/A',
            emergencyContact: '000-000-0000',
            role: UserRole.admin,
            profileCompleted: true,
            verificationCompleted: true,
            createdAt: DateTime.now(),
          );
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .set(adminSync.toJson(), SetOptions(merge: true));
          await _handleAuthUser(currentUser);
        }
        return; 
      } catch (e) {
        state = AuthState.error(failure: AuthFailureMapper.fromGenericException(e));
        return;
      }
    }

    // ── Direct Security Guard Login Bypass (With Real Firebase Session) ──────────
    if (email.trim().toLowerCase() == 'security@saftey.git.edu' && password == 'securityguard') {
      try {
        final repo = ref.read(authRepositoryProvider);
        
        try {
          await repo.signIn(email: email, password: password);
        } catch (e) {
          final securityUser = AppUser(
            uid: '', 
            email: email,
            normalizedEmail: email,
            institutionalDomain: 'saftey.git.edu',
            studentId: 'GUARD1',
            fullName: 'Officer Vikram (G1)',
            usn: 'GUARD001',
            department: 'Campus Security',
            year: 'N/A',
            bloodGroup: 'O+',
            emergencyContact: '911',
            role: UserRole.security,
            profileCompleted: true,
            verificationCompleted: true,
            createdAt: DateTime.now(),
          );
          await repo.signUp(user: securityUser, password: password);
        }

        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          final securitySync = AppUser(
            uid: currentUser.uid,
            email: currentUser.email ?? email,
            normalizedEmail: currentUser.email ?? email,
            institutionalDomain: 'saftey.git.edu',
            studentId: 'GUARD1',
            fullName: 'Officer Vikram (G1)',
            usn: 'GUARD001',
            department: 'Campus Security',
            year: 'N/A',
            bloodGroup: 'O+',
            emergencyContact: '911',
            role: UserRole.security,
            profileCompleted: true,
            verificationCompleted: true,
            createdAt: DateTime.now(),
          );
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .set(securitySync.toJson(), SetOptions(merge: true));
          await _handleAuthUser(currentUser);
        }
        return; 
      } catch (e) {
        state = AuthState.error(failure: AuthFailureMapper.fromGenericException(e));
        return;
      }
    }

    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password);
    } on AuthFailure catch (f) {
      state = AuthState.error(failure: f);
    } catch (e) {
      state = AuthState.error(
          failure: AuthFailureMapper.fromGenericException(e));
    }
  }

  // ── Registration ──────────────────────────────────────────────────────────
  Future<void> register({
    required AppUser user,
    required String password,
  }) async {
    state = const AuthState.loading();
    try {
      final result = InstitutionEmailValidatorService.validate(user.email);
      if (!result.isValid) {
        state = AuthState.error(
          failure: AuthFailure(
            code: 'invalid-institutional-email',
            message: result.error!,
          ),
        );
        return;
      }
      await ref
          .read(authRepositoryProvider)
          .signUp(user: user, password: password);
    } on AuthFailure catch (f) {
      state = AuthState.error(failure: f);
    } catch (e) {
      state = AuthState.error(
          failure: AuthFailureMapper.fromGenericException(e));
    }
  }

  // ── Verification refresh ──────────────────────────────────────────────────
  Future<bool> refreshVerification() async {
    state = const AuthState.loading();
    try {
      final verified =
          await ref.read(authRepositoryProvider).refreshAndCheckVerification();
      if (verified) {
        final firebaseUser =
            await ref.read(authRepositoryProvider).authStateChanges.first;
        await _handleAuthUser(firebaseUser);
      } else {
        state = const AuthState.emailVerificationPending(email: '');
      }
      return verified;
    } on AuthFailure catch (f) {
      state = AuthState.error(failure: f);
      return false;
    }
  }

  // ── Resend verification ───────────────────────────────────────────────────
  Future<void> resendVerificationEmail() async {
    try {
      await ref.read(authRepositoryProvider).sendEmailVerification();
    } on AuthFailure catch (f) {
      state = AuthState.error(failure: f);
    }
  }

  // ── Password reset ────────────────────────────────────────────────────────
  Future<void> sendPasswordReset(String email) async {
    state = const AuthState.loading();
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      state = const AuthState.unauthenticated();
    } on AuthFailure catch (f) {
      state = AuthState.error(failure: f);
    }
  }

  // ── Sign-out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    state = const AuthState.loading();
    try {
      await ref.read(authRepositoryProvider).signOut();
      state = const AuthState.unauthenticated();
    } on AuthFailure catch (f) {
      state = AuthState.error(failure: f);
    }
  }

  // ── Onboarding complete ───────────────────────────────────────────────────
  Future<void> completeOnboarding() async {
    await ref
        .read(storageServiceProvider)
        .setBool(AppConstants.keyOnboardingComplete, true);

    // Instead of waiting for a stream event (which might not fire if state
    // hasn't changed), we manually trigger evaluation with current user.
    final firebaseUser = ref.read(firebaseAuthProvider).currentUser;
    await _handleAuthUser(firebaseUser);
  }
}

// ── Exported providers ────────────────────────────────────────────────────────

final authNotifierProvider =
    NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

final currentAppUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authNotifierProvider).currentUser;
});

final authIsLoadingProvider = Provider<bool>((ref) {
  return ref.watch(authNotifierProvider).isLoading;
});
