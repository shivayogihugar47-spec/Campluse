import 'package:cloud_firestore/cloud_firestore.dart';

enum SosState {
  idle,
  holding,
  awaitingSimulation,
  countdown,
  sending,
  active,
  responderAssigned,
  resolved,
  cancelled,
  error
}

class SosIncident {
  final String incidentId;
  final String studentId;
  final String studentName;
  final String usn;
  final String email;
  final String emergencyType;
  final SosState status;
  final GeoPoint? location;
  final String? assignedResponderId;
  final bool isSilentMode;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? resolvedAt;

  SosIncident({
    required this.incidentId,
    required this.studentId,
    required this.studentName,
    required this.usn,
    required this.email,
    required this.emergencyType,
    required this.status,
    this.location,
    this.assignedResponderId,
    this.isSilentMode = false,
    required this.createdAt,
    required this.updatedAt,
    this.resolvedAt,
  });

  SosIncident copyWith({
    SosState? status,
    GeoPoint? location,
    String? assignedResponderId,
    DateTime? updatedAt,
    DateTime? resolvedAt,
  }) {
    return SosIncident(
      incidentId: incidentId,
      studentId: studentId,
      studentName: studentName,
      usn: usn,
      email: email,
      emergencyType: emergencyType,
      status: status ?? this.status,
      location: location ?? this.location,
      assignedResponderId: assignedResponderId ?? this.assignedResponderId,
      isSilentMode: isSilentMode,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}

class SosTrackingLocation {
  final double latitude;
  final double longitude;
  final double? speed;
  final DateTime timestamp;

  SosTrackingLocation({
    required this.latitude,
    required this.longitude,
    this.speed,
    required this.timestamp,
  });
}
