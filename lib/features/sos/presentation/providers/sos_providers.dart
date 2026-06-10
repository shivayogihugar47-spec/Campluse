import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../data/repositories/sos_repository_impl.dart';
import '../../data/services/location_service.dart';
import '../../data/services/safety_intelligence_service.dart';
import '../../data/services/sms_service.dart';
import '../../data/services/guardian_network_service.dart';
import '../../data/services/post_incident_service.dart';
import '../../data/services/notification_service.dart';
import '../controllers/sos_controller.dart';
import '../../domain/entities/sos_incident.dart';
import 'safety_state_manager.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final sosRepositoryProvider = Provider<SosRepository>((ref) {
  return SosRepositoryImpl(ref.watch(firestoreProvider));
});

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

final safetyIntelligenceServiceProvider = Provider<SafetyIntelligenceService>((ref) => SafetyIntelligenceService());

final smsServiceProvider = Provider<SmsService>((ref) => SmsService());

final guardianNetworkProvider = Provider<GuardianNetworkService>((ref) => GuardianNetworkService());

final postIncidentProvider = Provider<PostIncidentService>((ref) => PostIncidentService());

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  service.init();
  return service;
});

// Admin & Security SOS Notification Listener
final adminEmergencyListenerProvider = Provider<void>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final notificationService = ref.read(notificationServiceProvider);
  
  // Listen to new ACTIVE emergencies
  firestore
      .collection('sos_incidents')
      .where('status', isEqualTo: 'active')
      .snapshots()
      .listen((snapshot) {
    for (var change in snapshot.docChanges) {
      if (change.type == DocumentChangeType.added) {
         final data = change.doc.data();
         if (data != null) {
           final priority = data['priority'] ?? 'P3';
           final type = data['emergencyType'] ?? 'SOS';
           notificationService.showAdminEmergencyAlert(
             '🚨 $priority EMERGENCY ALERT',
             '$type emergency triggered. Immediate response required.'
           );
         }
      }
    }
  });
});

final sosControllerProvider = NotifierProvider<SosController, SosState>(() {
  return SosController();
});

final activeIncidentProvider = StreamProvider.autoDispose<SosIncident?>((ref) {
  final _ = ref.watch(sosControllerProvider); // Watch state to trigger rebuilds
  final controller = ref.read(sosControllerProvider.notifier);
  final repository = ref.watch(sosRepositoryProvider);
  
  if (controller.currentIncidentId == null) return Stream.value(null);
  
  return repository.watchIncident(controller.currentIncidentId!);
});

final liveLocationProvider = StreamProvider.autoDispose<List<SosTrackingLocation>>((ref) {
  final _ = ref.watch(sosControllerProvider); // Watch state to trigger rebuilds
  final controller = ref.read(sosControllerProvider.notifier);
  final repository = ref.watch(sosRepositoryProvider);
  
  if (controller.currentIncidentId == null) return Stream.value([]);
  
  return repository.watchTrackingLocations(controller.currentIncidentId!);
});

final responderLocationProvider = StreamProvider.autoDispose<List<SosTrackingLocation>>((ref) {
  final _ = ref.watch(sosControllerProvider);
  final controller = ref.read(sosControllerProvider.notifier);
  final repository = ref.watch(sosRepositoryProvider);
  
  if (controller.currentIncidentId == null) return Stream.value([]);
  
  return repository.watchResponderTrackingLocations(controller.currentIncidentId!);
});

final responderLocationByIdProvider = StreamProvider.family.autoDispose<List<SosTrackingLocation>, String>((ref, incidentId) {
  final repository = ref.watch(sosRepositoryProvider);
  return repository.watchResponderTrackingLocations(incidentId);
});

final studentLocationsByIdProvider = StreamProvider.family.autoDispose<List<SosTrackingLocation>, String>((ref, incidentId) {
  final repository = ref.watch(sosRepositoryProvider);
  return repository.watchTrackingLocations(incidentId);
});

final allActiveIncidentsProvider = StreamProvider<List<SosIncident>>((ref) {
  final repository = ref.watch(sosRepositoryProvider);
  return repository.watchAllActiveIncidents();
});

final incidentHistoryProvider = StreamProvider<List<SosIncident>>((ref) {
  final repository = ref.watch(sosRepositoryProvider);
  return repository.watchAllIncidents();
});

final incidentHistoryFutureProvider = FutureProvider<List<SosIncident>>((ref) {
  final repository = ref.watch(sosRepositoryProvider);
  return repository.getAllIncidents();
});

final realSecurityRespondersProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final firestore = FirebaseFirestore.instance;
  return firestore.collection('security_locations').snapshots().map((snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final GeoPoint? geo = data['location'] as GeoPoint?;
      return {
        'id': doc.id,
        'name': data['name'] ?? 'Officer',
        // Default fallback: St. Mary's High School, Belagavi
        'location': geo != null ? LatLng(geo.latitude, geo.longitude) : const LatLng(15.8497, 74.5003),
        'status': data['status'] ?? 'Available',
        'phone': data['phone'] ?? '911',
        'responderType': data['responderType'] ?? 'security',
      };
    }).toList();
  });
});


final routePointsProvider = FutureProvider.family<List<LatLng>, String>((ref, coordinatesString) async {
  final safetyState = ref.read(safetyStateManagerProvider);
  final notifier = ref.read(safetyStateManagerProvider.notifier);

  final parts = coordinatesString.split('_');
  if (parts.length != 2) return [];
  
  final startParts = parts[0].split(',');
  final endParts = parts[1].split(',');
  
  final startLat = double.parse(startParts[0]);
  final startLng = double.parse(startParts[1]);
  final endLat = double.parse(endParts[0]);
  final endLng = double.parse(endParts[1]);

  // Guard against NaN or infinite values to prevent OSRM 400 Bad Request
  if (!startLat.isFinite || !startLng.isFinite || !endLat.isFinite || !endLng.isFinite) {
    if (safetyState.lastSuccessfulRoute.isNotEmpty) {
      return safetyState.lastSuccessfulRoute;
    }
    return [];
  }

  // Jitter-Free Check: If start/end is extremely close to last cached route start/end,
  // return the cached route immediately without making any API request!
  if (safetyState.lastSuccessfulRoute.isNotEmpty) {
    final cachedStart = safetyState.lastSuccessfulRoute.first;
    final cachedEnd = safetyState.lastSuccessfulRoute.last;
    
    final startDeltaY = cachedStart.latitude - startLat;
    final startDeltaX = cachedStart.longitude - startLng;
    final endDeltaY = cachedEnd.latitude - endLat;
    final endDeltaX = cachedEnd.longitude - endLng;
    
    // Within ~5 meters threshold
    if ((startDeltaY * startDeltaY + startDeltaX * startDeltaX < 0.0000001) &&
        (endDeltaY * endDeltaY + endDeltaX * endDeltaX < 0.0000001)) {
      return safetyState.lastSuccessfulRoute;
    }
  }

  // If we are marked as offline, skip the internet API attempt entirely!
  if (safetyState.isOffline) {
    if (safetyState.lastSuccessfulRoute.isNotEmpty) {
      return safetyState.lastSuccessfulRoute;
    }
    return [LatLng(startLat, startLng), LatLng(endLat, endLng)];
  }

  final url = 'https://router.project-osrm.org/route/v1/foot/$startLng,$startLat;$endLng,$endLat?overview=full&geometries=geojson';
  
  try {
    // 5-second aggressive timeout to degrade gracefully on weak campus networks
    final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
        final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
        final routePoints = coordinates.map<LatLng>((coord) => LatLng(coord[1] as double, coord[0] as double)).toList();
        
        // Cache the successful OSRM road coordinates
        notifier.cacheRoute(routePoints);
        return routePoints;
      }
    }
  } catch (e) {
    print("OSRM routing failed: $e. Gracefully falling back to cached or straight line.");
  }
  
  // Degrade gracefully: try cached road route first, then basic straight line polyline
  if (safetyState.lastSuccessfulRoute.isNotEmpty) {
    return safetyState.lastSuccessfulRoute;
  }
  return [LatLng(startLat, startLng), LatLng(endLat, endLng)];
});

class OfflineModeNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref.watch(safetyStateManagerProvider).isOffline;
  }

  void toggle(bool val) {
    ref.read(safetyStateManagerProvider.notifier).toggleOfflineMode(val);
  }
}

final offlineModeProvider = NotifierProvider<OfflineModeNotifier, bool>(() {
  return OfflineModeNotifier();
});
