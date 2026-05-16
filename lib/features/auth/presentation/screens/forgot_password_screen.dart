import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/auth_widgets.dart';
import '../providers/auth_provider.dart';
import '../../domain/states/auth_state.dart';
import '../../services/institution_email_validator_service.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _submitted = false;
  String _submittedEmail = '';
  String _errorMessage = '';

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;

    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      next.whenOrNull(
        unauthenticated: () {
          if (!_submitted) {
            setState(() {
              _submitted = true;
              _submittedEmail = (_formKey.currentState?.fields['email']?.value as String?) ?? '';
            });
          }
        },
        error: (failure) => setState(() => _errorMessage = failure.message),
      );
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: _submitted
                  ? _SuccessState(email: _submittedEmail)
                  : _FormState(
                      formKey: _formKey,
                      isLoading: isLoading,
                      errorMessage: _errorMessage,
                      onDismissError: () => setState(() => _errorMessage = ''),
                      onSubmit: _submit,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    setState(() => _errorMessage = '');
    if (!(_formKey.currentState?.saveAndValidate() ?? false)) return;
    final email = (_formKey.currentState!.value['email'] as String).trim().toLowerCase();
    ref.read(authNotifierProvider.notifier).sendPasswordReset(email);
  }
}

class _FormState extends StatelessWidget {
  final GlobalKey<FormBuilderState> formKey;
  final bool isLoading;
  final String errorMessage;
  final VoidCallback onDismissError;
  final VoidCallback onSubmit;

  const _FormState({
    required this.formKey,
    required this.isLoading,
    required this.errorMessage,
    required this.onDismissError,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: const Icon(LucideIcons.key, size: 36, color: AppColors.primary),
        ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.8, 0.8)),

        const SizedBox(height: 32),

        const Text(
          'Reset Password',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
          textAlign: TextAlign.center,
        ).animate(delay: 100.ms).fadeIn().slideY(begin: 0.1),

        const SizedBox(height: 12),

        const Text(
          'We will send a secure link to your institutional email to reset your credentials.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.5, fontWeight: FontWeight.w500),
          textAlign: TextAlign.center,
        ).animate(delay: 200.ms).fadeIn(),

        const SizedBox(height: 40),

        AuthErrorBanner(message: errorMessage, onDismiss: onDismissError),
        if (errorMessage.isNotEmpty) const SizedBox(height: 16),

        FormBuilder(
          key: formKey,
          child: FormBuilderTextField(
            name: 'email',
            decoration: InputDecoration(
              labelText: 'Institutional Email',
              prefixIcon: const Icon(LucideIcons.mail, size: 18),
              filled: true,
              fillColor: AppColors.scaffoldBackground,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            enabled: !isLoading,
            validator: (val) => InstitutionEmailValidatorService.formValidator(val),
          ),
        ).animate(delay: 300.ms).fadeIn().slideY(begin: 0.1),

        const SizedBox(height: 32),

        CampulseButton(
          label: 'Send Recovery Link',
          onPressed: onSubmit,
          isLoading: isLoading,
          icon: LucideIcons.send,
        ).animate(delay: 400.ms).fadeIn().slideY(begin: 0.1),
      ],
    );
  }
}

class _SuccessState extends StatelessWidget {
  final String email;
  const _SuccessState({required this.email});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('success'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: const Icon(LucideIcons.mailCheck, size: 36, color: AppColors.success),
        ).animate().scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack).fadeIn(),

        const SizedBox(height: 32),

        const Text(
          'Check Your Inbox',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 12),

        Text(
          'A recovery link has been sent to\n$email\n\nPlease follow the link to reset your password.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.5, fontWeight: FontWeight.w500),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 48),

        CampulseButton(
          label: 'Back to Sign In',
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
