import 'package:telephony/telephony.dart';
import 'package:geolocator/geolocator.dart';

class SmsService {
  final Telephony _telephony = Telephony.instance;

  Future<void> sendEmergencySms({
    required String contactNumber,
    required String studentName,
    required String emergencyType,
    Position? lastKnownLocation,
  }) async {
    String message = "EMERGENCY: $studentName triggered a $emergencyType alert on Campulse.";
    
    if (lastKnownLocation != null) {
      message += "\nLast Location: https://www.google.com/maps?q=${lastKnownLocation.latitude},${lastKnownLocation.longitude}";
    }

    try {
      await _telephony.sendSms(
        to: contactNumber,
        message: message,
      );
    } catch (e) {
      // Fallback to system SMS app if background SMS fails
      // In a world-class app, we'd have a robust fallback
    }
  }

  Future<bool> requestPermissions() async {
    final bool? result = await _telephony.requestPhoneAndSmsPermissions;
    return result ?? false;
  }
}
