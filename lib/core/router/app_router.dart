import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/services/firebase_suite_service.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/quiz_model.dart';
import 'package:seaward/data/models/report_model.dart';
import 'package:seaward/presentation/screens/admin/admin_catalog_screen.dart';
import 'package:seaward/presentation/screens/admin/admin_dashboard_screen.dart';
import 'package:seaward/presentation/screens/admin/admin_payout_settings_screen.dart';
import 'package:seaward/presentation/screens/admin/admin_reports_screen.dart';
import 'package:seaward/presentation/screens/admin/admin_user_detail_screen.dart';
import 'package:seaward/presentation/screens/admin/admin_users_screen.dart';
import 'package:seaward/presentation/screens/admin/admin_verify_screen.dart';
import 'package:seaward/presentation/screens/admin/admin_withdrawals_screen.dart';
import 'package:seaward/presentation/screens/auth/forgot_password_screen.dart';
import 'package:seaward/presentation/screens/auth/login_screen.dart';
import 'package:seaward/presentation/screens/auth/privacy_policy_screen.dart';
import 'package:seaward/presentation/screens/auth/register_screen.dart';
import 'package:seaward/presentation/screens/catalog/biota_detail_screen.dart';
import 'package:seaward/presentation/screens/catalog/catalog_screen.dart';
import 'package:seaward/presentation/screens/contact/contact_screen.dart';
import 'package:seaward/presentation/screens/dashboard/home_screen.dart';
import 'package:seaward/presentation/screens/education/article_detail_screen.dart';
import 'package:seaward/presentation/screens/education/article_list_screen.dart';
import 'package:seaward/presentation/screens/notification/notification_screen.dart';
import 'package:seaward/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:seaward/presentation/screens/points/redeem_points_screen.dart';
import 'package:seaward/presentation/screens/points/withdrawal_history_screen.dart';
import 'package:seaward/presentation/screens/profile/favorites_screen.dart';
import 'package:seaward/presentation/screens/profile/profile_screen.dart';
import 'package:seaward/presentation/screens/profile/settings_screen.dart';
import 'package:seaward/presentation/screens/quiz/quiz_history_screen.dart';
import 'package:seaward/presentation/screens/quiz/quiz_list_screen.dart';
import 'package:seaward/presentation/screens/quiz/quiz_play_screen.dart';
import 'package:seaward/presentation/screens/report/create_report_screen.dart';
import 'package:seaward/presentation/screens/report/public_reports_screen.dart';
import 'package:seaward/presentation/screens/report/report_detail_screen.dart';
import 'package:seaward/presentation/screens/report/report_history_screen.dart';
import 'package:seaward/presentation/screens/splash/splash_screen.dart';
import 'package:seaward/presentation/widgets/main_scaffold_shell.dart';

/// Snapshot minimal status autentikasi & peran yang benar-benar memengaruhi
/// keputusan redirect [GoRouter]. Perubahan data non-routing (seperti saldo poin
/// atau nama profil) tidak memicu refresh router sehingga tidak mengganggu
/// transisi pop/back navigasi.
typedef RouterAuthGuardState = ({
  String? uid,
  bool? isAdmin,
  bool? isActive,
});

final routerAuthGuardProvider = Provider<RouterAuthGuardState>((ref) {
  final authUser = ref.watch(authStateStreamProvider).valueOrNull;
  final profile = ref.watch(currentUserProfileProvider).valueOrNull;
  return (
    uid: authUser?.uid,
    isAdmin: profile?.isAdmin,
    isActive: profile?.isActive,
  );
});

class RouterRefreshNotifier extends ChangeNotifier {
  bool _disposed = false;
  bool _scheduled = false;

  /// Menjadwalkan refresh pada post-frame agar berjalan SETELAH
  /// `Router._reportRouteInformation` selesai menyinkronkan stack terbaru pasca
  /// `pop()`, mencegah `GoRouteInformationProvider` mem-parse ulang rute lama.
  void trigger() {
    if (_disposed || _scheduled) return;
    _scheduled = true;
    final scheduler = SchedulerBinding.instance;
    scheduler.addPostFrameCallback((_) {
      _scheduled = false;
      if (!_disposed) {
        notifyListeners();
      }
    });
    scheduler.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier();

  ref.listen<RouterAuthGuardState>(routerAuthGuardProvider, (prev, next) {
    if (prev != next) {
      refreshNotifier.trigger();
    }
  });
  ref.onDispose(refreshNotifier.dispose);

  final observer = FirebaseSuiteService.instance.analyticsObserver;

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    observers: observer != null ? [observer] : const [],
    redirect: (context, state) {
      final authState = ref.read(authStateStreamProvider);
      final userProfile = ref.read(currentUserProfileProvider);
      final isLoggedIn = authState.valueOrNull != null;
      final loc = state.matchedLocation;

      final isPublicRoute = loc == '/splash' ||
          loc == '/onboarding' ||
          loc == '/login' ||
          loc == '/register' ||
          loc == '/forgot-password' ||
          loc == '/privacy-policy';

      // 1. Biarkan splash menangani animasi & navigasi awal
      if (loc == '/splash') {
        return null;
      }

      // 2. Belum login tapi mencoba mengakses rute terproteksi
      if (!isLoggedIn && !isPublicRoute) {
        return '/login';
      }

      final profile = userProfile.valueOrNull;

      // 3. Blokir akun nonaktif dari seluruh rute terproteksi
      if (isLoggedIn && profile != null && !profile.isActive && !isPublicRoute) {
        return '/login';
      }

      // 4. Sudah login dan masih berada di halaman auth
      if (isLoggedIn && (loc == '/login' || loc == '/register')) {
        if (profile != null && !profile.isActive) return null;
        final isAdmin = profile?.isAdmin ?? false;
        return isAdmin ? '/admin/dashboard' : '/home';
      }

      // 5. Proteksi ketat rute /admin/* (izinkan saat reload hanya jika profil sebelumnya sudah admin)
      if (loc.startsWith('/admin')) {
        final isAdmin = profile?.isAdmin ?? false;
        if (!isAdmin) {
          return '/home';
        }
      }

      return null;
    },
    routes: [
      // Splash & Onboarding
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Auth Routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/privacy-policy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),

      // Main Navigation Shell (5 Tabs per Section 4.5)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainScaffoldShell(navigationShell: navigationShell);
        },
        branches: [
          // Tab 0: Beranda
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          // Tab 1: Katalog
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/catalog',
                builder: (context, state) => const CatalogScreen(),
              ),
            ],
          ),
          // Tab 2: Lapor
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/report',
                builder: (context, state) {
                  final prefilledBiota = state.extra as BiotaModel?;
                  return CreateReportScreen(prefilledBiota: prefilledBiota);
                },
              ),
            ],
          ),
          // Tab 3: Edukasi
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/education',
                builder: (context, state) => const ArticleListScreen(),
              ),
            ],
          ),
          // Tab 4: Profil
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Catalog Detail
      GoRoute(
        path: '/catalog/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return BiotaDetailScreen(biotaId: id);
        },
      ),

      // Report Sub-routes
      GoRoute(
        path: '/report-history',
        builder: (context, state) => const ReportHistoryScreen(),
      ),
      GoRoute(
        path: '/report-detail/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final report = state.extra as ReportModel?;
          return ReportDetailScreen(reportId: id, report: report);
        },
      ),
      GoRoute(
        path: '/public-reports',
        builder: (context, state) => const PublicReportsScreen(),
      ),

      // Education & Quiz Sub-routes
      GoRoute(
        path: '/article/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ArticleDetailScreen(articleId: id);
        },
      ),
      GoRoute(
        path: '/quizzes',
        builder: (context, state) => const QuizListScreen(),
      ),
      GoRoute(
        path: '/quiz/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final quiz = state.extra as QuizModel?;
          if (id.isEmpty && quiz == null) {
            return const QuizListScreen();
          }
          return QuizPlayScreen(
            key: ValueKey('quiz_play_${quiz?.id ?? id}'),
            quiz: quiz,
            quizId: id,
          );
        },
      ),
      GoRoute(
        path: '/quiz-history',
        builder: (context, state) => const QuizHistoryScreen(),
      ),

      // Contact & Favorites & Notifications
      GoRoute(
        path: '/emergency-contacts',
        builder: (context, state) => const ContactScreen(),
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/redeem-points',
        builder: (context, state) => const RedeemPointsScreen(),
      ),
      GoRoute(
        path: '/withdrawal-history',
        builder: (context, state) => const WithdrawalHistoryScreen(),
      ),

      // Admin Routes
      GoRoute(
        path: '/admin/dashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/reports',
        builder: (context, state) => const AdminReportsScreen(),
      ),
      GoRoute(
        path: '/admin/verify/:id',
        builder: (context, state) {
          final report = state.extra as ReportModel?;
          if (report == null) {
            return const AdminReportsScreen();
          }
          return AdminVerifyScreen(report: report);
        },
      ),
      GoRoute(
        path: '/admin/catalog',
        builder: (context, state) => const AdminCatalogScreen(),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => const AdminUsersScreen(),
      ),
      GoRoute(
        path: '/admin/users/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return AdminUserDetailScreen(mysqlUserId: id);
        },
      ),
      GoRoute(
        path: '/admin/withdrawals',
        builder: (context, state) => const AdminWithdrawalsScreen(),
      ),
      GoRoute(
        path: '/admin/payout-settings',
        builder: (context, state) => const AdminPayoutSettingsScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
