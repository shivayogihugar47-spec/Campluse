import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math';

class SafetyIntelligenceService {
  StreamSubscription<AccelerometerEvent>? _sensorSubscription;
  final _fallController = StreamController<bool>.broadcast();
  
  Stream<bool> get onPossibleFall => _fallController.stream;

  // Configuration for fall detection
  static const double _fallThreshold = 30.0; // Rapid acceleration change
  static const double _crashThreshold = 50.0; // Sudden extreme impact (vehicle crash)
  static const double _freeFallThreshold = 2.0; // Near zero gravity
  
  int _freeFallTickCount = 0;

  void startMonitoring() {
    // Crucial Performance Fix: Push the sampling rate throttle down to the Native Android OS 
    // level instead of throttling in Dart. 300ms = 3.3 FPS (Zero UI lag).
    _sensorSubscription = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 300)
    ).listen((event) {
      double acceleration = sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z
      );

      // 1. High Impact / Vehicle Crash Detection
      if (acceleration > _crashThreshold) {
        print("[SENSORS] CRASH DETECTED: $acceleration");
        _fallController.add(true);
      } 
      // 2. Standard Fall Detection
      else if (acceleration > _fallThreshold) {
        print("[SENSORS] FALL DETECTED: $acceleration");
        _fallController.add(true);
      }
      
      // 3. Free Fall Detection (sustained near-zero gravity)
      if (acceleration < _freeFallThreshold) {
        _freeFallTickCount++;
        if (_freeFallTickCount >= 2) { // Dropped for ~600ms minimum
           print("[SENSORS] FREE FALL DETECTED");
           _fallController.add(true);
           _freeFallTickCount = 0;
        }
      } else {
        _freeFallTickCount = 0;
      }
    });
  }

  void stopMonitoring() {
    _sensorSubscription?.cancel();
    _sensorSubscription = null;
  }

  /// Calculates a real-time risk score (0.0 to 1.0)
  /// Based on time, location, and movement patterns
  Future<double> calculateRiskScore(Position position) async {
    double score = 0.0;
    final now = DateTime.now();

    // 1. Time-based risk (High at night)
    if (now.hour >= 22 || now.hour <= 4) {
      score += 0.4;
    } else if (now.hour >= 18) {
      score += 0.2;
    }

    // 2. Movement pattern (Static at high-risk time = suspicious)
    // (In a real app, we'd check if the user has been stationary in a dark area)
    
    // 3. Location-based risk (Simulated hotspots)
    // Engineering parking lot, North woods, etc.
    // score += _checkLocationRisk(position);

    return score.clamp(0.0, 1.0);
  }

  String getRiskLabel(double score) {
    if (score >= 0.8) return 'CRITICAL';
    if (score >= 0.5) return 'HIGH';
    if (score >= 0.3) return 'ELEVATED';
    return 'LOW';
  }
}
