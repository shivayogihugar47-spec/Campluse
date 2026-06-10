import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../../domain/entities/sos_incident.dart';

class LocationService {
  StreamSubscription<Position>? _positionSubscription;
  StreamController<SosTrackingLocation>? _webStreamController;
  Timer? _webTimer;

  /// High-performance platform-specific location settings with Foreground service configs
  LocationSettings _getLocationSettings() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        forceLocationManager: false,
        intervalDuration: const Duration(seconds: 4),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationText: "CAMPULSE is broadcasting your coordinates to security dispatch.",
          notificationTitle: "🚨 Live Emergency Tracking Active",
          enableWakeLock: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        activityType: ActivityType.other,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );
  }

  Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }
    
    // Hardening: Request background always permission specifically for pocket tracking
    if (permission == LocationPermission.whileInUse) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied');
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: _getLocationSettings(),
    );
  }

  Stream<SosTrackingLocation> watchLocation() {
    if (kIsWeb) {
      _webStreamController?.close();
      _webStreamController = StreamController<SosTrackingLocation>.broadcast();
      _webTimer?.cancel();
      _webTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
        try {
          final position = await getCurrentLocation();
          if (_webStreamController?.isClosed == false) {
            _webStreamController?.add(SosTrackingLocation(
              latitude: position.latitude,
              longitude: position.longitude,
              speed: position.speed,
              timestamp: DateTime.now(),
            ));
          }
        } catch (e) {
          // Ignore polling errors
        }
      });
      return _webStreamController!.stream;
    }

    return Geolocator.getPositionStream(
      locationSettings: _getLocationSettings(),
    ).map((position) => SosTrackingLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      speed: position.speed,
      timestamp: DateTime.now(),
    ));
  }

  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _webTimer?.cancel();
    _webTimer = null;
    _webStreamController?.close();
    _webStreamController = null;
  }
}
