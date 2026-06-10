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
  final String priority; // P1=Critical, P2=High, P3=Medium, P4=Low
  final bool escalatedToAll; // true when escalation timer fired with no ACK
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
    this.priority = 'P3',
    this.escalatedToAll = false,
    required this.createdAt,
    required this.updatedAt,
    this.resolvedAt,
  });

  SosIncident copyWith({
    SosState? status,
    GeoPoint? location,
    String? assignedResponderId,
    String? priority,
    bool? escalatedToAll,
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
      priority: priority ?? this.priority,
      escalatedToAll: escalatedToAll ?? this.escalatedToAll,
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
