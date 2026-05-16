import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_user.freezed.dart';
part 'app_user.g.dart';

/// Supported platform roles.
/// Adding a new role (e.g. [securityOfficer]) only requires adding an enum
/// value — no scattered string comparisons anywhere.
enum UserRole {
  @JsonValue('student') student,
  @JsonValue('responder') responder,
  @JsonValue('admin') admin,
  @JsonValue('coordinator') coordinator,
  @JsonValue('security') security,
}

/// Residence classification used for emergency triage.
enum ResidenceType {
  @JsonValue('hostel') hostel,
  @JsonValue('dayScholar') dayScholar,
  @JsonValue('pg') pg,
}

// ─────────────────────────────────────────────────────────────────────────────
// AppUser  — Immutable domain entity (Freezed)
//
// Design notes:
//  • [studentId]           — extracted and validated local-part of email
//  • [normalizedEmail]     — canonical lowercase form (stored + indexed)
//  • [institutionalDomain] — full domain for multi-campus queries
//  • [verificationCompleted] — distinct from Firebase's emailVerified;
//    allows us to track our own confirmation step separately.
//  • Future fields (pushToken, offlineSyncedAt, campusId) can be added
//    without breaking existing documents — Freezed defaults handle that.
// ─────────────────────────────────────────────────────────────────────────────
@freezed
abstract class AppUser with _$AppUser {
  const AppUser._();

  const factory AppUser({
    required String uid,

    // ── Identity ─────────────────────────────────────────────────────────
    required String email,
    required String normalizedEmail,
    required String institutionalDomain,
    required String studentId,

    // ── Profile ───────────────────────────────────────────────────────────
    required String fullName,
    required String usn,
    required String department,
    required String year,
    required String bloodGroup,
    required String emergencyContact,

    // ── Classification ────────────────────────────────────────────────────
    @Default(UserRole.student) UserRole role,
    @Default(ResidenceType.dayScholar) ResidenceType residenceType,

    // ── Verification & Status ─────────────────────────────────────────────
    @Default(false) bool emailVerified,
    @Default(false) bool verificationCompleted,
    @Default(false) bool profileCompleted,

    // ── Timestamps ────────────────────────────────────────────────────────
    @DateTimeConverter() DateTime? createdAt,
    @DateTimeConverter() DateTime? updatedAt,

    // ── Future: push, offline, campus ─────────────────────────────────────
    String? pushToken,         // reserved for notification module
    String? campusId,          // reserved for multi-campus support
  }) = _AppUser;

  factory AppUser.fromJson(Map<String, dynamic> json) =>
      _$AppUserFromJson(json);
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom Firestore Timestamp ↔ DateTime converter
// Firestore returns Timestamps; json_serializable uses DateTime.
// This bridges the gap without a runtime cast exception.
// ─────────────────────────────────────────────────────────────────────────────
class DateTimeConverter implements JsonConverter<DateTime?, dynamic> {
  const DateTimeConverter();

  @override
  DateTime? fromJson(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    // Firestore Timestamp has a toDate() method
    if (value.runtimeType.toString().contains('Timestamp')) {
      return (value as dynamic).toDate() as DateTime;
    }
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  dynamic toJson(DateTime? date) => date?.toIso8601String();
}
