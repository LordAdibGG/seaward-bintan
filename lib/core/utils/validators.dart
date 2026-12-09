import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/utils/wib_date_utils.dart';

/// Central input validator per SRS Section 3.4 Data Validation Rules
class Validators {
  Validators._();

  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Validates email address format
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    final trimmed = value.trim();
    if (!_emailRegExp.hasMatch(trimmed)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  /// Validates password (min 8 chars)
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (value.length < AppConstants.minPasswordLength) {
      return 'Kata sandi minimal ${AppConstants.minPasswordLength} karakter';
    }
    return null;
  }

  /// Validates full name (2 to 50 chars)
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama lengkap wajib diisi';
    }
    final trimmed = value.trim();
    if (trimmed.length < AppConstants.minNameLength) {
      return 'Nama minimal ${AppConstants.minNameLength} karakter';
    }
    if (trimmed.length > AppConstants.maxNameLength) {
      return 'Nama maksimal ${AppConstants.maxNameLength} karakter';
    }
    return null;
  }

  /// Validates optional phone number (9-15 digits)
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Optional
    }
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < AppConstants.minPhoneDigits ||
        digitsOnly.length > AppConstants.maxPhoneDigits) {
      return 'Nomor telepon harus antara 9-15 digit';
    }
    return null;
  }

  /// Validates individual count (1 - 999)
  static String? validateIndividualCount(int? value) {
    if (value == null) {
      return 'Jumlah individu wajib diisi';
    }
    if (value < AppConstants.minIndividualCount ||
        value > AppConstants.maxIndividualCount) {
      return 'Jumlah individu harus antara 1 sampai 999';
    }
    return null;
  }

  /// Validates observation notes (optional, max 500 chars)
  static String? validateNote(String? value) {
    if (value == null || value.isEmpty) return null;
    if (value.length > AppConstants.maxNoteLength) {
      return 'Catatan maksimal ${AppConstants.maxNoteLength} karakter';
    }
    return null;
  }

  /// Validates report rejection or revocation reason (mandatory, min 10 chars)
  static String? validateRejectionReason(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Alasan penolakan atau penarikan wajib diisi';
    }
    if (value.trim().length < AppConstants.minRejectionReasonLength) {
      return 'Alasan minimal ${AppConstants.minRejectionReasonLength} karakter';
    }
    return null;
  }

  /// Validates observation time (not in future, not > 30 days old)
  static String? validateObservationTime(DateTime? date) {
    if (date == null) {
      return 'Waktu pengamatan wajib ditentukan';
    }
    final now = DateTime.now();
    if (WibDateUtils.isFutureDate(date, now)) {
      return 'Waktu pengamatan tidak boleh di masa depan';
    }
    if (WibDateUtils.isOlderThan30Days(date, now)) {
      return 'Waktu pengamatan tidak boleh lebih dari 30 hari yang lalu';
    }
    return null;
  }

  /// Validates number of photos (min 1, max 3)
  static String? validatePhotoCount(int count) {
    if (count < AppConstants.minPhotosPerReport) {
      return 'Minimal lampirkan 1 foto bukti penemuan';
    }
    if (count > AppConstants.maxPhotosPerReport) {
      return 'Maksimal 3 foto per laporan';
    }
    return null;
  }
}
