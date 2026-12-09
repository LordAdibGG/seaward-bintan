import 'dart:async';
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logger/logger.dart';
import 'package:seaward/app.dart';
import 'package:seaward/core/services/firebase_suite_service.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/core/services/notification_service.dart';
import 'package:seaward/firebase_options.dart';

final logger = Logger(
  printer: PrettyPrinter(
    methodCount: 0,
    errorMethodCount: 5,
    lineLength: 80,
    colors: true,
    printEmojis: false,
  ),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi data format tanggal bahasa Indonesia ('id_ID') untuk paket intl
  try {
    await initializeDateFormatting('id_ID', null);
  } catch (e) {
    logger.w('Locale date formatting initialization info: $e');
  }

  // Optimasi Memori & Image Cache agar scrolling gambar biota 60fps bebas lag
  PaintingBinding.instance.imageCache.maximumSize = 150;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 80 << 20; // 80 MB

  // Global Crash & Error Telemetry Guard (Firebase Analytics Diagnostic)
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    FirebaseSuiteService.instance.logErrorEvent(
      'flutter_error',
      details.exceptionAsString(),
    );
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    logger.e('Uncaught platform error: $error');
    FirebaseSuiteService.instance.logErrorEvent(
      'platform_error',
      error.toString(),
    );
    return true; // Prevent app crash on unhandled async error
  };

  // Set preferred orientations & edge-to-edge system bars (Android API 35+)
  try {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  } catch (_) {}

  // Initialize Firebase Core (safeguarded with timeout)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 6));
  } catch (e) {
    logger.e('Firebase initialization warning: $e');
  }

  // Initialize local SQLite database (safeguarded)
  try {
    await LocalDatabaseService.instance.initialize();
  } catch (e) {
    logger.e('Local database initialization warning: $e');
  }

  // Launch UI immediately for instant startup (zero lag), while FCM & Remote Config init in background
  runApp(
    const ProviderScope(
      child: SeaWardApp(),
    ),
  );

  // Non-blocking background initialization of FCM Push & Firebase Suite (Analytics + Remote Config)
  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  try {
    await NotificationService.instance.initialize();
  } catch (e) {
    logger.w('Notification service background init info: $e');
  }

  try {
    await FirebaseSuiteService.instance.initialize();
  } catch (e) {
    logger.w('Firebase suite background init info: $e');
  }
}
