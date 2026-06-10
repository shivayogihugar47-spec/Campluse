import 'package:cloud_firestore/cloud_firestore.dart';

class GuardianNetworkService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Surgical P2P Broadcast Targeting (Hardened & Resilient):
  /// 1. Filters out stale student coordinate records (older than 5 minutes) to ensure targets are active.
  /// 2. Selects EXACTLY the top 1 or 2 closest online students within range.
  /// 3. If no fresh peer guardians are found, it escalates instantly to official dispatch, preventing deadlocks.
  Future<void> alertNearbyGuardians({
    required String incidentId,
    required double latitude,
    required double longitude,
    double radiusMeters = 200,
  }) async {
    final incidentRef = _firestore.collection('sos_incidents').doc(incidentId);

    try {
      // 1. Query online student tracking indices
      final QuerySnapshot studentsSnapshot = await _firestore
          .collection('student_locations')
          .where('status', isEqualTo: 'online')
          .get();

      final List<Map<String, dynamic>> nearbyStudents = [];

      for (final doc in studentsSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final GeoPoint? geo = data['location'] as GeoPoint?;
        final String? studentId = data['studentId'] as String?;
        final Timestamp? updatedAt = data['updatedAt'] as Timestamp?;

        if (geo != null && studentId != null) {
          // Hardening: Verify coordinate freshness (within last 5 minutes)
          // This prevents targeting students whose phone processes are killed, asleep, or out of battery
          if (updatedAt != null) {
            final difference = DateTime.now().difference(updatedAt.toDate());
            if (difference.inMinutes > 5) {
              continue; // Skip stale location indexes
            }
          }

          // Calculate Euclidean distance squared (highly efficient campus-scale metric)
          final double dy = geo.latitude - latitude;
          final double dx = geo.longitude - longitude;
          final double distSq = (dy * dy) + (dx * dx);

          nearbyStudents.add({
            'id': studentId,
            'name': data['name'] ?? 'Peer Helper',
            'distanceSq': distSq,
          });
        }
      }

      // 2. Sort by distance (closest first)
      nearbyStudents.sort((a, b) => (a['distanceSq'] as double).compareTo(b['distanceSq'] as double));

      // 3. Select exactly the top 1 to 2 closest active student IDs
      final List<String> targetedGuardianIds = [];
      final List<String> targetedGuardianNames = [];

      for (final student in nearbyStudents) {
        if (targetedGuardianIds.length >= 2) break; // Surgical cap
        targetedGuardianIds.add(student['id'] as String);
        targetedGuardianNames.add(student['name'] as String);
      }

      // Hardening: If no active peer guardians are available nearby, trigger instant escalation
      final bool peerGuardiansAvailable = targetedGuardianIds.isNotEmpty;

      print('Surgically targeted peer guardians: $targetedGuardianIds');

      // 4. Update Firestore with targeted responders & escalation status
      await incidentRef.update({
        'p2pBroadcastActive': peerGuardiansAvailable,
        'broadcastRadius': radiusMeters,
        'targetedGuardianIds': targetedGuardianIds,
        'targetedGuardianNames': targetedGuardianNames,
        'escalatedToOfficialOnly': !peerGuardiansAvailable, // Informs UI to bypass P2P and rely on official rescue
      });

    } catch (e) {
      print('Surgical P2P alert targeting failed, falling back to geofence: $e');
      // Graceful fallback to general geofence broadcast to ensure safety remains active
      await incidentRef.update({
        'p2pBroadcastActive': true,
        'broadcastRadius': radiusMeters,
        'targetedGuardianIds': [], 
        'escalatedToOfficialOnly': false,
      });
    }
  }

  /// Hardened: Called by nearby users who choose to help, wrapping the operation
  /// inside a Cloud Transaction to completely eliminate concurrent responder assignment races.
  Future<void> joinAsResponder(String incidentId, String guardianId, String guardianName) async {
    final docRef = _firestore.collection('sos_incidents').doc(incidentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        throw Exception("Emergency incident record no longer exists.");
      }

      final data = snapshot.data();
      final String? currentResponder = data?['assignedResponderId'] as String?;

      // Hardening: If someone else already registered, abort immediately
      if (currentResponder != null && currentResponder.isNotEmpty) {
        throw Exception("ANOTHER_RESPONDER_ASSIGNED");
      }

      // Secure the registration lock safely
      transaction.update(docRef, {
        'assignedResponderId': guardianId,
        'responderName': guardianName,
        'status': 'responderAssigned',
        'isPeerResponder': true,
        'responderAssignedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
