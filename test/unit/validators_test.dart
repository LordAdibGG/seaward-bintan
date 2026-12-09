import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/core/utils/validators.dart';

void main() {
  group('Section 3.4 & TC-24 & TC-57: Input Validation Rules', () {
    test('email validation accepts valid and rejects invalid formats', () {
      expect(Validators.validateEmail('user@domain.com'), isNull);
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail('user@'), isNotNull);
    });

    test('password validation enforces minimum 8 characters', () {
      expect(Validators.validatePassword('12345678'), isNull);
      expect(Validators.validatePassword('1234567'), isNotNull); // 7 chars
      expect(Validators.validatePassword(''), isNotNull);
    });

    test('name validation enforces 2 to 50 characters', () {
      expect(Validators.validateName('A'), isNotNull); // 1 char
      expect(Validators.validateName('Adib Haryadi'), isNull);
      expect(Validators.validateName('A' * 51), isNotNull); // 51 chars
    });

    test('phone validation enforces optional 9 to 15 digits', () {
      expect(Validators.validatePhone(null), isNull); // Optional
      expect(Validators.validatePhone(''), isNull);   // Optional
      expect(Validators.validatePhone('0812345678'), isNull); // 10 digits
      expect(Validators.validatePhone('12345'), isNotNull);   // Too short (<9)
      expect(Validators.validatePhone('1' * 16), isNotNull);  // Too long (>15)
    });

    test('individual count enforces 1 to 999 range (TC-24)', () {
      expect(Validators.validateIndividualCount(1), isNull);
      expect(Validators.validateIndividualCount(999), isNull);
      expect(Validators.validateIndividualCount(0), isNotNull);    // Out of bounds
      expect(Validators.validateIndividualCount(1000), isNotNull); // Out of bounds
      expect(Validators.validateIndividualCount(-5), isNotNull);
    });

    test('notes validation allows empty and enforces max 500 characters', () {
      expect(Validators.validateNote(null), isNull);
      expect(Validators.validateNote('Catatan penemuan biota di pesisir'), isNull);
      expect(Validators.validateNote('A' * 501), isNotNull); // Exceeds 500
    });

    test('rejection reason enforces minimum 10 characters (BR-05)', () {
      expect(Validators.validateRejectionReason('Foto buram dan tidak tampak'), isNull); // >10 chars
      expect(Validators.validateRejectionReason('buram'), isNotNull); // <10 chars
      expect(Validators.validateRejectionReason(''), isNotNull);
    });

    test('photo count enforces 1 to 3 photos (FR-07)', () {
      expect(Validators.validatePhotoCount(1), isNull);
      expect(Validators.validatePhotoCount(3), isNull);
      expect(Validators.validatePhotoCount(0), isNotNull);
      expect(Validators.validatePhotoCount(4), isNotNull);
    });
  });
}
