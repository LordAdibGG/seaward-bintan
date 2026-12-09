import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/utils/bbox_validator.dart';

void main() {
  group('BR-03 & TC-46 & TC-57: Bintan Bounding Box Validation (0.5-1.6 LU, 103.8-105.0 BT)', () {
    test('coordinates strictly inside Bintan waters are accepted', () {
      // Lagoi (North Bintan)
      expect(BBoxValidator.isInBintanWaters(1.18, 104.35), isTrue);
      // Trikora (East Bintan)
      expect(BBoxValidator.isInBintanWaters(1.02, 104.60), isTrue);
      // Tanjungpinang (Southwest)
      expect(BBoxValidator.isInBintanWaters(0.92, 104.45), isTrue);
    });

    test('exact boundary limits are accepted', () {
      // Min bounds
      expect(BBoxValidator.isInBintanWaters(0.5, 103.8), isTrue);
      // Max bounds
      expect(BBoxValidator.isInBintanWaters(1.6, 105.0), isTrue);
    });

    test('coordinates slightly outside bounding box are rejected (TC-46)', () {
      // Too far north (1.61)
      expect(BBoxValidator.isInBintanWaters(1.61, 104.5), isFalse);
      // Too far south (0.49)
      expect(BBoxValidator.isInBintanWaters(0.49, 104.5), isFalse);
      // Too far west (103.79)
      expect(BBoxValidator.isInBintanWaters(1.0, 103.79), isFalse);
      // Too far east (105.01)
      expect(BBoxValidator.isInBintanWaters(1.0, 105.01), isFalse);
    });

    test('validateCoordinates returns descriptive error message for outside points', () {
      final msg = BBoxValidator.validateCoordinates(2.5, 104.0);
      expect(msg, isNotNull);
      expect(msg, contains('Pulau Bintan'));
    });

    test('validateCoordinates returns null for valid point', () {
      final msg = BBoxValidator.validateCoordinates(1.1, 104.4);
      expect(msg, isNull);
    });
  });
}
