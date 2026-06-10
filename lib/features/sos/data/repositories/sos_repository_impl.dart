import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/sos_incident.dart';
import '../../domain/repositories/sos_repository.dart';
import '../models/sos_incident_model.dart';

class SosRepositoryImpl implements SosRepository {
  final FirebaseFirestore _firestore;

  SosRepositoryImpl(this._firestore);

  @override
  Future<String> createIncident(SosIncident incident) async {
    final model = SosIncidentModel(
      incidentId: '',
      studentId: incident.studentId,
      studentName: incident.studentName,
      usn: incident.usn,
      email: incident.email,
      emergencyType: incident.emergencyType,
      status: incident.status,
      location: incident.location,
      isSilentMode: incident.isSilentMode,
      createdAt: incident.createdAt,
      updatedAt: incident.updatedAt,
    );

    final docRef = await _firestore.collection('sos_incidents').add(model.toFirestore());
    return docRef.id;
  }

  @override
  Stream<SosIncident?> watchIncident(String incidentId) {
    return _firestore
        .collection('sos_incidents')
        .doc(incidentId)
        .snapshots()
        .map((doc) => doc.exists ? SosIncidentModel.fromFirestore(doc) : null);
  }

  @override
  Future<void> updateIncidentStatus(String incidentId, SosState status) {
    return _firestore.collection('sos_incidents').doc(incidentId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
      if (status == SosState.resolved) 'resolvedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateLiveLocation(String incidentId, SosTrackingLocation location) {
    final model = SosTrackingLocationModel(
      latitude: location.latitude,
      longitude: location.longitude,
      speed: location.speed,
      timestamp: location.timestamp,
    );

    return _firestore
        .collection('sos_tracking')
        .doc(incidentId)
        .collection('locations')
        .add(model.toMap());
  }

  @override
  Stream<List<SosTrackingLocation>> watchTrackingLocations(String incidentId) {
    return _firestore
        .collection('sos_tracking')
        .doc(incidentId)
        .collection('locations')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SosTrackingLocationModel.fromMap(doc.data()))
            .toList());
  }

  @override
  Future<void> updateResponderLiveLocation(String incidentId, SosTrackingLocation location) {
    final model = SosTrackingLocationModel(
      latitude: location.latitude,
      longitude: location.longitude,
      speed: location.speed,
      timestamp: location.timestamp,
    );

    return _firestore
        .collection('sos_tracking')
        .doc(incidentId)
        .collection('responder_locations')
        .add(model.toMap());
  }

  @override
  Stream<List<SosTrackingLocation>> watchResponderTrackingLocations(String incidentId) {
    return _firestore
        .collection('sos_tracking')
        .doc(incidentId)
        .collection('responder_locations')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SosTrackingLocationModel.fromMap(doc.data()))
            .toList());
  }

  @override
  Future<void> cancelIncident(String incidentId) {
    return updateIncidentStatus(incidentId, SosState.cancelled);
  }

  @override
  Future<void> resolveIncident(String incidentId) {
    return updateIncidentStatus(incidentId, SosState.resolved);
  }

  @override
  Future<void> deleteIncident(String incidentId) async {
    await _firestore.collection('sos_incidents').doc(incidentId).delete();
  }
  
  @override
  Future<List<SosIncident>> getAllIncidents() async {
    try {
      final snapshot = await _firestore
          .collection('sos_incidents')
          .get()
          .timeout(const Duration(seconds: 10));
      
      final incidents = snapshot.docs
          .map((doc) => SosIncidentModel.fromFirestore(doc))
          .toList();
      incidents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return incidents;
    } catch (e) {
      print('Admin History Fetch Error: $e');
      rethrow;
    }
  }

  @override
  Stream<List<SosIncident>> watchAllIncidents() {
    // Keep stream for compatibility but using Future for reliability now
    return _firestore
        .collection('sos_incidents')
        .snapshots()
        .map((snapshot) {
          final incidents = snapshot.docs
            .map((doc) => SosIncidentModel.fromFirestore(doc))
            .toList();
          incidents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return incidents;
        });
  }
  
  @override
  Stream<List<SosIncident>> watchAllActiveIncidents() {
    // NOTE: Avoiding whereIn compound query to prevent missing Firestore index errors.
    // Fetching all non-resolved, non-cancelled incidents via a simple inequality filter.
    return _firestore
        .collection('sos_incidents')
        .snapshots()
        .map((snapshot) {
          final incidents = snapshot.docs
            .map((doc) => SosIncidentModel.fromFirestore(doc))
            .where((inc) =>
                inc.status != SosState.resolved &&
                inc.status != SosState.cancelled)
            .toList();
          incidents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return incidents;
        });
  }

  @override
  Future<void> assignResponder(String incidentId, String responderId) {
    return _firestore.collection('sos_incidents').doc(incidentId).update({
      'assignedResponderId': responderId,
      'status': SosState.responderAssigned.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
