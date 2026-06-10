import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campulse/core/config/emergency_config.dart';
import 'package:campulse/core/storage/storage_service.dart';

enum SosActivity { idle, countdown, active, fallback }
enum SmsDispatchStatus { idle, sending, success, failed }
enum NetworkStrength { good, weak, none }

class SafetyState {
  final bool isOffline;
  final NetworkStrength networkStrength;
  final SosActivity sosActivity;
  final SmsDispatchStatus smsDispatchStatus;
  final LatLng? lastKnownLocation;
  final List<LatLng> lastSuccessfulRoute;
  final bool simulateLocationDropActive;

  const SafetyState({
    required this.isOffline,
    required this.networkStrength,
    required this.sosActivity,
    required this.smsDispatchStatus,
    this.lastKnownLocation,
    required this.lastSuccessfulRoute,
    required this.simulateLocationDropActive,
  });

  SafetyState copyWith({
    bool? isOffline,
    NetworkStrength? networkStrength,
    SosActivity? sosActivity,
    SmsDispatchStatus? smsDispatchStatus,
    LatLng? lastKnownLocation,
    List<LatLng>? lastSuccessfulRoute,
    bool? simulateLocationDropActive,
  }) {
    return SafetyState(
      isOffline: isOffline ?? this.isOffline,
      networkStrength: networkStrength ?? this.networkStrength,
      sosActivity: sosActivity ?? this.sosActivity,
      smsDispatchStatus: smsDispatchStatus ?? this.smsDispatchStatus,
      lastKnownLocation: lastKnownLocation ?? this.lastKnownLocation,
      lastSuccessfulRoute: lastSuccessfulRoute ?? this.lastSuccessfulRoute,
      simulateLocationDropActive: simulateLocationDropActive ?? this.simulateLocationDropActive,
    );
  }
}

class SafetyStateManager extends Notifier<SafetyState> {
  Timer? _pingTimer;

  @override
  SafetyState build() {
    // Start background network ping detection loop
    _startNetworkDetection();

    ref.onDispose(() {
      _pingTimer?.cancel();
    });

    return SafetyState(
      isOffline: false,
      networkStrength: NetworkStrength.good,
      sosActivity: SosActivity.idle,
      smsDispatchStatus: SmsDispatchStatus.idle,
      lastKnownLocation: const LatLng(EmergencyConfig.defaultLat, EmergencyConfig.defaultLng),
      lastSuccessfulRoute: const [],
      simulateLocationDropActive: false,
    );
  }

  void _startNetworkDetection() {
    _pingTimer = Timer.periodic(const Duration(seconds: 8), (timer) async {
      if (state.isOffline) return; // Locked manually to offline

      try {
        // Fast lightweight DNS/HTTP health ping with short timeout
        final client = http.Client();
        await client.get(Uri.parse('https://router.project-osrm.org/nearest/v1/foot/74.4875,15.8152')).timeout(const Duration(seconds: 3));
        client.close();
        
        if (state.networkStrength != NetworkStrength.good) {
          state = state.copyWith(networkStrength: NetworkStrength.good, isOffline: false);
          // Auto synchronize offline queue when network returns!
          _retryOfflineIncidentQueue();
        }
      } catch (_) {
        // Degrade network strength gracefully
        if (state.networkStrength == NetworkStrength.good) {
          state = state.copyWith(networkStrength: NetworkStrength.weak);
        } else if (state.networkStrength == NetworkStrength.weak) {
          // Auto transition to offline mode when internet is totally lost!
          state = state.copyWith(networkStrength: NetworkStrength.none, isOffline: true);
        }
      }
    });
  }

  /// Automatically synchronizes offline incident queue to Cloud Firestore when network is restored.
  /// Hardening: Restricts attempts to 3 retries maximum per incident to prevent battery/data drain loops.
  void _retryOfflineIncidentQueue() async {
    try {
      final storage = ref.read(storageServiceProvider);
      final list = storage.getString("offline_sos_queue");
      if (list == null || list == "[]") return;

      final List<dynamic> queue = jsonDecode(list);
      if (queue.isEmpty) return;

      final firestore = FirebaseFirestore.instance;
      final List<dynamic> remaining = [];

      for (final item in queue) {
        final Map<String, dynamic> itemMap = Map<String, dynamic>.from(item);
        final int attempts = itemMap['retries'] ?? 0;

        if (attempts >= 3) {
          print("Dead-letter discard: Local offline log exceeded max retry count (3 attempts) and was purged.");
          continue; // Discard corrupt or unauthorized packages
        }

        try {
          await firestore.collection('incidents').add({
            'studentId': 'OFFLINE_RECOVERY',
            'studentName': itemMap['studentName'] ?? 'Offline Student',
            'usn': 'GIT-OFFLINE',
            'email': 'offline@git.edu',
            'emergencyType': itemMap['emergencyType'] ?? 'SOS',
            'status': 'active',
            'location': GeoPoint(itemMap['latitude'] as double, itemMap['longitude'] as double),
            'createdAt': Timestamp.fromDate(DateTime.parse(itemMap['timestamp'] as String)),
            'updatedAt': Timestamp.now(),
          });
        } catch (e) {
          itemMap['retries'] = attempts + 1;
          remaining.add(itemMap);
        }
      }

      await storage.setString("offline_sos_queue", jsonEncode(remaining));
      print("Offline emergency log synchronization iteration completed.");
    } catch (e) {
      print("Offline sync exception: $e");
    }
  }

  /// Manually toggle/lock the system to offline rescue mode
  void toggleOfflineMode(bool offline) {
    state = state.copyWith(
      isOffline: offline,
      networkStrength: offline ? NetworkStrength.none : NetworkStrength.good,
    );
  }

  /// Updates current active SOS status
  void setSosActivity(SosActivity activity) {
    state = state.copyWith(sosActivity: activity);
  }

  /// Updates the SMS dispatch status state
  void setSmsDispatchStatus(SmsDispatchStatus status) {
    state = state.copyWith(smsDispatchStatus: status);
  }

  /// Caches the last successful coordinates safely
  void cacheLocation(LatLng location) {
    state = state.copyWith(lastKnownLocation: location);
  }

  /// Caches the last successfully fetched OSRM route points
  void cacheRoute(List<LatLng> route) {
    state = state.copyWith(lastSuccessfulRoute: route);
  }

  // 🧪 ── DEV SIMULATION UTILITIES ───────────────────────────────────────────

  /// DEV-ONLY: Simulate immediate internet disconnection/failure
  void simulateOfflineMode() {
    state = state.copyWith(
      isOffline: true,
      networkStrength: NetworkStrength.none,
    );
  }

  /// DEV-ONLY: Simulate immediate SOS distress trigger action
  void simulateSOSTrigger() {
    state = state.copyWith(sosActivity: SosActivity.active);
  }

  /// DEV-ONLY: Simulate GPS location drop/dead-zone anomaly
  void simulateLocationDrop(bool active) {
    state = state.copyWith(simulateLocationDropActive: active);
  }
}

final safetyStateManagerProvider = NotifierProvider<SafetyStateManager, SafetyState>(() {
  return SafetyStateManager();
});
