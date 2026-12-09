/// Utility for calculating grid coordinates (BR-04)
/// Area perkiraan disimpan sebagai bilangan bulat:
/// kisi_lintang = round(lintang * 10)
/// kisi_bujur = round(bujur * 10)
/// Aturan pembulatan: setengah menjauhi nol (round half away from zero)
class GridCalculator {
  GridCalculator._();

  /// Calculates kisi_lintang as integer
  /// Rounding rule: half away from zero (standard round() on double)
  static int calculateKisiLintang(double latitude) {
    return _roundHalfAwayFromZero(latitude * 10.0);
  }

  /// Calculates kisi_bujur as integer
  /// Rounding rule: half away from zero (standard round() on double)
  static int calculateKisiBujur(double longitude) {
    return _roundHalfAwayFromZero(longitude * 10.0);
  }

  /// Helper to ensure half-away-from-zero rounding behavior
  static int _roundHalfAwayFromZero(double val) {
    if (val >= 0) {
      return (val + 0.5).floor();
    } else {
      return (val - 0.5).ceil();
    }
  }

  /// Reverse mapping to display coordinate (1 decimal place)
  static double getDisplayLatitude(int kisiLintang) {
    return kisiLintang / 10.0;
  }

  /// Reverse mapping to display coordinate (1 decimal place)
  static double getDisplayLongitude(int kisiBujur) {
    return kisiBujur / 10.0;
  }

  /// Map grid cell to human-readable area name in Bintan Waters (BR-04)
  static String getAreaName(int kisiLintang, int kisiBujur) {
    final lat = kisiLintang / 10.0;
    final lng = kisiBujur / 10.0;

    if (lat >= 1.15) {
      if (lng <= 104.3) return 'Perairan Utara Bintan (Lagoi - Berakit)';
      return 'Perairan Timur Laut Bintan';
    } else if (lat >= 0.85) {
      if (lng <= 104.3) return 'Perairan Barat Bintan (Tanjung Uban - Sebong)';
      return 'Perairan Timur Bintan (Trikora - Kawal)';
    } else {
      if (lng <= 104.4) return 'Perairan Selatan Bintan (Tanjungpinang - Kijang)';
      return 'Perairan Tenggara Bintan (Kelidang - Teluk Bakau)';
    }
  }
}
