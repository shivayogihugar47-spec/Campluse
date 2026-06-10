import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:campulse/features/auth/presentation/providers/auth_provider.dart';
import 'package:campulse/features/security/presentation/screens/security_dashboard_screen.dart';
import 'package:campulse/features/sos/domain/entities/sos_incident.dart';
import 'package:campulse/features/sos/presentation/providers/sos_providers.dart';

final securityLocationTrackerProvider = Provider<SecurityLocationTracker>((ref) {
  return SecurityLocationTracker(ref);
});

class SecurityLocationTracker {
  final Ref _ref;
  StreamSubscription<Position>? _dutySub;
  Timer? _dutyTimer;
  StreamSubscription<Position>? _activeIncidentSub;
  String? _activeIncidentId;

  SecurityLocationTracker(this._ref) {
    // Listen to duty changes
    _ref.listen<bool>(onDutyProvider, (previous, next) {
      if (next) {
        _startDutyTracking();
      } else {
        _stopDutyTracking();
        _stopActiveIncidentTracking();
      }
    });

    // Watch current user in case they change
    _ref.listen(currentAppUserProvider, (previous, next) {
      final isOnDuty = _ref.read(onDutyProvider);
      if (isOnDuty && next != null) {
        _startDutyTracking();
      } else if (next == null) {
        _stopDutyTracking();
        _stopActiveIncidentTracking();
      }
    });
  }

  void _startDutyTracking() async {
    _dutySub?.cancel();
    
    final user = _ref.read(currentAppUserProvider);
    if (user == null) return;

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    void handlePositionUpdate(Position position) {
      final firestore = FirebaseFirestore.instance;
      firestore.collection('security_locations').doc(user.uid).set({
        'uid': user.uid,
        'name': user.fullName,
        'phone': user.emergencyContact,
        'status': 'On Duty',
        'location': GeoPoint(position.latitude, position.longitude),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // WRITE TO FIREBASE FOR CROWD TRACKING (Live Crowd Monitoring Feature)
      firestore.collection('crowd_tracking').doc(user.uid).set({
        'uid': user.uid,
        'name': user.fullName,
        'role': 'security',
        'location': GeoPoint(position.latitude, position.longitude),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // If we are actively tracking an incident, also update the incident subcollection!
      if (_activeIncidentId != null) {
        final sosRepo = _ref.read(sosRepositoryProvider);
        sosRepo.updateResponderLiveLocation(
          _activeIncidentId!,
          SosTrackingLocation(
            latitude: position.latitude,
            longitude: position.longitude,
            speed: position.speed,
            timestamp: DateTime.now(),
          ),
        );
      }
    }

    if (kIsWeb) {
      _dutyTimer?.cancel();
      _dutyTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
        try {
          final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
          handlePositionUpdate(position);
        } catch (e) {
          // Ignore error
        }
      });
    } else {
      _dutySub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5, // Update every 5 meters
        ),
      ).listen(handlePositionUpdate);
    }
  }

  void startIncidentTracking(String incidentId) {
    _activeIncidentId = incidentId;
    // Trigger immediate location update
    Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high).then((position) {
      final sosRepo = _ref.read(sosRepositoryProvider);
      sosRepo.updateResponderLiveLocation(
        incidentId,
        SosTrackingLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          speed: position.speed,
          timestamp: DateTime.now(),
        ),
      );
    }).catchError((e) {
      print('Error getting initial responder location: $e');
    });
  }

  void stopIncidentTracking() {
    _stopActiveIncidentTracking();
  }

  void _stopActiveIncidentTracking() {
    _activeIncidentId = null;
    _activeIncidentSub?.cancel();
    _activeIncidentSub = null;
  }

  void _stopDutyTracking() {
    _dutySub?.cancel();
    _dutySub = null;
    _dutyTimer?.cancel();
    _dutyTimer = null;
    final user = _ref.read(currentAppUserProvider);
    if (user != null) {
      FirebaseFirestore.instance
          .collection('security_locations')
          .doc(user.uid)
          .delete();
    }
  }
}
