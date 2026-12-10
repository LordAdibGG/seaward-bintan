import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/router/app_router.dart';
import 'package:seaward/data/models/user_model.dart';

void main() {
  group('GoRouter single-back navigation & RouterRefreshNotifier', () {
    testWidgets(
      'Single Back from /redeem-points returns immediately even when currentUserProfileProvider is invalidated after push',
      (WidgetTester tester) async {
        int points = 40;
        final profileProvider = FutureProvider<UserModel?>((ref) async {
          return UserModel(
            id: 'uid-admin-1',
            nama: 'LordAdibGG',
            email: 'admin@seaward.id',
            peran: 'admin',
            statusAkun: 'aktif',
            points: points,
            waktuDaftar: DateTime(2026, 1, 1),
          );
        });

        final guardProvider = Provider<RouterAuthGuardState>((ref) {
          final profile = ref.watch(profileProvider).valueOrNull;
          return (
            uid: 'uid-admin-1',
            isAdmin: profile?.isAdmin,
            isActive: profile?.isActive,
          );
        });

        final refreshNotifier = RouterRefreshNotifier();
        addTearDown(refreshNotifier.dispose);

        final routerProvider = Provider<GoRouter>((ref) {
          ref.listen<RouterAuthGuardState>(guardProvider, (prev, next) {
            if (prev != next) {
              refreshNotifier.trigger();
            }
          });
          return GoRouter(
            initialLocation: '/home',
            refreshListenable: refreshNotifier,
            routes: [
              StatefulShellRoute.indexedStack(
                builder: (context, state, shell) => shell,
                branches: [
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: '/home',
                        builder: (context, state) => Consumer(
                          builder: (context, ref, _) {
                            final profile = ref.watch(profileProvider).valueOrNull;
                            return Scaffold(
                              appBar: AppBar(title: const Text('Beranda')),
                              body: Column(
                                children: [
                                  Text('Poin: ${profile?.points ?? 0}'),
                                  ElevatedButton(
                                    onPressed: () async {
                                      await context.push('/redeem-points');
                                      points = 20;
                                      ref.invalidate(profileProvider);
                                    },
                                    child: const Text('Tukar Poin'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: '/redeem-points',
                builder: (context, state) => Scaffold(
                  appBar: AppBar(title: const Text('Tukar Poin Jadi Uang')),
                  body: const Center(child: Text('Form Tukar Poin')),
                ),
              ),
            ],
          );
        });

        await tester.pumpWidget(
          ProviderScope(
            child: Consumer(
              builder: (context, ref, _) {
                final router = ref.watch(routerProvider);
                return MaterialApp.router(routerConfig: router);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Masuk ke /redeem-points dari Beranda
        expect(find.text('Beranda'), findsOneWidget);
        await tester.tap(find.text('Tukar Poin'));
        await tester.pumpAndSettle();
        expect(find.text('Tukar Poin Jadi Uang'), findsOneWidget);

        // 2. Tekan tombol Back AppBar SATU KALI -> harus langsung kembali ke Beranda
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Tukar Poin Jadi Uang'), findsNothing);
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Poin: 20'), findsOneWidget);

        // 3. Masuk lagi ke /redeem-points lalu uji tombol Back sistem Android (1x)
        await tester.tap(find.text('Tukar Poin'));
        await tester.pumpAndSettle();
        expect(find.text('Tukar Poin Jadi Uang'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Tukar Poin Jadi Uang'), findsNothing);
        expect(find.text('Beranda'), findsOneWidget);
      },
    );

    testWidgets(
      'RouterRefreshNotifier post-frame trigger does not re-open popped route even when auth refresh fires right after pop',
      (WidgetTester tester) async {
        final refreshNotifier = RouterRefreshNotifier();
        addTearDown(refreshNotifier.dispose);

        final router = GoRouter(
          initialLocation: '/home',
          refreshListenable: refreshNotifier,
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => Scaffold(
                appBar: AppBar(title: const Text('Beranda')),
                body: ElevatedButton(
                  onPressed: () async {
                    await context.push('/redeem-points');
                    // Simulasi refresh router terpanggil tepat di microtask setelah pop
                    refreshNotifier.trigger();
                  },
                  child: const Text('Tukar Poin'),
                ),
              ),
            ),
            GoRoute(
              path: '/redeem-points',
              builder: (context, state) => Scaffold(
                appBar: AppBar(title: const Text('Tukar Poin Jadi Uang')),
                body: const Text('Detail Tukar Poin'),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tukar Poin'));
        await tester.pumpAndSettle();
        expect(find.text('Tukar Poin Jadi Uang'), findsOneWidget);

        // Satu kali Back harus tetap keluar dari /redeem-points walau trigger() terpanggil segera
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.text('Tukar Poin Jadi Uang'), findsNothing);
        expect(find.text('Beranda'), findsOneWidget);
      },
    );

    test('routerAuthGuardProvider ignores point balance changes but reacts to role/status changes', () async {
      var mockProfile = UserModel(
        id: 'u1',
        nama: 'Budi',
        email: 'budi@seaward.id',
        peran: 'pengguna',
        statusAkun: 'aktif',
        points: 20,
        waktuDaftar: DateTime(2026, 1, 1),
      );

      final container = ProviderContainer(
        overrides: [
          authStateStreamProvider.overrideWith((ref) => const Stream.empty()),
          currentUserProfileProvider.overrideWith((ref) async => mockProfile),
        ],
      );
      addTearDown(container.dispose);

      var triggerCount = 0;
      container.listen<RouterAuthGuardState>(
        routerAuthGuardProvider,
        (prev, next) {
          if (prev != next) triggerCount++;
        },
      );

      // Tunggu FutureProvider selesai & flush microtask Riverpod
      await container.read(currentUserProfileProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(triggerCount, 1);

      // Perubahan poin (20 -> 40) + invalidate tidak boleh memicu refresh router
      mockProfile = mockProfile.copyWith(points: 40);
      container.invalidate(currentUserProfileProvider);
      await container.read(currentUserProfileProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(triggerCount, 1);

      // Perubahan statusAkun menjadi nonaktif HARUS memicu refresh router
      mockProfile = mockProfile.copyWith(statusAkun: 'nonaktif');
      container.invalidate(currentUserProfileProvider);
      await container.read(currentUserProfileProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(triggerCount, 2);

      // Perubahan peran menjadi admin HARUS memicu refresh router
      mockProfile = mockProfile.copyWith(peran: 'admin');
      container.invalidate(currentUserProfileProvider);
      await container.read(currentUserProfileProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(triggerCount, 3);
    });
  });
}
