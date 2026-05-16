import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/auth_widgets.dart';
import '../providers/auth_provider.dart';

import '../../domain/states/auth_state.dart';
import '../../constants/auth_constants.dart';

class VerificationScreen extends ConsumerStatefulWidget {
  const VerificationScreen({super.key});

  @override
  ConsumerState<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends ConsumerState<VerificationScreen> {
  bool _isChecking = false;
  bool _isResending = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  String _errorMessage = '';
  String _successMessage = '';

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() {
      _cooldownSeconds = AuthConstants.resendEmailCooldownSeconds;
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _cooldownSeconds--;
        if (_cooldownSeconds <= 0) {
          t.cancel();
          _cooldownSeconds = 0;
        }
      });
    });
  }

  Future<void> _checkVerification() async {
    setState(() {
      _isChecking = true;
      _errorMessage = '';
      _successMessage = '';
    });
    try {
      final verified = await ref.read(authNotifierProvider.notifier).refreshVerification();
      if (mounted && !verified) {
        setState(() {
          _successMessage = '';
          _errorMessage = 'Email not yet verified. Please check your inbox.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _resendVerification() async {
    if (_cooldownSeconds > 0 || _isResending) return;
    setState(() {
      _isResending = true;
      _errorMessage = '';
      _successMessage = '';
    });
    try {
      await ref.read(authNotifierProvider.notifier).resendVerificationEmail();
      if (mounted) {
        setState(() => _successMessage = 'Verification link resent successfully.');
        _startCooldown();
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Resend failed. Try again later.');
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final pendingEmail = authState is AuthStateEmailVerificationPending ? authState.email : 'your institutional email';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
            icon: const Icon(LucideIcons.logOut, size: 16, color: AppColors.textSecondary),
            label: const Text('Sign Out', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(LucideIcons.mail, size: 40, color: AppColors.primary),
              ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack),

              const SizedBox(height: 32),

              const Text(
                'Verify Email',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                textAlign: TextAlign.center,
              ).animate(delay: 150.ms).fadeIn().slideY(begin: 0.1),

              const SizedBox(height: 12),

              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.5, fontWeight: FontWeight.w500),
                  children: [
                    const TextSpan(text: 'We sent a secure link to\n'),
                    TextSpan(text: pendingEmail, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                    const TextSpan(text: '\n\nPlease click the link to activate your account.'),
                  ],
                ),
              ).animate(delay: 300.ms).fadeIn(),

              const SizedBox(height: 48),

              if (_errorMessage.isNotEmpty) ...[
                AuthErrorBanner(message: _errorMessage, onDismiss: () => setState(() => _errorMessage = '')),
                const SizedBox(height: 16),
              ],
              if (_successMessage.isNotEmpty) ...[
                _SuccessBanner(message: _successMessage),
                const SizedBox(height: 16),
              ],

              CampulseButton(
                label: 'Confirm Verification',
                onPressed: _isChecking ? null : _checkVerification,
                isLoading: _isChecking,
              ),

              const SizedBox(height: 16),

              CampulseOutlinedButton(
                label: _cooldownSeconds > 0 ? 'Resend in ${_cooldownSeconds}s' : 'Resend Link',
                onPressed: _cooldownSeconds > 0 || _isResending ? null : _resendVerification,
                isLoading: _isResending,
              ),

              const SizedBox(height: 32),

              const Text(
                "Can't find it? Check your spam folder.",
                style: TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessBanner extends StatelessWidget {
  final String message;
  const _SuccessBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.checkCircle2, color: AppColors.success, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: const TextStyle(color: AppColors.success, fontSize: 14, fontWeight: FontWeight.w600))),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.1);
  }
}
