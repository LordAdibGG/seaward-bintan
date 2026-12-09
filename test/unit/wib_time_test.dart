import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';

void main() {
  group('BR-07 & TC-57: WIB (UTC+7) Date and Time Utilities', () {
    test('converts UTC midnight to WIB correctly (+7 hours)', () {
      final utcDate = DateTime.utc(2026, 10, 15, 0, 0, 0);
      final wibDate = WibDateUtils.toWib(utcDate);

      expect(wibDate.year, equals(2026));
      expect(wibDate.month, equals(10));
      expect(wibDate.day, equals(15));
      expect(wibDate.hour, equals(7));
    });

    test('midnight WIB transition rollover (17:00 UTC = 00:00 WIB next day)', () {
      // 17:00 UTC on 15 Oct -> 00:00 WIB on 16 Oct
      final utcTransition = DateTime.utc(2026, 10, 15, 17, 0, 0);
      final dateStr = WibDateUtils.formatWibDateString(utcTransition);

      expect(dateStr, equals('2026-10-16'));
    });

    test('daily quota document ID format is {userId}_{YYYY-MM-DD_WIB}', () {
      final testDate = DateTime.utc(2026, 10, 15, 10, 0, 0); // 17:00 WIB 15 Oct
      final docId = WibDateUtils.getDailyQuotaDocId('user123', testDate);

      expect(docId, equals('user123_2026-10-15'));
    });

    test('detects date older than 30 days correctly (FR-13d)', () {
      final now = DateTime(2026, 10, 31);
      final oldDate = DateTime(2026, 9, 30); // 31 days difference
      final recentDate = DateTime(2026, 10, 10); // 21 days difference

      expect(WibDateUtils.isOlderThan30Days(oldDate, now), isTrue);
      expect(WibDateUtils.isOlderThan30Days(recentDate, now), isFalse);
    });

    test('detects future date correctly', () {
      final now = DateTime(2026, 10, 15);
      final futureDate = DateTime(2026, 10, 16);
      final pastDate = DateTime(2026, 10, 14);

      expect(WibDateUtils.isFutureDate(futureDate, now), isTrue);
      expect(WibDateUtils.isFutureDate(pastDate, now), isFalse);
    });
  });
}
