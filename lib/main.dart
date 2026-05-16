import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/routes/app_router.dart';
import 'core/storage/storage_service.dart';
import 'core/constants/app_constants.dart';

import 'firebase_options.dart';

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
