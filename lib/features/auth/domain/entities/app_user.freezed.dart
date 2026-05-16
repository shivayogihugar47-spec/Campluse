// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppUser {

 String get uid;// ── Identity ─────────────────────────────────────────────────────────
 String get email; String get normalizedEmail; String get institutionalDomain; String get studentId;// ── Profile ───────────────────────────────────────────────────────────
 String get fullName; String get usn; String get department; String get year; String get bloodGroup; String get emergencyContact;// ── Classification ────────────────────────────────────────────────────
 UserRole get role; ResidenceType get residenceType;// ── Verification & Status ─────────────────────────────────────────────
 bool get emailVerified; bool get verificationCompleted; bool get profileCompleted;// ── Timestamps ────────────────────────────────────────────────────────
@DateTimeConverter() DateTime? get createdAt;@DateTimeConverter() DateTime? get updatedAt;// ── Future: push, offline, campus ─────────────────────────────────────
 String? get pushToken;// reserved for notification module
 String? get campusId;
/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUserCopyWith<AppUser> get copyWith => _$AppUserCopyWithImpl<AppUser>(this as AppUser, _$identity);

  /// Serializes this AppUser to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUser&&(identical(other.uid, uid) || other.uid == uid)&&(identical(other.email, email) || other.email == email)&&(identical(other.normalizedEmail, normalizedEmail) || other.normalizedEmail == normalizedEmail)&&(identical(other.institutionalDomain, institutionalDomain) || other.institutionalDomain == institutionalDomain)&&(identical(other.studentId, studentId) || other.studentId == studentId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.usn, usn) || other.usn == usn)&&(identical(other.department, department) || other.department == department)&&(identical(other.year, year) || other.year == year)&&(identical(other.bloodGroup, bloodGroup) || other.bloodGroup == bloodGroup)&&(identical(other.emergencyContact, emergencyContact) || other.emergencyContact == emergencyContact)&&(identical(other.role, role) || other.role == role)&&(identical(other.residenceType, residenceType) || other.residenceType == residenceType)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.verificationCompleted, verificationCompleted) || other.verificationCompleted == verificationCompleted)&&(identical(other.profileCompleted, profileCompleted) || other.profileCompleted == profileCompleted)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.pushToken, pushToken) || other.pushToken == pushToken)&&(identical(other.campusId, campusId) || other.campusId == campusId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,uid,email,normalizedEmail,institutionalDomain,studentId,fullName,usn,department,year,bloodGroup,emergencyContact,role,residenceType,emailVerified,verificationCompleted,profileCompleted,createdAt,updatedAt,pushToken,campusId]);

@override
String toString() {
  return 'AppUser(uid: $uid, email: $email, normalizedEmail: $normalizedEmail, institutionalDomain: $institutionalDomain, studentId: $studentId, fullName: $fullName, usn: $usn, department: $department, year: $year, bloodGroup: $bloodGroup, emergencyContact: $emergencyContact, role: $role, residenceType: $residenceType, emailVerified: $emailVerified, verificationCompleted: $verificationCompleted, profileCompleted: $profileCompleted, createdAt: $createdAt, updatedAt: $updatedAt, pushToken: $pushToken, campusId: $campusId)';
}


}

/// @nodoc
abstract mixin class $AppUserCopyWith<$Res>  {
  factory $AppUserCopyWith(AppUser value, $Res Function(AppUser) _then) = _$AppUserCopyWithImpl;
@useResult
$Res call({
 String uid, String email, String normalizedEmail, String institutionalDomain, String studentId, String fullName, String usn, String department, String year, String bloodGroup, String emergencyContact, UserRole role, ResidenceType residenceType, bool emailVerified, bool verificationCompleted, bool profileCompleted,@DateTimeConverter() DateTime? createdAt,@DateTimeConverter() DateTime? updatedAt, String? pushToken, String? campusId
});




}
/// @nodoc
class _$AppUserCopyWithImpl<$Res>
    implements $AppUserCopyWith<$Res> {
  _$AppUserCopyWithImpl(this._self, this._then);

  final AppUser _self;
  final $Res Function(AppUser) _then;

/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? uid = null,Object? email = null,Object? normalizedEmail = null,Object? institutionalDomain = null,Object? studentId = null,Object? fullName = null,Object? usn = null,Object? department = null,Object? year = null,Object? bloodGroup = null,Object? emergencyContact = null,Object? role = null,Object? residenceType = null,Object? emailVerified = null,Object? verificationCompleted = null,Object? profileCompleted = null,Object? createdAt = freezed,Object? updatedAt = freezed,Object? pushToken = freezed,Object? campusId = freezed,}) {
  return _then(_self.copyWith(
uid: null == uid ? _self.uid : uid // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,normalizedEmail: null == normalizedEmail ? _self.normalizedEmail : normalizedEmail // ignore: cast_nullable_to_non_nullable
as String,institutionalDomain: null == institutionalDomain ? _self.institutionalDomain : institutionalDomain // ignore: cast_nullable_to_non_nullable
as String,studentId: null == studentId ? _self.studentId : studentId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,usn: null == usn ? _self.usn : usn // ignore: cast_nullable_to_non_nullable
as String,department: null == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as String,bloodGroup: null == bloodGroup ? _self.bloodGroup : bloodGroup // ignore: cast_nullable_to_non_nullable
as String,emergencyContact: null == emergencyContact ? _self.emergencyContact : emergencyContact // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as UserRole,residenceType: null == residenceType ? _self.residenceType : residenceType // ignore: cast_nullable_to_non_nullable
as ResidenceType,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,verificationCompleted: null == verificationCompleted ? _self.verificationCompleted : verificationCompleted // ignore: cast_nullable_to_non_nullable
as bool,profileCompleted: null == profileCompleted ? _self.profileCompleted : profileCompleted // ignore: cast_nullable_to_non_nullable
as bool,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pushToken: freezed == pushToken ? _self.pushToken : pushToken // ignore: cast_nullable_to_non_nullable
as String?,campusId: freezed == campusId ? _self.campusId : campusId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppUser].
extension AppUserPatterns on AppUser {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppUser value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppUser() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppUser value)  $default,){
final _that = this;
switch (_that) {
case _AppUser():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppUser value)?  $default,){
final _that = this;
switch (_that) {
case _AppUser() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String uid,  String email,  String normalizedEmail,  String institutionalDomain,  String studentId,  String fullName,  String usn,  String department,  String year,  String bloodGroup,  String emergencyContact,  UserRole role,  ResidenceType residenceType,  bool emailVerified,  bool verificationCompleted,  bool profileCompleted, @DateTimeConverter()  DateTime? createdAt, @DateTimeConverter()  DateTime? updatedAt,  String? pushToken,  String? campusId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppUser() when $default != null:
return $default(_that.uid,_that.email,_that.normalizedEmail,_that.institutionalDomain,_that.studentId,_that.fullName,_that.usn,_that.department,_that.year,_that.bloodGroup,_that.emergencyContact,_that.role,_that.residenceType,_that.emailVerified,_that.verificationCompleted,_that.profileCompleted,_that.createdAt,_that.updatedAt,_that.pushToken,_that.campusId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String uid,  String email,  String normalizedEmail,  String institutionalDomain,  String studentId,  String fullName,  String usn,  String department,  String year,  String bloodGroup,  String emergencyContact,  UserRole role,  ResidenceType residenceType,  bool emailVerified,  bool verificationCompleted,  bool profileCompleted, @DateTimeConverter()  DateTime? createdAt, @DateTimeConverter()  DateTime? updatedAt,  String? pushToken,  String? campusId)  $default,) {final _that = this;
switch (_that) {
case _AppUser():
return $default(_that.uid,_that.email,_that.normalizedEmail,_that.institutionalDomain,_that.studentId,_that.fullName,_that.usn,_that.department,_that.year,_that.bloodGroup,_that.emergencyContact,_that.role,_that.residenceType,_that.emailVerified,_that.verificationCompleted,_that.profileCompleted,_that.createdAt,_that.updatedAt,_that.pushToken,_that.campusId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String uid,  String email,  String normalizedEmail,  String institutionalDomain,  String studentId,  String fullName,  String usn,  String department,  String year,  String bloodGroup,  String emergencyContact,  UserRole role,  ResidenceType residenceType,  bool emailVerified,  bool verificationCompleted,  bool profileCompleted, @DateTimeConverter()  DateTime? createdAt, @DateTimeConverter()  DateTime? updatedAt,  String? pushToken,  String? campusId)?  $default,) {final _that = this;
switch (_that) {
case _AppUser() when $default != null:
return $default(_that.uid,_that.email,_that.normalizedEmail,_that.institutionalDomain,_that.studentId,_that.fullName,_that.usn,_that.department,_that.year,_that.bloodGroup,_that.emergencyContact,_that.role,_that.residenceType,_that.emailVerified,_that.verificationCompleted,_that.profileCompleted,_that.createdAt,_that.updatedAt,_that.pushToken,_that.campusId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppUser extends AppUser {
  const _AppUser({required this.uid, required this.email, required this.normalizedEmail, required this.institutionalDomain, required this.studentId, required this.fullName, required this.usn, required this.department, required this.year, required this.bloodGroup, required this.emergencyContact, this.role = UserRole.student, this.residenceType = ResidenceType.dayScholar, this.emailVerified = false, this.verificationCompleted = false, this.profileCompleted = false, @DateTimeConverter() this.createdAt, @DateTimeConverter() this.updatedAt, this.pushToken, this.campusId}): super._();
  factory _AppUser.fromJson(Map<String, dynamic> json) => _$AppUserFromJson(json);

@override final  String uid;
// ── Identity ─────────────────────────────────────────────────────────
@override final  String email;
@override final  String normalizedEmail;
@override final  String institutionalDomain;
@override final  String studentId;
// ── Profile ───────────────────────────────────────────────────────────
@override final  String fullName;
@override final  String usn;
@override final  String department;
@override final  String year;
@override final  String bloodGroup;
@override final  String emergencyContact;
// ── Classification ────────────────────────────────────────────────────
@override@JsonKey() final  UserRole role;
@override@JsonKey() final  ResidenceType residenceType;
// ── Verification & Status ─────────────────────────────────────────────
@override@JsonKey() final  bool emailVerified;
@override@JsonKey() final  bool verificationCompleted;
@override@JsonKey() final  bool profileCompleted;
// ── Timestamps ────────────────────────────────────────────────────────
@override@DateTimeConverter() final  DateTime? createdAt;
@override@DateTimeConverter() final  DateTime? updatedAt;
// ── Future: push, offline, campus ─────────────────────────────────────
@override final  String? pushToken;
// reserved for notification module
@override final  String? campusId;

/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppUserCopyWith<_AppUser> get copyWith => __$AppUserCopyWithImpl<_AppUser>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppUserToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppUser&&(identical(other.uid, uid) || other.uid == uid)&&(identical(other.email, email) || other.email == email)&&(identical(other.normalizedEmail, normalizedEmail) || other.normalizedEmail == normalizedEmail)&&(identical(other.institutionalDomain, institutionalDomain) || other.institutionalDomain == institutionalDomain)&&(identical(other.studentId, studentId) || other.studentId == studentId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.usn, usn) || other.usn == usn)&&(identical(other.department, department) || other.department == department)&&(identical(other.year, year) || other.year == year)&&(identical(other.bloodGroup, bloodGroup) || other.bloodGroup == bloodGroup)&&(identical(other.emergencyContact, emergencyContact) || other.emergencyContact == emergencyContact)&&(identical(other.role, role) || other.role == role)&&(identical(other.residenceType, residenceType) || other.residenceType == residenceType)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.verificationCompleted, verificationCompleted) || other.verificationCompleted == verificationCompleted)&&(identical(other.profileCompleted, profileCompleted) || other.profileCompleted == profileCompleted)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.pushToken, pushToken) || other.pushToken == pushToken)&&(identical(other.campusId, campusId) || other.campusId == campusId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,uid,email,normalizedEmail,institutionalDomain,studentId,fullName,usn,department,year,bloodGroup,emergencyContact,role,residenceType,emailVerified,verificationCompleted,profileCompleted,createdAt,updatedAt,pushToken,campusId]);

@override
String toString() {
  return 'AppUser(uid: $uid, email: $email, normalizedEmail: $normalizedEmail, institutionalDomain: $institutionalDomain, studentId: $studentId, fullName: $fullName, usn: $usn, department: $department, year: $year, bloodGroup: $bloodGroup, emergencyContact: $emergencyContact, role: $role, residenceType: $residenceType, emailVerified: $emailVerified, verificationCompleted: $verificationCompleted, profileCompleted: $profileCompleted, createdAt: $createdAt, updatedAt: $updatedAt, pushToken: $pushToken, campusId: $campusId)';
}


}

/// @nodoc
abstract mixin class _$AppUserCopyWith<$Res> implements $AppUserCopyWith<$Res> {
  factory _$AppUserCopyWith(_AppUser value, $Res Function(_AppUser) _then) = __$AppUserCopyWithImpl;
@override @useResult
$Res call({
 String uid, String email, String normalizedEmail, String institutionalDomain, String studentId, String fullName, String usn, String department, String year, String bloodGroup, String emergencyContact, UserRole role, ResidenceType residenceType, bool emailVerified, bool verificationCompleted, bool profileCompleted,@DateTimeConverter() DateTime? createdAt,@DateTimeConverter() DateTime? updatedAt, String? pushToken, String? campusId
});




}
/// @nodoc
class __$AppUserCopyWithImpl<$Res>
    implements _$AppUserCopyWith<$Res> {
  __$AppUserCopyWithImpl(this._self, this._then);

  final _AppUser _self;
  final $Res Function(_AppUser) _then;

/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? uid = null,Object? email = null,Object? normalizedEmail = null,Object? institutionalDomain = null,Object? studentId = null,Object? fullName = null,Object? usn = null,Object? department = null,Object? year = null,Object? bloodGroup = null,Object? emergencyContact = null,Object? role = null,Object? residenceType = null,Object? emailVerified = null,Object? verificationCompleted = null,Object? profileCompleted = null,Object? createdAt = freezed,Object? updatedAt = freezed,Object? pushToken = freezed,Object? campusId = freezed,}) {
  return _then(_AppUser(
uid: null == uid ? _self.uid : uid // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,normalizedEmail: null == normalizedEmail ? _self.normalizedEmail : normalizedEmail // ignore: cast_nullable_to_non_nullable
as String,institutionalDomain: null == institutionalDomain ? _self.institutionalDomain : institutionalDomain // ignore: cast_nullable_to_non_nullable
as String,studentId: null == studentId ? _self.studentId : studentId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,usn: null == usn ? _self.usn : usn // ignore: cast_nullable_to_non_nullable
as String,department: null == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as String,bloodGroup: null == bloodGroup ? _self.bloodGroup : bloodGroup // ignore: cast_nullable_to_non_nullable
as String,emergencyContact: null == emergencyContact ? _self.emergencyContact : emergencyContact // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as UserRole,residenceType: null == residenceType ? _self.residenceType : residenceType // ignore: cast_nullable_to_non_nullable
as ResidenceType,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,verificationCompleted: null == verificationCompleted ? _self.verificationCompleted : verificationCompleted // ignore: cast_nullable_to_non_nullable
as bool,profileCompleted: null == profileCompleted ? _self.profileCompleted : profileCompleted // ignore: cast_nullable_to_non_nullable
as bool,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pushToken: freezed == pushToken ? _self.pushToken : pushToken // ignore: cast_nullable_to_non_nullable
as String?,campusId: freezed == campusId ? _self.campusId : campusId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
