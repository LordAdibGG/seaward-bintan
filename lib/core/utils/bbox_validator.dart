import 'package:seaward/core/constants/app_constants.dart';

/// Validator for Bintan marine waters bounding box (BR-03, FR-36)
/// Initial bounding box:
/// Latitude: 0.5 to 1.6 LU (North)
/// Longitude: 103.8 to 105.0 BT (East)
class BBoxValidator {
  BBoxValidator._();

  /// Returns true if coordinates are strictly within Bintan bounding box
  static bool isInBintanWaters(double latitude, double longitude) {
    final bool latValid = latitude >= AppConstants.bintanMinLat &&
        latitude <= AppConstants.bintanMaxLat;
    final bool lngValid = longitude >= AppConstants.bintanMinLng &&
        longitude <= AppConstants.bintanMaxLng;
    return latValid && lngValid;
  }

  /// Validation message or null if valid
  static String? validateCoordinates(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) {
      return 'Koordinat lokasi pengamatan wajib diisi.';
    }

    if (latitude < -90.0 || latitude > 90.0) {
      return 'Latitude tidak valid (-90 hingga 90 derajat).';
    }

    if (longitude < -180.0 || longitude > 180.0) {
      return 'Longitude tidak valid (-180 hingga 180 derajat).';
    }

    if (!isInBintanWaters(latitude, longitude)) {
      return 'Lokasi di luar perairan Pulau Bintan (0.5°-1.6° LU, 103.8°-105.0° BT). '
          'Laporan dibatasi hanya untuk wilayah Pulau Bintan.';
    }

    return null;
  }
}
