import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/routes/app_router.dart';
import 'core/storage/storage_service.dart';
import 'core/constants/app_constants.dart';
import 'core/widgets/global_broadcast_wrapper.dart';

import 'firebase_options.dart';
import 'features/sos/data/services/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint("Handling a background message: ${message.messageId}");
  
  // Force a heavy vibration when a push notification comes in the background
  final notificationService = NotificationService();
  await notificationService.init();
  await notificationService.triggerHeavyVibration();
}

// ─────────────────────────────────────────────────────────────────────────────
// App Entry Point
//
// Bootstrap sequence:
//  1. Flutter + system UI setup
//  2. Firebase initialisation (graceful degradation in dev without google-services)
//  3. SharedPreferences → StorageService
//  4. ProviderScope + override for storage
//  5. Reactive MaterialApp.router driven by GoRouter + AuthNotifier
// ─────────────────────────────────────────────────────────────────────────────
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Guard framework exceptions silently to avoid red-screens or crashes
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('[CAMPULSE EXCEPTION GUARD] Framework Error: ${details.exception}');
  };

  // Ultra-lightweight crash safety shield: Replace red-screen of death for layout failures cleanly
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shield_outlined, color: Colors.redAccent, size: 36),
            const SizedBox(height: 12),
            const Text(
              "CAMPULSE RECOVERY SHIELD ACTIVE",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 0.5),
            ),
            const SizedBox(height: 4),
            const Text(
              "Layout recovered gracefully from an unexpected builder error.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    ));
  };

  // Lock to portrait for initial release (landscape can be enabled per-screen later)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // System overlay style — matches the navy splash screen
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  // Firebase initialisation
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    // Setup Notification Service and FCM
    final notificationService = NotificationService();
    await notificationService.init();
    await notificationService.initFCM();
  } catch (e) {
    // Expected in dev before google-services.json is added.
    // The app degrades gracefully — auth screens will show Firebase errors.
    debugPrint('[CAMPULSE] Firebase init skipped: $e');
  }

  // Local persistence
  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
      ],
      child: const CampulseApp(),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
class CampulseApp extends ConsumerWidget {
  const CampulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      
      builder: (context, child) {
        return GlobalBroadcastWrapper(
          child: child ?? const SizedBox.shrink(),
        );
      },

      // Localisation for form validators
      localizationsDelegates: const [
        // FormBuilderLocalizations.delegate, // enable when adding localisation
      ],

      // Global scroll behaviour — removes the blue overscroll glow on Android
      scrollBehavior: const _CampulseScrollBehavior(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class _CampulseScrollBehavior extends ScrollBehavior {
  const _CampulseScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    // Use a stretch overscroll on Android (Material 3 style), no blue glow
    return child;
  }
}
