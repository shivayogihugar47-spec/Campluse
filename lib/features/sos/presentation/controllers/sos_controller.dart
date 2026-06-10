import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../../domain/entities/sos_incident.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../data/services/location_service.dart';
import '../../data/services/safety_intelligence_service.dart';
import '../../data/services/sms_service.dart';
import '../../data/services/sms_backup_service.dart';
import '../../data/services/native_bridge_service.dart';
import '../../data/services/notification_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/storage/storage_service.dart';
import '../providers/sos_providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/services/voice_sos_service.dart';

class SosController extends Notifier<SosState> {
  late SosRepository _repository;
  late LocationService _locationService;
  late SafetyIntelligenceService _safetyService;
  late SmsService _smsService;

  String? _currentIncidentId;
  Timer? _countdownTimer;
  Timer? _holdTimer;
  int _countdownSeconds = 5;
  double _countdownProgress = 1.0;
  double _holdProgress = 0.0;
  double _riskScore = 0.0;
  String _selectedType = 'SOS';
  Position? _lastKnownPosition;
  bool _isFallTriggered = false;
  
  StreamSubscription? _locationSubscription;
  StreamSubscription? _fallSubscription;

  @override
  SosState build() {
    _repository = ref.watch(sosRepositoryProvider);
    _locationService = ref.watch(locationServiceProvider);
    _safetyService = ref.watch(safetyIntelligenceServiceProvider);
    _smsService = ref.watch(smsServiceProvider);
    
    // Initialize Hardware Bridge for Physical Buttons
    ref.read(nativeBridgeProvider).init();
    
    _initSafetyMonitoring();
    return SosState.idle;
  }

  void _initSafetyMonitoring() {
    _safetyService.startMonitoring();
    _fallSubscription = _safetyService.onPossibleFall.listen((isFall) {
      if (isFall && state == SosState.idle) {
        _handleAutomaticTrigger();
      }
    });

    // Periodic risk score update
    Timer.periodic(const Duration(minutes: 5), (timer) async {
      if (_lastKnownPosition != null) {
        _riskScore = await _safetyService.calculateRiskScore(_lastKnownPosition!);
        ref.notifyListeners();
      }
    });
  }

  void _handleAutomaticTrigger() {
    // Hardening: Extend fall detection countdown to 15 seconds to prevent "crying wolf"
    _isFallTriggered = true;
    selectEmergencyType('Medical');
    _countdownSeconds = 15;
    startCountdown();
    // Navigate to SOS screen to show countdown
    ref.read(routerProvider).push('/sos');
  }

  int get countdownSeconds => _countdownSeconds;
  double get countdownProgress => _countdownProgress;
  double get holdProgress => _holdProgress;
  double get riskScore => _riskScore;
  String? get currentIncidentId => _currentIncidentId;
  String get selectedType => _selectedType;
  bool get isFallTriggered => _isFallTriggered;

  void selectEmergencyType(String type) {
    _selectedType = type;
    ref.notifyListeners();
  }

  void startHolding() {
    if (state != SosState.idle) return;
    state = SosState.holding;
    _holdProgress = 0.0;
    
    if (_selectedType == 'Record Msg') {
      ref.read(voiceSosServiceProvider).startTranscription();
    }
    
    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      _holdProgress += 0.025; 
      if (_holdProgress >= 1.0) {
        _holdProgress = 1.0;
        timer.cancel();
      }
      ref.notifyListeners();
    });
  }

  void stopHolding() {
    if (state != SosState.holding) return;
    
    if (_selectedType == 'Record Msg') {
      ref.read(voiceSosServiceProvider).stopTranscription();
    }
    
    if (_holdProgress >= 1.0) {
      if (_selectedType == 'Talk' || _selectedType == 'Record Msg') {
        String finalType = _selectedType;
        if (_selectedType == 'Record Msg') {
          final text = ref.read(voiceSosServiceProvider).latestTranscription;
          if (text.isNotEmpty) {
            finalType = 'Record Msg: $text';
          }
        }
        instantTrigger(finalType);
      } else {
        startCountdown();
      }
    } else {
      _holdTimer?.cancel();
      _holdProgress = 0.0;
      state = SosState.idle;
    }
  }

  void startCountdown() {
    state = SosState.countdown;
    // Keep 15s for fall detections, otherwise default to 5s for manual alerts
    if (!_isFallTriggered) {
      _countdownSeconds = 5;
    }
    _countdownProgress = 1.0;
    
    final int totalMs = (_countdownSeconds > 0 ? _countdownSeconds : 5) * 1000;
    int elapsedMs = 0;
    const int intervalMs = 50;
    
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(milliseconds: intervalMs), (timer) {
      elapsedMs += intervalMs;
      _countdownProgress = (totalMs - elapsedMs) / totalMs;
      if (_countdownProgress < 0.0) _countdownProgress = 0.0;
      
      final int currentRemainingSec = ((totalMs - elapsedMs) / 1000).ceil();
      if (currentRemainingSec != _countdownSeconds) {
        _countdownSeconds = currentRemainingSec;
        if (_countdownSeconds < 0) _countdownSeconds = 0;
      }
      
      if (elapsedMs >= totalMs) {
        timer.cancel();
        _countdownProgress = 0.0;
        _countdownSeconds = 0;
        ref.notifyListeners();
        _triggerSOS();
      } else {
        ref.notifyListeners();
      }
    });
  }

  void instantTrigger(String type) {
    if (state == SosState.sending || state == SosState.active) return; // Strict re-entry protection
    _selectedType = type;
    _triggerSOS();
  }

  void cancelCountdown() {
    _countdownTimer?.cancel();
    _countdownSeconds = 5;
    _countdownProgress = 1.0;
    _holdProgress = 0.0;
    _isFallTriggered = false;
    state = SosState.idle;
  }

  Future<void> triggerSimulatedSOS(double lat, double lng, String type) async {
    if (state == SosState.sending || state == SosState.active) return; // Strict re-entry protection
    state = SosState.sending;
    final user = ref.read(currentAppUserProvider);
    if (user == null) {
      state = SosState.error;
      return;
    }

    try {
      final incident = SosIncident(
        incidentId: '',
        studentId: user.uid,
        studentName: user.fullName,
        usn: user.usn,
        email: user.email,
        emergencyType: type,
        status: SosState.active,
        location: GeoPoint(lat, lng),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _currentIncidentId = await _repository.createIncident(incident);
      
      // ── AUTO-ASSIGN NEAREST SECURITY (Live Crowd Monitoring Feature) ──
      try {
        final firestore = FirebaseFirestore.instance;
        final securitySnapshot = await firestore.collection('security_locations').get();
        String? closestGuardId;
        double minDistance = double.infinity;
        
        for (final doc in securitySnapshot.docs) {
          final data = doc.data();
          final loc = data['location'] as GeoPoint?;
          if (loc != null) {
            final distance = Geolocator.distanceBetween(
              lat, lng,
              loc.latitude, loc.longitude,
            );
            if (distance < minDistance) {
              minDistance = distance;
              closestGuardId = doc.id;
            }
          }
        }
        
        if (closestGuardId != null) {
          await _repository.assignResponder(_currentIncidentId!, closestGuardId);
          print('[CAMPULSE] Auto-assigned nearest guard: $closestGuardId');
        }
      } catch (e) {
        print('[CAMPULSE] Error auto-assigning guard: $e');
      }
      
      state = SosState.active;
    } catch (e) {
      state = SosState.error;
    }
  }

  // ── AI Triage System (Priority Engine) ──
  String _classifyPriority(String type, bool isFall) {
    if (isFall) return 'P1'; // Auto-fall is always critical
    final lowerType = type.toLowerCase();
    if (lowerType.contains('medical') || lowerType.contains('heart') || lowerType.contains('fire')) return 'P1';
    if (lowerType.contains('accident') || lowerType.contains('assault') || lowerType.contains('weapon')) return 'P2';
    if (lowerType.contains('harass') || lowerType.contains('stalk')) return 'P3';
    return 'P4'; // Default/General SOS
  }

  Future<void> _triggerSOS() async {
    // Hardening: Tight re-entry check to prevent double triggers in multi-tapped environments
    if (state == SosState.active) return;
    
    state = SosState.sending;
    final user = ref.read(currentAppUserProvider);
    if (user == null) {
      state = SosState.error;
      return;
    }

    Position? position;
    try {
      position = await _locationService.getCurrentLocation();
      _lastKnownPosition = position;
    } catch (e) {
      position = _lastKnownPosition;
    }

    double lat = position?.latitude ?? 15.8152;
    double lng = position?.longitude ?? 74.4875;
    if (lat < 15.80 || lat > 15.85 || lng < 74.45 || lng > 74.50) {
      lat = 15.8152;
      lng = 74.4875;
    }

    bool firestoreSuccess = false;
    try {
      // Run Triage
      final String calculatedPriority = _classifyPriority(_selectedType, _isFallTriggered);

      final incident = SosIncident(
        incidentId: '',
        studentId: user.uid,
        studentName: user.fullName,
        usn: user.usn,
        email: user.email,
        emergencyType: _selectedType,
        status: SosState.active,
        location: GeoPoint(lat, lng),
        priority: calculatedPriority,
        escalatedToAll: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _currentIncidentId = await _repository.createIncident(incident);
      firestoreSuccess = true;

      // ── SMART MUNICIPAL DISPATCH (City-Wide Emergency Routing) ───────────
      // Routes to the correct city department based on emergency type:
      //   Medical  → nearest hospital
      //   Accident → nearest police station (also the default)
      //   Fire     → nearest fire station
      try {
        final firestore = FirebaseFirestore.instance;
        final allSnapshot = await firestore.collection('security_locations').get();

        // Determine required responder type
        String requiredType;
        switch (_selectedType) {
          case 'Medical':
            requiredType = 'hospital';
            break;
          case 'Fire':
            requiredType = 'fire';
            break;
          case 'Accident':
          default:
            requiredType = 'police';
            break;
        }

        // Filter for matching type first; fallback to any available responder
        final matchingDocs = allSnapshot.docs
            .where((d) => (d.data()['responderType'] as String?) == requiredType)
            .toList();
        final searchPool = matchingDocs.isNotEmpty ? matchingDocs : allSnapshot.docs;

        String? closestResponderId;
        String? closestResponderType;
        double minDistance = double.infinity;

        for (final doc in searchPool) {
          final data = doc.data();
          final loc = data['location'] as GeoPoint?;
          if (loc != null) {
            final distance = Geolocator.distanceBetween(
              lat, lng,
              loc.latitude, loc.longitude,
            );
            if (distance < minDistance) {
              minDistance = distance;
              closestResponderId = doc.id;
              closestResponderType = data['responderType'] as String?;
            }
          }
        }

        if (closestResponderId != null) {
          await _repository.assignResponder(_currentIncidentId!, closestResponderId);
          final fallbackNote = matchingDocs.isEmpty ? ' [FALLBACK]' : '';
          print('[CAMPULSE] Dispatched to $closestResponderType ($closestResponderId)'
              ' dist=${minDistance.toStringAsFixed(0)}m$fallbackNote');
        } else {
          print('[CAMPULSE] No responders available for auto-dispatch');
        }
      } catch (e) {
        print('[CAMPULSE] Error in smart dispatch: $e');
      }

      // ── PARALLEL DISPATCH: TRIGGER PEER-TO-PEER GUARDIAN NETWORK ──
      try {
        final guardianNetwork = ref.read(guardianNetworkProvider);
        // Fire and forget - do not block official dispatch
        guardianNetwork.alertNearbyGuardians(
          incidentId: _currentIncidentId!,
          latitude: lat,
          longitude: lng,
          radiusMeters: 300,
        );
      } catch (e) {
        print('[CAMPULSE] P2P Guardian trigger failed: $e');
      }
      
      // ── ESCALATION ENGINE (60s Timeout) ──
      Timer(const Duration(seconds: 60), () async {
        // If still active but no responder has acknowledged
        if (state == SosState.active && _currentIncidentId != null) {
           final checkDoc = await FirebaseFirestore.instance.collection('sos_incidents').doc(_currentIncidentId!).get();
           if (checkDoc.exists) {
             final assigned = checkDoc.data()?['assignedResponderId'];
             if (assigned == null) {
               print('[CAMPULSE-ESCALATION] No responder ACK in 60s. Escalating to all city officers!');
               await FirebaseFirestore.instance.collection('sos_incidents').doc(_currentIncidentId!).update({
                 'escalatedToAll': true,
                 'updatedAt': FieldValue.serverTimestamp(),
               });
             }
           }
        }
      });
      
      if (position != null) {
        await _repository.updateLiveLocation(_currentIncidentId!, SosTrackingLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          speed: position.speed,
          timestamp: DateTime.now(),
        ));
      }

      state = SosState.active;
      _startLocationTracking();
      
      // TRIGGER HEAVY VIBRATION & USER CONFIRMATION PUSH NOTIFICATION
      try {
        final notifService = ref.read(notificationServiceProvider);
        notifService.showUserSosActiveAlert();
        notifService.sendFCMAlert('🚨 SOS EMERGENCY', '${user.fullName} has triggered an SOS! ($_selectedType)');
      } catch (e) {
        print('[CAMPULSE] Notification Error: $e');
      }
      
    } catch (e) {
      print('=== FIRESTORE SOS FAILURE: $e ===');
      // If Firestore fails (OFFLINE), trigger multi-recipient safety rescue beacon SMS fallback
      if (!firestoreSuccess) {
        final smsBackupService = ref.read(smsBackupServiceProvider);
        final smsSent = await smsBackupService.sendSMSOFLBeacon();
        
        // Add to persistent offline incident queue to retry automatically later
        _saveEmergencyLogLocally(user.fullName, _selectedType, lat, lng);

        if (smsSent) {
          state = SosState.active; // Resilient active offline backup
        } else {
          state = SosState.error;
        }
      } else {
        state = SosState.error;
      }
    }
  }

  void _saveEmergencyLogLocally(String name, String type, double lat, double lng) {
    try {
      final storage = ref.read(storageServiceProvider);
      final list = storage.getString("offline_sos_queue") ?? "[]";
      final List<dynamic> queue = jsonDecode(list);
      queue.add({
        "studentName": name,
        "emergencyType": type,
        "latitude": lat,
        "longitude": lng,
        "timestamp": DateTime.now().toIso8601String(),
        "retries": 0, // Hardening: track retry syncs to avoid infinite battery/data loops
      });
      storage.setString("offline_sos_queue", jsonEncode(queue));
      print("Offline safety log successfully queued to persistent disk storage!");
    } catch (e) {
      print("Local offline log queuing exception: $e");
    }
  }

  void _startLocationTracking() {
    if (_currentIncidentId == null) return;

    _locationSubscription = _locationService.watchLocation().listen((location) {
      _repository.updateLiveLocation(_currentIncidentId!, location);
      _lastKnownPosition = Position(
        latitude: location.latitude,
        longitude: location.longitude,
        timestamp: location.timestamp,
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: location.speed ?? 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      );
    });
  }

  Future<void> cancelIncident() async {
    if (_currentIncidentId != null) {
      await _repository.cancelIncident(_currentIncidentId!);
    }
    _stopEverything();
    ref.read(notificationServiceProvider).clearUserSosAlert();
    state = SosState.cancelled;
    Timer(const Duration(seconds: 2), () => state = SosState.idle);
  }

  Future<void> resolveIncident() async {
    if (_currentIncidentId != null) {
      await _repository.resolveIncident(_currentIncidentId!);
    }
    _stopEverything();
    ref.read(notificationServiceProvider).clearUserSosAlert();
    state = SosState.resolved;
  }

  void _stopEverything() {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _locationService.stopTracking();
    _countdownTimer?.cancel();
    _holdTimer?.cancel();
    _isFallTriggered = false;
    _fallSubscription?.cancel();
    _fallSubscription = null;
  }
}
