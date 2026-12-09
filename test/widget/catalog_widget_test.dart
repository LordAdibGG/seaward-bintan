import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/presentation/screens/catalog/catalog_screen.dart';
import '../helpers/fake_repositories.dart';

void main() {
  testWidgets('TC-15 & TC-58: Catalog screen displays search bar and category filter chips', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          biotaRepositoryProvider.overrideWithValue(FakeBiotaRepository()),
        ],
        child: const MaterialApp(
          home: CatalogScreen(),
        ),
      ),
    );
    await tester.pump();

    // Verify search and category filter elements
    expect(find.text('Katalog Biota Laut Bintan'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Semua Kategori'), findsOneWidget);
    expect(find.text('Mamalia Laut'), findsOneWidget);
    expect(find.text('Reptil Laut'), findsOneWidget);
    expect(find.text('Ikan'), findsOneWidget);
  });
}
