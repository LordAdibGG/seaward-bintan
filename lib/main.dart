import 'dart:async';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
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

  // Inisialisasi Firebase Core (wajib sebelum mengakses layanan Firebase apa pun)
  String? firebaseInitError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 10));

    // Konfigurasi offline persistence Firestore secara eksplisit dengan batas cache 100 MB
    if (!kIsWeb) {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: 100 * 1024 * 1024,
      );
      // Daftarkan background message handler FCM
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
  } catch (e) {
    firebaseInitError = e.toString();
    logger.e('Firebase initialization error: $e');
  }

  // Pasang global error handlers SETELAH Firebase siap
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    if (firebaseInitError == null) {
      FirebaseSuiteService.instance.logErrorEvent(
        'flutter_error',
        details.exception.runtimeType.toString(),
      );
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    logger.e('Uncaught platform error: $error');
    if (firebaseInitError == null) {
      FirebaseSuiteService.instance.logErrorEvent(
        'platform_error',
        error.runtimeType.toString(),
      );
    }
    // Di mode debug biarkan uncaught exception terlihat jelas; di release cegah crash mendadak
    return kReleaseMode;
  };

  if (firebaseInitError != null) {
    runApp(_FirebaseInitErrorApp(errorDetails: firebaseInitError));
    return;
  }

  // Initialize local SQLite database
  try {
    await LocalDatabaseService.instance.initialize();
  } catch (e) {
    logger.e('Local database initialization warning: $e');
  }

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

class _FirebaseInitErrorApp extends StatelessWidget {
  final String errorDetails;
  const _FirebaseInitErrorApp({required this.errorDetails});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 56,
                    color: Color(0xFFD32F2F),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gagal Menginisialisasi Layanan SeaWard',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    kReleaseMode
                        ? 'Pastikan perangkat terhubung ke internet lalu buka ulang aplikasi.'
                        : errorDetails,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
