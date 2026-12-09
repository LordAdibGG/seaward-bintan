/// Utilities for WIB (Waktu Indonesia Barat - UTC+7) calculations
/// Derived from SRS BR-07:
/// Daily quota is calculated using WIB date.
/// DailyQuota document id: {id_pengguna}_{tanggal WIB}
class WibDateUtils {
  WibDateUtils._();

  static const Duration wibOffset = Duration(hours: 7);

  /// Converts any DateTime (UTC or Local) to WIB representation
  static DateTime toWib(DateTime dateTime) {
    final utc = dateTime.toUtc();
    return utc.add(wibOffset);
  }

  /// Formats date to WIB date string `YYYY-MM-DD`
  static String formatWibDateString(DateTime dateTime) {
    final wib = toWib(dateTime);
    final year = wib.year.toString().padLeft(4, '0');
    final month = wib.month.toString().padLeft(2, '0');
    final day = wib.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Generates daily quota document ID for Firestore
  /// Format: {userId}_{YYYY-MM-DD_WIB}
  static String getDailyQuotaDocId(String userId, DateTime dateTime) {
    final dateStr = formatWibDateString(dateTime);
    return '${userId}_$dateStr';
  }

  /// Formats date time to Indonesian readable format (WIB)
  static String formatIndonesianDateTime(DateTime dateTime) {
    final wib = toWib(dateTime);
    final day = wib.day.toString().padLeft(2, '0');
    final monthNames = [
      '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    final month = monthNames[wib.month];
    final year = wib.year;
    final hour = wib.hour.toString().padLeft(2, '0');
    final minute = wib.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour:$minute WIB';
  }

  /// Checks if observation date is older than 30 days (FR-13d: expired draft)
  static bool isOlderThan30Days(DateTime observationDate, [DateTime? currentDate]) {
    final now = currentDate ?? DateTime.now();
    final difference = now.difference(observationDate);
    return difference.inDays > 30;
  }

  /// Checks if observation date is in the future
  static bool isFutureDate(DateTime observationDate, [DateTime? currentDate]) {
    final now = currentDate ?? DateTime.now();
    return observationDate.isAfter(now);
  }
}
