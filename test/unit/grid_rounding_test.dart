import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/utils/grid_calculator.dart';

void main() {
  group('BR-04 & TC-54: Grid Coordinates Calculation (round half away from zero)', () {
    test('standard coordinates round correctly to 1 decimal place integer', () {
      // 1.14 -> 11, 104.26 -> 1043
      expect(GridCalculator.calculateKisiLintang(1.14), equals(11));
      expect(GridCalculator.calculateKisiBujur(104.26), equals(1043));
    });

    test('exact boundary 1.05 and 1.0499 (TC-54 edge cases)', () {
      // 1.05 * 10 = 10.5 -> 11
      expect(GridCalculator.calculateKisiLintang(1.05), equals(11));
      // 1.0499 * 10 = 10.499 -> 10
      expect(GridCalculator.calculateKisiLintang(1.0499), equals(10));
    });

    test('longitude edge cases 104.15 and 104.1499 (TC-54 edge cases)', () {
      // 104.15 * 10 = 1041.5 -> 1042
      expect(GridCalculator.calculateKisiBujur(104.15), equals(1042));
      // 104.1499 * 10 = 1041.499 -> 1041
      expect(GridCalculator.calculateKisiBujur(104.1499), equals(1041));
    });

    test('display latitude and longitude reverse mapping', () {
      expect(GridCalculator.getDisplayLatitude(11), closeTo(1.1, 0.001));
      expect(GridCalculator.getDisplayLongitude(1043), closeTo(104.3, 0.001));
    });

    test('area naming covers northern, southern, and eastern Bintan waters', () {
      final northArea = GridCalculator.getAreaName(12, 1042);
      expect(northArea, contains('Utara Bintan'));

      final southArea = GridCalculator.getAreaName(8, 1042);
      expect(southArea, contains('Selatan Bintan'));

      final eastArea = GridCalculator.getAreaName(10, 1046);
      expect(eastArea, contains('Timur Bintan'));
    });
  });
}
