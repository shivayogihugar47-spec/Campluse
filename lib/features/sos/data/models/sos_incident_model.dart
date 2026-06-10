import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/sos_incident.dart';

class SosIncidentModel extends SosIncident {
  SosIncidentModel({
    required super.incidentId,
    required super.studentId,
    required super.studentName,
    required super.usn,
    required super.email,
    required super.emergencyType,
    required super.status,
    super.location,
    super.assignedResponderId,
    super.isSilentMode,
    super.priority,
    super.escalatedToAll,
    required super.createdAt,
    required super.updatedAt,
    super.resolvedAt,
  });

  factory SosIncidentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SosIncidentModel(
      incidentId: doc.id,
      studentId: data['studentId'] ?? '',
      studentName: data['studentName'] ?? '',
      usn: data['usn'] ?? '',
      email: data['email'] ?? '',
      emergencyType: data['emergencyType'] ?? 'general',
      status: SosState.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => SosState.active,
      ),
      location: data['location'] as GeoPoint?,
      assignedResponderId: data['assignedResponderId'],
      isSilentMode: data['isSilentMode'] ?? false,
      priority: data['priority'] ?? 'P3',
      escalatedToAll: data['escalatedToAll'] ?? false,
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
      updatedAt: data['updatedAt'] != null ? (data['updatedAt'] as Timestamp).toDate() : DateTime.now(),
      resolvedAt: data['resolvedAt'] != null 
          ? (data['resolvedAt'] as Timestamp).toDate() 
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'usn': usn,
      'email': email,
      'emergencyType': emergencyType,
      'status': status.name,
      'location': location,
      'assignedResponderId': assignedResponderId,
      'isSilentMode': isSilentMode,
      'priority': priority,
      'escalatedToAll': escalatedToAll,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }
}

class SosTrackingLocationModel extends SosTrackingLocation {
  SosTrackingLocationModel({
    required super.latitude,
    required super.longitude,
    super.speed,
    required super.timestamp,
  });

  factory SosTrackingLocationModel.fromMap(Map<String, dynamic> data) {
    return SosTrackingLocationModel(
      latitude: data['latitude'] ?? 0.0,
      longitude: data['longitude'] ?? 0.0,
      speed: data['speed'],
      timestamp: data['timestamp'] != null ? (data['timestamp'] as Timestamp).toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'speed': speed,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
