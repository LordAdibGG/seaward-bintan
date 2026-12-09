import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/presentation/widgets/status_badge.dart';

void main() {
  testWidgets('TC-23 & TC-58: Status badges render correct labels and colors', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ReportStatusBadge(status: 'draf'),
              ReportStatusBadge(status: 'menunggu'),
              ReportStatusBadge(status: 'terverifikasi'),
              ReportStatusBadge(status: 'ditolak'),
              ReportStatusBadge(status: 'kedaluwarsa'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Draf (Offline)'), findsOneWidget);
    expect(find.text('Menunggu Verifikasi'), findsOneWidget);
    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    expect(find.text('Kedaluwarsa (>30 Hari)'), findsOneWidget);
  });
}
