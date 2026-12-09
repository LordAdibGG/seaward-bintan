/// Base exception class for SeaWard domain and operational errors
class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic details;

  const AppException(this.message, {this.code, this.details});

  @override
  String toString() => message;
}

class AuthException extends AppException {
  const AuthException(super.message, {super.code, super.details});
}

class ValidationException extends AppException {
  const ValidationException(super.message, {super.code, super.details});
}

class DailyQuotaExceededException extends AppException {
  const DailyQuotaExceededException([
    super.message =
        'Batas kuota harian tercapai (maksimal 10 laporan per hari). Laporan Anda tersimpan sebagai draf dan dapat dikirim setelah pergantian hari (00:00 WIB).',
    String? code = 'daily-quota-exceeded',
  ]) : super(code: code);
}

class LocationOutOfBoundsException extends AppException {
  const LocationOutOfBoundsException([
    super.message =
        'Koordinat lokasi berada di luar perairan Pulau Bintan (0.5°-1.6° LU, 103.8°-105.0° BT).',
    String? code = 'location-out-of-bounds',
  ]) : super(code: code);
}

class DraftExpiredException extends AppException {
  const DraftExpiredException([
    super.message =
        'Draf pengamatan berusia lebih dari 30 hari telah kedaluwarsa dan tidak dapat dikirim ke server.',
    String? code = 'draft-expired',
  ]) : super(code: code);
}

class CloudinaryUploadException extends AppException {
  const CloudinaryUploadException(super.message, {super.code, super.details});
}

class DeactivatedAccountException extends AppException {
  const DeactivatedAccountException([
    super.message =
        'Akun Anda telah dinonaktifkan oleh administrator karena terindikasi menyalahgunakan sistem.',
    String? code = 'account-deactivated',
  ]) : super(code: code);
}

class AuthCancelledException extends AppException {
  const AuthCancelledException([
    super.message = 'Proses masuk dengan Google dibatalkan oleh pengguna.',
    String? code = 'auth-cancelled',
  ]) : super(code: code);
}

class ApiException extends AppException {
  final int? statusCode;

  const ApiException(
    super.message, {
    this.statusCode,
    super.code,
    super.details,
  });
}
