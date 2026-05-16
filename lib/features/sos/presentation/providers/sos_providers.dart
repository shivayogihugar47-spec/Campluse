import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../data/repositories/sos_repository_impl.dart';
import '../../data/services/location_service.dart';
import '../../data/services/safety_intelligence_service.dart';
import '../../data/services/sms_service.dart';
import '../../data/services/guardian_network_service.dart';
import '../../data/services/post_incident_service.dart';
import '../controllers/sos_controller.dart';
import '../../domain/entities/sos_incident.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final sosRepositoryProvider = Provider<SosRepository>((ref) {
  return SosRepositoryImpl(ref.watch(firestoreProvider));
});

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

final safetyIntelligenceServiceProvider = Provider<SafetyIntelligenceService>((ref) => SafetyIntelligenceService());

final smsServiceProvider = Provider<SmsService>((ref) => SmsService());

final guardianNetworkProvider = Provider<GuardianNetworkService>((ref) => GuardianNetworkService());

final postIncidentProvider = Provider<PostIncidentService>((ref) => PostIncidentService());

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
