import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:flutter/services.dart' show rootBundle;

class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _notificationsPlugin.initialize(settings: initializationSettings);
  }

  /// Initializes Firebase Cloud Messaging and subscribes to the admin topic
  Future<void> initFCM() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      criticalAlert: true,
    );
    // Admins will subscribe to this topic to receive SOS alerts
    await messaging.subscribeToTopic('admin_emergency_alerts');
  }

  /// Generates OAuth2 Token from the local Service Account JSON
  Future<String> _getAccessToken() async {
    try {
      final jsonString = await rootBundle.loadString('assets/service_account.json');
      final accountCredentials = auth.ServiceAccountCredentials.fromJson(jsonString);
      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
      final authClient = await auth.clientViaServiceAccount(accountCredentials, scopes);
      final token = authClient.credentials.accessToken.data;
      authClient.close();
      return token;
    } catch (e) {
      debugPrint("Error generating FCM token: $e");
      return '';
    }
  }

  /// Sends a real Push Notification to all admins via FCM HTTP v1 API
  Future<void> sendFCMAlert(String title, String body) async {
    final token = await _getAccessToken();
    if (token.isEmpty) {
      debugPrint("FCM Token empty. Cannot send push.");
      return;
    }

    try {
      // Note: Replace campulse-93fae with your actual project ID if different
      final String fcmUrl = 'https://fcm.googleapis.com/v1/projects/campulse-93fae/messages:send';
      
      final Map<String, dynamic> message = {
        'message': {
          'topic': 'admin_emergency_alerts',
          'notification': {
            'title': title,
            'body': body,
          },
          'android': {
            'priority': 'high',
            'notification': {
              'channel_id': 'emergency_admin_alerts',
              'sound': 'default',
              'default_vibrate_timings': true,
              'notification_priority': 'PRIORITY_MAX'
            }
          },
          'apns': {
            'payload': {
              'aps': {
                'sound': 'default',
                'interruption-level': 'critical'
              }
            }
          }
        }
      };

      final response = await http.post(
        Uri.parse(fcmUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(message),
      );

      if (response.statusCode == 200) {
        debugPrint("FCM Push sent successfully");
      } else {
        debugPrint("FCM Push failed: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error sending FCM: $e");
    }
  }

  /// Triggers a loud, high-priority heads-up notification for Admins/Security
  Future<void> showAdminEmergencyAlert(String title, String body) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'emergency_admin_alerts',
      'Emergency Admin Alerts',
      channelDescription: 'High priority alerts for incoming SOS emergencies',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'EMERGENCY ALERT',
      color: Color(0xFFFF0000),
      enableVibration: true,
      playSound: true,
      fullScreenIntent: true,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _notificationsPlugin.show(
      id: DateTime.now().millisecond,
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
    );

    // Vibrate intensely for incoming admin alert
    triggerHeavyVibration();
  }

  /// Triggers a local notification for the user to confirm SOS is active
  Future<void> showUserSosActiveAlert() async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'user_sos_active',
      'SOS Active Status',
      channelDescription: 'Shows that your SOS is currently broadcasting',
      importance: Importance.high,
      priority: Priority.high,
      ongoing: true, // Sticky notification
      color: Color(0xFF06FFA5),
      enableVibration: true,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _notificationsPlugin.show(
      id: 0, // Keep ID 0 so it replaces itself
      title: 'SOS BROADCASTING LIVE',
      body: 'Help is on the way. Tap to view live ETA.',
      notificationDetails: platformChannelSpecifics,
    );

    // Vibrate to confirm physical trigger
    triggerHeavyVibration();
  }

  Future<void> clearUserSosAlert() async {
    await _notificationsPlugin.cancelAll();
    Vibration.cancel();
  }

  Future<void> triggerHeavyVibration() async {
    bool? hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      // Vibrate pattern: wait 0, vibrate 500, wait 200, vibrate 500, wait 200, vibrate 1000
      Vibration.vibrate(pattern: [0, 500, 200, 500, 200, 1000]);
    }
  }
}
