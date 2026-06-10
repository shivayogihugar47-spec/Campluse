import '../constants/auth_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Value object returned by every validation call.
// Immutable — callers inspect fields, they do not mutate state here.
// ─────────────────────────────────────────────────────────────────────────────
class InstitutionValidationResult {
  final bool isValid;
  final String? studentId;        // extracted local-part, if valid
  final String? normalizedEmail;  // lowercased, trimmed canonical form
  final String? domain;           // full domain e.g. students.git.edu
  final String? campusName;       // human label e.g. "KLSGIT"
  final String? error;            // user-facing failure reason

  const InstitutionValidationResult._({
    required this.isValid,
    this.studentId,
    this.normalizedEmail,
    this.domain,
    this.campusName,
    this.error,
  });

  factory InstitutionValidationResult.valid({
    required String studentId,
    required String normalizedEmail,
    required String domain,
    required String campusName,
  }) =>
      InstitutionValidationResult._(
        isValid: true,
        studentId: studentId,
        normalizedEmail: normalizedEmail,
        domain: domain,
        campusName: campusName,
      );

  factory InstitutionValidationResult.invalid(String reason) =>
      InstitutionValidationResult._(isValid: false, error: reason);

  @override
  String toString() => isValid
      ? 'Valid[$campusName | $studentId @ $domain]'
      : 'Invalid[$error]';
}

// ─────────────────────────────────────────────────────────────────────────────
// Institutional Email Validator Service
//
// Responsibilities
//   1. Normalise raw input (trim, lowercase)
//   2. Structural format check  (<local>@<domain>)
//   3. Domain registry lookup   (InstitutionRegistry)
//   4. Student-ID pattern match (per-institution regex)
//   5. Return typed result — never throws, never touches UI
//
// Future multi-college expansion: add rows to InstitutionRegistry only.
// ─────────────────────────────────────────────────────────────────────────────
class InstitutionEmailValidatorService {
  const InstitutionEmailValidatorService._();

  /// Primary validation entry-point used by validators and controllers.
  static InstitutionValidationResult validate(String? rawEmail) {
    if (rawEmail == null || rawEmail.trim().isEmpty) {
      return InstitutionValidationResult.invalid('Email address is required.');
    }

    final email = _normalize(rawEmail);

    // ── 1. Basic structural check ──────────────────────────────────────────
    if (!email.contains('@')) {
      return InstitutionValidationResult.invalid(
          'Enter a valid email address.');
    }

    final parts = email.split('@');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return InstitutionValidationResult.invalid(
          'Enter a valid email address.');
    }

    final localPart = parts[0];
    final domain = parts[1];

    // ── 2. Registry lookup ─────────────────────────────────────────────────
    final config = InstitutionRegistry.findByDomain(domain);
    final campusName = config?.campusName ?? 'Citizen Network';

    // ── 3. Student-ID validation (only enforced for known institutional subdomains) ──
    if (config != null && 
        config.fullDomain != 'gmail.com' && 
        config.fullDomain != 'saftey.git.edu' && 
        config.fullDomain != 'admin.git.edu') {
      if (!config.studentIdPattern.hasMatch(localPart)) {
        return InstitutionValidationResult.invalid(
            'The student ID format in your email is not recognised. '
            'Expected format: ${_buildFormatHint(config.campusName)}');
      }
    }

    return InstitutionValidationResult.valid(
      studentId: localPart,
      normalizedEmail: email,
      domain: domain,
      campusName: campusName,
    );
  }

  // ── Convenience wrapper for FormBuilder validators ───────────────────────
  /// Returns null (valid) or an error string (invalid).
  static String? formValidator(String? value) {
    final result = validate(value);
    return result.isValid ? null : result.error;
  }

  // ── Private helpers ───────────────────────────────────────────────────────
  static String _normalize(String email) => email.trim().toLowerCase();

  static String _buildFormatHint(String campus) {
    switch (campus) {
      case 'KLSGIT':
        return '35L0053@students.git.edu';
      case 'IIT Bombay':
        return '24b030123@iitb.ac.in';
      default:
        return 'yourId@subdomain.institution.edu';
    }
  }
}
