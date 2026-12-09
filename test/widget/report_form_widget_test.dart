import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/presentation/screens/report/create_report_screen.dart';
import '../helpers/fake_repositories.dart';

void main() {
  testWidgets('TC-05 & TC-58: Report Form renders and rejects submission without photo', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          currentUserProfileProvider.overrideWith((ref) => Future.value(
                UserModel(
                  id: 'user_123',
                  nama: 'Pengguna Uji',
                  email: 'user@seaward.id',
                  peran: 'pengguna',
                  statusAkun: 'aktif',
                  waktuDaftar: DateTime.now(),
                ),
              )),
          reportRepositoryProvider.overrideWithValue(FakeReportRepository()),
          biotaRepositoryProvider.overrideWithValue(FakeBiotaRepository()),
          locationServiceProvider.overrideWithValue(FakeLocationService()),
        ],
        child: const MaterialApp(
          home: CreateReportScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify key fields
    expect(find.text('Buat Laporan Penemuan'), findsOneWidget);
    expect(find.text('Foto Bukti Penemuan * (1 - 3)'), findsOneWidget);
    expect(find.text('Kirim Laporan'), findsOneWidget);

    // Scroll to and tap Kirim Laporan without selecting photos
    await tester.ensureVisible(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    // Verify rejection snackbar appears
    expect(find.text('Minimal 1 foto bukti penemuan wajib disertakan.'), findsOneWidget);
  });
}
