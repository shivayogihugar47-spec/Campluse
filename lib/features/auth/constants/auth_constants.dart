/// All authentication-related constants in one governed location.
/// Adding a new institution requires only editing [InstitutionConfig].
/// UI and validators read from here — they never own domain knowledge.
class AuthConstants {
  // ─── Resend cooldown ────────────────────────────────────────────────────
  static const int resendEmailCooldownSeconds = 60;

  // ─── Password policy ────────────────────────────────────────────────────
  static const int minPasswordLength = 8;

  // ─── Session ────────────────────────────────────────────────────────────
  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyLastVerificationSent = 'last_verification_sent';

  // ─── Firestore collections ───────────────────────────────────────────────
  static const String usersCollection = 'users';
  static const String respondersCollection = 'responders';
  static const String adminsCollection = 'admins';
}

/// Describes one institution's valid email structure.
///
/// [subdomain]  — required prefix before the base domain  (e.g. "students")
/// [baseDomain] — root domain of the institution          (e.g. "git.edu")
/// [studentIdPattern] — regex capturing the local-part   (e.g. USN format)
/// [campusName] — human-readable institution label
///
/// Email must match: <studentId>@<subdomain>.<baseDomain>
class InstitutionConfig {
  final String campusName;
  final String subdomain;
  final String baseDomain;
  final RegExp studentIdPattern;

  const InstitutionConfig({
    required this.campusName,
    required this.subdomain,
    required this.baseDomain,
    required this.studentIdPattern,
  });

  String get fullDomain => '$subdomain.$baseDomain';
}

/// Registry of every approved institution.
/// Add rows here to support additional campuses — no other file changes needed.
class InstitutionRegistry {
  static final List<InstitutionConfig> institutions = [
    InstitutionConfig(
      campusName: 'KLSGIT',
      subdomain: 'students',
      baseDomain: 'git.edu',
      // Pattern: 2-digit year + 1 uppercase letter + 4 digits  e.g. 35L0053
      studentIdPattern: RegExp(r'^\d{2}[A-Z]\d{4}$', caseSensitive: false),
    ),
    InstitutionConfig(
      campusName: 'IIT Bombay',
      subdomain: 'iitb',
      baseDomain: 'ac.in',
      // Pattern: lowercase roll — e.g. 24b030123
      studentIdPattern: RegExp(r'^\d{2}[bBmMpP]\d{6}$', caseSensitive: false),
    ),
    InstitutionConfig(
      campusName: 'NITK Surathkal',
      subdomain: 'nitk',
      baseDomain: 'edu.in',
      studentIdPattern: RegExp(r'^\d{2}[A-Z]{2}\d{3}[A-Z]{2}\d{3}$', caseSensitive: false),
    ),
    InstitutionConfig(
      campusName: 'KLSGIT Admin',
      subdomain: 'admin',
      baseDomain: 'git.edu',
      studentIdPattern: RegExp(r'^[a-zA-Z0-9._-]+$', caseSensitive: false),
    ),
    InstitutionConfig(
      campusName: 'KLSGIT Safety',
      subdomain: 'saftey',
      baseDomain: 'git.edu',
      studentIdPattern: RegExp(r'^[a-zA-Z0-9._-]+$', caseSensitive: false),
    ),
    // ── Gmail — any gmail.com address is accepted ──────────────────────────
    InstitutionConfig(
      campusName: 'Gmail',
      subdomain: 'gmail',
      baseDomain: 'com',
      studentIdPattern: RegExp(r'^[a-zA-Z0-9._%+\-]+$', caseSensitive: false),
    ),
  ];

  /// Returns the matching config for a fully-qualified domain, or null.
  static InstitutionConfig? findByDomain(String fullDomain) {
    try {
      return institutions.firstWhere(
        (c) => c.fullDomain == fullDomain.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }
}
