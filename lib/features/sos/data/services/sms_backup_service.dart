import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:telephony/telephony.dart';
import 'package:campulse/core/config/emergency_config.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../map/data/mock_campus_buildings.dart';
import '../../../map/domain/campus_building.dart';
import '../../presentation/providers/safety_state_manager.dart';
import '../../presentation/providers/sos_providers.dart';

final smsBackupServiceProvider = Provider<SmsBackupService>((ref) {
  final service = SmsBackupService(ref);
  // Auto-initialize SMS receiver to parse official updates offline
  service.initSMSListener();
  return service;
});

class SmsBackupService {
  final Ref _ref;
  final Telephony telephony = Telephony.instance;

  SmsBackupService(this._ref);

  /// Automatically computes distance to snaps to the closest campus landmark name.
  String _getClosestCampusLandmark(double lat, double lng) {
    CampusBuilding? closest;
    double minDistance = double.infinity;

    for (final building in gitBuildingsOverlay) {
      final double dy = building.position.latitude - lat;
      final double dx = building.position.longitude - lng;
      final double dist = (dy * dy) + (dx * dx);
      if (dist < minDistance) {
        minDistance = dist;
        closest = building;
      }
    }

    if (closest != null) {
      return closest.name;
    }
    return "GIT Main Campus Bounds";
  }

  /// Automatic inbound SMS listener for offline status updates
  void initSMSListener() {
    try {
      telephony.listenIncomingSms(
        onNewMessage: (SmsMessage message) {
          final String? body = message.body;
          final String? sender = message.address;
          
          if (body != null && sender != null) {
            // Verify message is from an official emergency dispatch contact
            final isOfficial = sender.contains(EmergencyConfig.primaryHotline) || 
                               sender.contains(EmergencyConfig.backupHotline) ||
                               sender.contains(EmergencyConfig.patrolDesk);
                               
            if (isOfficial && body.contains("[CAMPULSE-DISPATCH]")) {
              print("Inbound offline command parsed: $body");
              
              if (body.contains("STATUS:RESOLVED")) {
                // Instantly resolve the offline state on the client side!
                _ref.read(sosControllerProvider.notifier).resolveIncident();
              }
            }
          }
        },
        listenInBackground: true,
      );
    } catch (e) {
      print("Offline SMS receiver initialization skipped/failed: $e");
    }
  }

  /// Sends the distress rescue beacon SMS. Tries primary hotline; if that fails or times out,
  /// automatically retries with backup hotline numbers, updating the global StateManager.
  Future<bool> sendSMSOFLBeacon() async {
    final stateNotifier = _ref.read(safetyStateManagerProvider.notifier);
    stateNotifier.setSmsDispatchStatus(SmsDispatchStatus.sending);

    try {
      final user = _ref.read(currentAppUserProvider);
      final fullName = user?.fullName ?? "GIT Student";
      final usn = user?.usn ?? "GIT22CSXXX";

      // 1. Get precise physical coordinates
      double lat = EmergencyConfig.defaultLat;
      double lng = EmergencyConfig.defaultLng;

      try {
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 4),
        );
        lat = pos.latitude;
        lng = pos.longitude;
        
        // Cache coordinates in StateManager
        stateNotifier.cacheLocation(LatLng(lat, lng));
      } catch (e) {
        print("Geolocator timed out or failed in dead-zone. Using last known location.");
        final cachedLoc = _ref.read(safetyStateManagerProvider).lastKnownLocation;
        if (cachedLoc != null) {
          lat = cachedLoc.latitude;
          lng = cachedLoc.longitude;
        }
      }

      // 2. Fetch the fallback plain text snap location name
      final snappedLandmark = _getClosestCampusLandmark(lat, lng);
      final timestamp = DateTime.now().toLocal().toString();

      // Zomato-Style Highly Compressed Safety Beacon
      final smsMessage = 
          "🚨 CAMPULSE SOS 🚨\n"
          "Student: $fullName\n"
          "USN: $usn\n"
          "Landmark: Near $snappedLandmark\n"
          "GPS: $lat,$lng\n"
          "Time: $timestamp\n"
          "Link: https://maps.google.com/?q=$lat,$lng\n"
          "[OFFLINE EMERGENCY BACKUP BEACON]";

      // List of priority hotline recipients
      final recipients = [
        EmergencyConfig.primaryHotline,
        EmergencyConfig.backupHotline,
        EmergencyConfig.patrolDesk,
      ];

      bool success = false;

      // 3. Android-specific silent background SMS execution
      try {
        final bool? isAndroid = await telephony.isSmsCapable;
        if (isAndroid == true) {
          final bool? permissionGranted = await telephony.requestPhoneAndSmsPermissions;
          if (permissionGranted == true) {
            for (final number in recipients) {
              print("Triggering background direct SMS transmission to: $number...");
              await telephony.sendSms(
                to: number,
                message: smsMessage,
              );
              success = true; // Programmatic transmit triggered successfully
            }
          }
        }
      } catch (e) {
        print("Silent background Telephony sending failed or unsupported. Falling back to url_launcher: $e");
      }

      // 4. iOS / Graceful Fallback using System SMS Gateway (url_launcher)
      if (!success) {
        for (final number in recipients) {
          print("Attempting manual SOS dispatch fallback to: $number...");
          final Uri smsUri = Uri(
            scheme: 'sms',
            path: number,
            queryParameters: <String, String>{
              'body': smsMessage,
            },
          );

          if (await canLaunchUrl(smsUri)) {
            final launched = await launchUrl(smsUri);
            if (launched) {
              success = true;
              break; // Stop at first successfully launched fallback recipient
            }
          }
        }
      }

      if (success) {
        stateNotifier.setSmsDispatchStatus(SmsDispatchStatus.success);
        return true;
      } else {
        // Ultimate Safe Fallback: launch default dialer as backup
        final Uri backupDialUri = Uri(
          scheme: 'tel',
          path: EmergencyConfig.primaryHotline,
        );
        if (await canLaunchUrl(backupDialUri)) {
          await launchUrl(backupDialUri);
        }
        stateNotifier.setSmsDispatchStatus(SmsDispatchStatus.failed);
      }
    } catch (e) {
      print("SMS Dispatch critical failure: $e");
      stateNotifier.setSmsDispatchStatus(SmsDispatchStatus.failed);
    }
    return false;
  }
}
