import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../../domain/entities/sos_incident.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../data/services/location_service.dart';
import '../../data/services/safety_intelligence_service.dart';
import '../../data/services/sms_service.dart';
import '../../data/services/native_bridge_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/sos_providers.dart';

class SosController extends Notifier<SosState> {
  late SosRepository _repository;
  late LocationService _locationService;
  late SafetyIntelligenceService _safetyService;
  late SmsService _smsService;

  String? _currentIncidentId;
  Timer? _countdownTimer;
  Timer? _holdTimer;
  int _countdownSeconds = 5;
  double _holdProgress = 0.0;
  double _riskScore = 0.0;
  String _selectedType = 'SOS';
  Position? _lastKnownPosition;
  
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
    // In a world-class app, we'd show a "Did you fall?" notification
    // If no response in 30s, trigger SOS.
    // For now, let's start the countdown automatically
    selectEmergencyType('Medical');
    startCountdown();
  }

  int get countdownSeconds => _countdownSeconds;
  double get holdProgress => _holdProgress;
  double get riskScore => _riskScore;
  String? get currentIncidentId => _currentIncidentId;
  String get selectedType => _selectedType;

  void selectEmergencyType(String type) {
    _selectedType = type;
    ref.notifyListeners();
  }

  void startHolding() {
    if (state != SosState.idle) return;
    state = SosState.holding;
    _holdProgress = 0.0;
    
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
    
    if (_holdProgress >= 1.0) {
      if (_selectedType == 'Talk') {
        instantTrigger('Talk');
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
    _countdownSeconds = 5;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdownSeconds > 0) {
        _countdownSeconds--;
        ref.notifyListeners();
      } else {
        timer.cancel();
        state = SosState.awaitingSimulation;
      }
    });
  }

  void instantTrigger(String type) {
    _selectedType = type;
    state = SosState.awaitingSimulation;
  }

  void cancelCountdown() {
    _countdownTimer?.cancel();
    _countdownSeconds = 5;
    _holdProgress = 0.0;
    state = SosState.idle;
  }

  Future<void> triggerSimulatedSOS(double lat, double lng, String type) async {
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
      
      // We don't live-track simulated positions right now to keep the marker stable
      state = SosState.active;
    } catch (e) {
      state = SosState.error;
    }
  }

  Future<void> _triggerSOS() async {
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

    bool firestoreSuccess = false;
    try {
      // ── TACTICAL SIMULATION FALLBACK ──
      // If the student's real GPS is out of bounds (e.g., testing from afar) 
      // or unavailable, we snap their location to the KLS GIT campus.
      double lat = position?.latitude ?? 15.8230;
      double lng = position?.longitude ?? 74.4850;
      if (lat < 15.80 || lat > 15.85 || lng < 74.45 || lng > 74.50) {
        // Real GPS is too far away from Belagavi area, use simulation coords.
        lat = 15.8235;
        lng = 74.4855;
      }

      final incident = SosIncident(
        incidentId: '',
        studentId: user.uid,
        studentName: user.fullName,
        usn: user.usn,
        email: user.email,
        emergencyType: _selectedType,
        status: SosState.active,
        location: GeoPoint(lat, lng),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _currentIncidentId = await _repository.createIncident(incident);
      firestoreSuccess = true;
      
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
    } catch (e) {
      // If Firestore fails (OFFLINE), trigger SMS Fallback
      if (!firestoreSuccess) {
        await _smsService.sendEmergencySms(
          contactNumber: "911", // In a real app, this would be campus security
          studentName: user.fullName,
          emergencyType: _selectedType,
          lastKnownLocation: position,
        );
        state = SosState.active; // Consider active even if just via SMS
      } else {
        state = SosState.error;
      }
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
    state = SosState.cancelled;
    Timer(const Duration(seconds: 2), () => state = SosState.idle);
  }

  Future<void> resolveIncident() async {
    if (_currentIncidentId != null) {
      await _repository.resolveIncident(_currentIncidentId!);
    }
    _stopEverything();
    state = SosState.resolved;
  }

  void _stopEverything() {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _locationService.stopTracking();
    _countdownTimer?.cancel();
    _holdTimer?.cancel();
  }
}
