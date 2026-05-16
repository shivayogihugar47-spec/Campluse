import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class GuardianNetworkService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Alerts users within [radiusMeters] of the incident
  Future<void> alertNearbyGuardians({
    required String incidentId,
    required double latitude,
    required double longitude,
    double radiusMeters = 200,
  }) async {
    // 1. Calculate geo-bounds for the query
    // In a production world-class app, we use GeoFirestore or Cloud Functions
    // Here we implement the logic for the P2P broadcast
    
    final incidentRef = _firestore.collection('incidents').doc(incidentId);
    
    // 2. Log the broadcast request
    await incidentRef.update({
      'p2pBroadcastActive': true,
      'broadcastRadius': radiusMeters,
    });

    // 3. Trigger a Cloud Function (Conceptually)
    // The Cloud Function would use the user's lastKnownLocation index 
    // to send Push Notifications to devices within 200m
    print('P2P Broadcast initiated for incident $incidentId at $latitude, $longitude');
  }

  /// Called by nearby users who choose to help
  Future<void> joinAsResponder(String incidentId, String guardianId, String guardianName) async {
    await _firestore.collection('incidents').doc(incidentId).update({
      'assignedResponderId': guardianId,
      'responderName': guardianName,
      'status': 'responderAssigned',
      'isPeerResponder': true,
    });
  }
}
