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
  static const double _impactThreshold = 40.0; // Sudden stop

  void startMonitoring() {
    _sensorSubscription = accelerometerEventStream().listen((event) {
      double acceleration = sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z
      );

      if (acceleration > _fallThreshold) {
        // Possible fall or impact detected
        _fallController.add(true);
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
