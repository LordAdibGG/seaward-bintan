import 'package:geolocator/geolocator.dart';
import 'package:seaward/core/utils/bbox_validator.dart';
import 'package:seaward/core/utils/grid_calculator.dart';

class LocationResult {
  final double latitude;
  final double longitude;
  final bool isFromGps;
  final bool isInBintan;
  final String? errorMessage;

  const LocationResult({
    required this.latitude,
    required this.longitude,
    required this.isFromGps,
    required this.isInBintan,
    this.errorMessage,
  });

  int get kisiLintang => GridCalculator.calculateKisiLintang(latitude);
  int get kisiBujur => GridCalculator.calculateKisiBujur(longitude);
  String get areaName => GridCalculator.getAreaName(kisiLintang, kisiBujur);
}

abstract class ILocationService {
  Future<LocationResult?> getCurrentGpsLocation();
  LocationResult createManualLocation(double latitude, double longitude);
  Future<bool> checkAndRequestPermission();
}

class LocationService implements ILocationService {
  @override
  Future<bool> checkAndRequestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  @override
  Future<LocationResult?> getCurrentGpsLocation() async {
    final hasPermission = await checkAndRequestPermission();
    if (!hasPermission) {
      return null;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      final lat = position.latitude;
      final lng = position.longitude;
      final inBintan = BBoxValidator.isInBintanWaters(lat, lng);

      return LocationResult(
        latitude: lat,
        longitude: lng,
        isFromGps: true,
        isInBintan: inBintan,
        errorMessage: inBintan
            ? null
            : 'Posisi GPS perangkat (${lat.toStringAsFixed(4)}°, ${lng.toStringAsFixed(4)}°) berada di luar batas perairan Bintan. Anda dapat mengubah titik lokasi secara manual.',
      );
    } catch (e) {
      return null;
    }
  }

  @override
  LocationResult createManualLocation(double latitude, double longitude) {
    final inBintan = BBoxValidator.isInBintanWaters(latitude, longitude);
    final error = BBoxValidator.validateCoordinates(latitude, longitude);

    return LocationResult(
      latitude: latitude,
      longitude: longitude,
      isFromGps: false,
      isInBintan: inBintan,
      errorMessage: error,
    );
  }
}
