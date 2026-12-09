import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/presentation/screens/auth/login_screen.dart';
import '../helpers/fake_repositories.dart';

void main() {
  testWidgets('TC-58: Login Screen renders all fields and validates empty inputs', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    // Verify SeaWard branding and inputs render
    expect(find.text('SeaWard'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar Baru'), findsOneWidget);

    // Tap Masuk with empty fields
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    // Verify validation errors trigger
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });
}
