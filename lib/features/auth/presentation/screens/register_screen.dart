import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/auth_widgets.dart';
import '../providers/auth_provider.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/states/auth_state.dart';
import '../../services/institution_email_validator_service.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _errorMessage = '';

  static const _departments = [
    'Computer Science & Engineering',
    'Information Science & Engineering',
    'Electronics & Communication',
    'Mechanical Engineering',
    'Civil Engineering',
    'Electrical & Electronics',
    'Artificial Intelligence & ML',
    'Data Science',
  ];
  static const _years = ['1st Year', '2nd Year', '3rd Year', '4th Year'];
  static const _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
  static const _residenceTypes = ['Hostel', 'Day Scholar', 'PG / Rental'];

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;

    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      next.whenOrNull(error: (failure) => setState(() => _errorMessage = failure.message));
    });

    return LoadingOverlay(
      isLoading: isLoading,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(LucideIcons.arrowLeft, color: AppColors.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: const Text('Create Account', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 18)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(color: AppColors.borderLight, height: 1),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: FormBuilder(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthErrorBanner(
                    message: _errorMessage,
                    onDismiss: () => setState(() => _errorMessage = ''),
                  ),
                  if (_errorMessage.isNotEmpty) const SizedBox(height: 16),

                  const SectionLabel('Personal Details'),
                  FormBuilderTextField(
                    name: 'fullName',
                    decoration: _buildInputDecoration('Full Name', LucideIcons.user),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    enabled: !isLoading,
                    validator: FormBuilderValidators.compose([
                      FormBuilderValidators.required(errorText: 'Full name is required.'),
                      FormBuilderValidators.minLength(3, errorText: 'Enter your full name.'),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FormBuilderTextField(
                          name: 'usn',
                          decoration: _buildInputDecoration('USN / ID', LucideIcons.badgeCheck),
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          enabled: !isLoading,
                          validator: FormBuilderValidators.required(errorText: 'ID is required.'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FormBuilderDropdown<String>(
                          name: 'bloodGroup',
                          decoration: _buildInputDecoration('Blood', LucideIcons.droplet),
                          enabled: !isLoading,
                          items: _bloodGroups.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                          validator: FormBuilderValidators.required(errorText: 'Required.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FormBuilderTextField(
                    name: 'emergencyContact',
                    decoration: _buildInputDecoration('Emergency Contact Number', LucideIcons.phone),
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    enabled: !isLoading,
                    validator: FormBuilderValidators.compose([
                      FormBuilderValidators.required(errorText: 'Required.'),
                      FormBuilderValidators.minLength(10, errorText: 'Invalid number.'),
                    ]),
                  ),

                  const SizedBox(height: 32),
                  const SectionLabel('Academic Details'),
                  FormBuilderDropdown<String>(
                    name: 'department',
                    decoration: _buildInputDecoration('Department', LucideIcons.bookOpen),
                    enabled: !isLoading,
                    items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 13)))).toList(),
                    validator: FormBuilderValidators.required(errorText: 'Select department.'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FormBuilderDropdown<String>(
                          name: 'year',
                          decoration: _buildInputDecoration('Year', LucideIcons.calendar),
                          enabled: !isLoading,
                          items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                          validator: FormBuilderValidators.required(errorText: 'Required.'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FormBuilderDropdown<String>(
                          name: 'residenceType',
                          decoration: _buildInputDecoration('Residence', LucideIcons.home),
                          enabled: !isLoading,
                          items: _residenceTypes.map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 13)))).toList(),
                          validator: FormBuilderValidators.required(errorText: 'Required.'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),
                  const SectionLabel('Login Credentials'),
                  FormBuilderTextField(
                    name: 'email',
                    decoration: _buildInputDecoration('Institutional Email', LucideIcons.mail).copyWith(
                      helperText: 'Must be your official college email.',
                      helperStyle: const TextStyle(fontSize: 11),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    enabled: !isLoading,
                    validator: (val) => InstitutionEmailValidatorService.formValidator(val),
                  ),
                  const SizedBox(height: 16),
                  FormBuilderTextField(
                    name: 'password',
                    obscureText: _obscurePassword,
                    decoration: _buildInputDecoration('Password', LucideIcons.lock).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff, size: 20, color: AppColors.textMuted),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    textInputAction: TextInputAction.next,
                    enabled: !isLoading,
                    validator: FormBuilderValidators.compose([
                      FormBuilderValidators.required(errorText: 'Required.'),
                      FormBuilderValidators.minLength(8, errorText: 'Min 8 chars.'),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  FormBuilderTextField(
                    name: 'confirmPassword',
                    obscureText: _obscureConfirmPassword,
                    decoration: _buildInputDecoration('Confirm Password', LucideIcons.lock).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_obscureConfirmPassword ? LucideIcons.eye : LucideIcons.eyeOff, size: 20, color: AppColors.textMuted),
                        onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      ),
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    enabled: !isLoading,
                    validator: (val) {
                      final password = _formKey.currentState?.fields['password']?.value as String?;
                      if (val == null || val.isEmpty) return 'Please confirm.';
                      if (val != password) return 'Passwords mismatch.';
                      return null;
                    },
                  ),

                  const SizedBox(height: 48),
                  CampulseButton(
                    label: 'Create Account',
                    onPressed: _submit,
                    isLoading: isLoading,
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Already have an account? ', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                      GestureDetector(
                        onTap: isLoading ? null : () => context.pop(),
                        child: const Text('Sign In', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w600),
      prefixIcon: Icon(icon, color: AppColors.textMuted, size: 18),
      filled: true,
      fillColor: AppColors.scaffoldBackground,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  void _submit() {
    setState(() => _errorMessage = '');
    if (!(_formKey.currentState?.saveAndValidate() ?? false)) return;

    final v = _formKey.currentState!.value;
    final email = (v['email'] as String).trim().toLowerCase();

    final validationResult = InstitutionEmailValidatorService.validate(email);

    final residenceStr = v['residenceType'] as String;
    final residenceType = residenceStr == 'Hostel'
        ? ResidenceType.hostel
        : residenceStr == 'PG / Rental'
            ? ResidenceType.pg
            : ResidenceType.dayScholar;

    final user = AppUser(
      uid: '',
      email: email,
      normalizedEmail: validationResult.normalizedEmail ?? email,
      institutionalDomain: validationResult.domain ?? '',
      studentId: validationResult.studentId ?? '',
      fullName: (v['fullName'] as String).trim(),
      usn: (v['usn'] as String).trim().toUpperCase(),
      department: v['department'] as String,
      year: v['year'] as String,
      bloodGroup: v['bloodGroup'] as String,
      emergencyContact: v['emergencyContact'] as String,
      residenceType: residenceType,
    );

    ref.read(authNotifierProvider.notifier).register(user: user, password: v['password'] as String);
  }
}
