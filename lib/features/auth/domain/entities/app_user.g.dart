// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppUser _$AppUserFromJson(Map<String, dynamic> json) => _AppUser(
  uid: json['uid'] as String,
  email: json['email'] as String,
  normalizedEmail: json['normalizedEmail'] as String,
  institutionalDomain: json['institutionalDomain'] as String,
  studentId: json['studentId'] as String,
  fullName: json['fullName'] as String,
  usn: json['usn'] as String,
  department: json['department'] as String,
  year: json['year'] as String,
  bloodGroup: json['bloodGroup'] as String,
  emergencyContact: json['emergencyContact'] as String,
  role:
      $enumDecodeNullable(_$UserRoleEnumMap, json['role']) ?? UserRole.student,
  residenceType:
      $enumDecodeNullable(_$ResidenceTypeEnumMap, json['residenceType']) ??
      ResidenceType.dayScholar,
  emailVerified: json['emailVerified'] as bool? ?? false,
  verificationCompleted: json['verificationCompleted'] as bool? ?? false,
  profileCompleted: json['profileCompleted'] as bool? ?? false,
  createdAt: const DateTimeConverter().fromJson(json['createdAt']),
  updatedAt: const DateTimeConverter().fromJson(json['updatedAt']),
  pushToken: json['pushToken'] as String?,
  campusId: json['campusId'] as String?,
);

Map<String, dynamic> _$AppUserToJson(_AppUser instance) => <String, dynamic>{
  'uid': instance.uid,
  'email': instance.email,
  'normalizedEmail': instance.normalizedEmail,
  'institutionalDomain': instance.institutionalDomain,
  'studentId': instance.studentId,
  'fullName': instance.fullName,
  'usn': instance.usn,
  'department': instance.department,
  'year': instance.year,
  'bloodGroup': instance.bloodGroup,
  'emergencyContact': instance.emergencyContact,
  'role': _$UserRoleEnumMap[instance.role]!,
  'residenceType': _$ResidenceTypeEnumMap[instance.residenceType]!,
  'emailVerified': instance.emailVerified,
  'verificationCompleted': instance.verificationCompleted,
  'profileCompleted': instance.profileCompleted,
  'createdAt': const DateTimeConverter().toJson(instance.createdAt),
  'updatedAt': const DateTimeConverter().toJson(instance.updatedAt),
  'pushToken': instance.pushToken,
  'campusId': instance.campusId,
};

const _$UserRoleEnumMap = {
  UserRole.student: 'student',
  UserRole.responder: 'responder',
  UserRole.admin: 'admin',
  UserRole.coordinator: 'coordinator',
  UserRole.security: 'security',
};

const _$ResidenceTypeEnumMap = {
  ResidenceType.hostel: 'hostel',
  ResidenceType.dayScholar: 'dayScholar',
  ResidenceType.pg: 'pg',
};
