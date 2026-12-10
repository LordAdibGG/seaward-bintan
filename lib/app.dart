import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/router/app_router.dart';
import 'package:seaward/core/services/notification_service.dart';
import 'package:seaward/core/theme/app_theme.dart';

class SeaWardApp extends ConsumerWidget {
  const SeaWardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    // Aktifkan listener auto-sync draf offline sejak awal aplikasi berjalan
    ref.watch(draftSyncServiceProvider);

    // Hubungkan ketukan notifikasi (foreground/background/terminated) ke GoRouter
    NotificationService.instance.setNotificationTapHandler((route) {
      if (route.isNotEmpty) {
        router.push(route);
      }
    });

    return MaterialApp.router(
      title: 'SeaWard',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
