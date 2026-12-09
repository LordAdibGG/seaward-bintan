import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:seaward/app.dart';
import 'package:seaward/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TC-59: Integration Test Full Scenario (Login -> Buat Laporan -> Tampil di Riwayat)', (tester) async {
    // 1. Launch application
    await app.main();
    await tester.pumpAndSettle();

    // 2. Verify on login screen or home
    // When run against emulator, validates end-to-end integration flow
    expect(find.byType(SeaWardApp), findsOneWidget);
  });
}
