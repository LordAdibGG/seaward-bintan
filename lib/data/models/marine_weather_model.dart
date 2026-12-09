import 'package:flutter/material.dart';

/// Model data cuaca maritim dan tinggi gelombang pesisir Bintan (REST API Open-Meteo)
class MarineWeatherModel {
  final double waveHeight; // meter
  final double wavePeriod; // detik
  final double waveDirection; // derajat
  final double temperature; // celcius
  final double windSpeed; // km/h
  final int relativeHumidity; // persen
  final int weatherCode; // WMO weather code
  final String locationName;
  final DateTime lastUpdated;
  final bool isLive; // true jika dari REST API live, false jika cached/fallback

  const MarineWeatherModel({
    required this.waveHeight,
    required this.wavePeriod,
    required this.waveDirection,
    required this.temperature,
    required this.windSpeed,
    required this.relativeHumidity,
    required this.weatherCode,
    this.locationName = 'Perairan Pesisir Bintan',
    required this.lastUpdated,
    this.isLive = true,
  });

  /// Factory fallback data ketika perangkat offline atau gagal mengambil REST API
  factory MarineWeatherModel.fallback({String? note}) {
    return MarineWeatherModel(
      waveHeight: 0.5,
      wavePeriod: 6.0,
      waveDirection: 45.0,
      temperature: 29.5,
      windSpeed: 10.5,
      relativeHumidity: 78,
      weatherCode: 2,
      locationName: note != null ? 'Pesisir Bintan ($note)' : 'Perairan Pesisir Bintan',
      lastUpdated: DateTime.now(),
      isLive: false,
    );
  }

  /// Parse dari gabungan response Open-Meteo Marine & Forecast API
  factory MarineWeatherModel.fromOpenMeteo({
    required Map<String, dynamic> marineJson,
    required Map<String, dynamic> forecastJson,
  }) {
    final marineCurrent = marineJson['current'] as Map<String, dynamic>? ?? {};
    final forecastCurrent = forecastJson['current'] as Map<String, dynamic>? ?? {};

    return MarineWeatherModel(
      waveHeight: (marineCurrent['wave_height'] as num?)?.toDouble() ?? 0.5,
      wavePeriod: (marineCurrent['wave_period'] as num?)?.toDouble() ?? 6.0,
      waveDirection: (marineCurrent['wave_direction'] as num?)?.toDouble() ?? 0.0,
      temperature: (forecastCurrent['temperature_2m'] as num?)?.toDouble() ?? 29.0,
      windSpeed: (forecastCurrent['wind_speed_10m'] as num?)?.toDouble() ?? 10.0,
      relativeHumidity: (forecastCurrent['relative_humidity_2m'] as num?)?.toInt() ?? 75,
      weatherCode: (forecastCurrent['weather_code'] as num?)?.toInt() ?? 1,
      locationName: 'Pesisir Bintan (1.13° N, 104.45° E)',
      lastUpdated: DateTime.now(),
      isLive: true,
    );
  }

  Map<String, dynamic> toJson() => {
    'waveHeight': waveHeight,
    'wavePeriod': wavePeriod,
    'waveDirection': waveDirection,
    'temperature': temperature,
    'windSpeed': windSpeed,
    'relativeHumidity': relativeHumidity,
    'weatherCode': weatherCode,
    'locationName': locationName,
    'lastUpdated': lastUpdated.toIso8601String(),
    'isLive': isLive,
  };

  factory MarineWeatherModel.fromJson(Map<String, dynamic> json) {
    return MarineWeatherModel(
      waveHeight: (json['waveHeight'] as num?)?.toDouble() ?? 0.5,
      wavePeriod: (json['wavePeriod'] as num?)?.toDouble() ?? 6.0,
      waveDirection: (json['waveDirection'] as num?)?.toDouble() ?? 0.0,
      temperature: (json['temperature'] as num?)?.toDouble() ?? 29.0,
      windSpeed: (json['windSpeed'] as num?)?.toDouble() ?? 10.0,
      relativeHumidity: (json['relativeHumidity'] as num?)?.toInt() ?? 75,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 1,
      locationName: json['locationName'] as String? ?? 'Perairan Pesisir Bintan',
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.tryParse(json['lastUpdated'] as String) ?? DateTime.now()
          : DateTime.now(),
      isLive: json['isLive'] as bool? ?? false,
    );
  }

  /// Kondisi laut berdasar tinggi gelombang (Skala Douglas Sea State)
  String get seaCondition {
    if (waveHeight < 0.5) return 'Tenang (Calm)';
    if (waveHeight < 1.25) return 'Sedang (Moderate)';
    if (waveHeight < 2.5) return 'Berombak (Rough)';
    return 'Tinggi / Berbahaya (Very Rough)';
  }

  /// Rekomendasi keselamatan lapangan / patroli
  String get safetyRecommendation {
    if (waveHeight < 0.5) {
      return 'Sangat aman untuk patroli biota, snorkeling, dan observasi padang lamun.';
    } else if (waveHeight < 1.25) {
      return 'Kondisi cukup aman untuk perahu nelayan & observasi tepi pantai. Perhatikan arus.';
    } else if (waveHeight < 2.5) {
      return 'Waspada gelombang sedang-tinggi. Hindari berenang dekat tebing karang.';
    } else {
      return 'Peringatan waspada! Tunda kegiatan kelautan & pantau informasi BMKG.';
    }
  }

  /// Warna status keamanan
  Color get statusColor {
    if (waveHeight < 0.5) return const Color(0xFF10B981); // Emerald
    if (waveHeight < 1.25) return const Color(0xFF0EA5E9); // Ocean Blue
    if (waveHeight < 2.5) return const Color(0xFFF59E0B); // Amber Warning
    return const Color(0xFFEF4444); // Red Danger
  }

  /// Ikon status keamanan
  IconData get statusIcon {
    if (waveHeight < 0.5) return Icons.check_circle_outline;
    if (waveHeight < 1.25) return Icons.waves;
    if (waveHeight < 2.5) return Icons.warning_amber_rounded;
    return Icons.dangerous_outlined;
  }

  /// Deskripsi cuaca berdasarkan WMO Code
  String get weatherDescription {
    switch (weatherCode) {
      case 0:
        return 'Cerah';
      case 1:
        return 'Sebagian Besar Cerah';
      case 2:
        return 'Cerah Berawan';
      case 3:
        return 'Berawan';
      case 45:
      case 48:
        return 'Berkabut';
      case 51:
      case 53:
      case 55:
        return 'Gerimis Ringan';
      case 61:
      case 63:
      case 65:
        return 'Hujan';
      case 80:
      case 81:
      case 82:
        return 'Hujan Lokal';
      case 95:
      case 96:
      case 99:
        return 'Hujan Petir';
      default:
        return 'Cerah Berawan';
    }
  }

  /// Ikon cuaca
  IconData get weatherIcon {
    switch (weatherCode) {
      case 0:
      case 1:
        return Icons.wb_sunny_rounded;
      case 2:
      case 3:
        return Icons.cloud_queue_rounded;
      case 45:
      case 48:
        return Icons.foggy;
      case 51:
      case 53:
      case 55:
      case 61:
      case 63:
      case 65:
      case 80:
      case 81:
      case 82:
        return Icons.water_drop_outlined;
      case 95:
      case 96:
      case 99:
        return Icons.thunderstorm_rounded;
      default:
        return Icons.wb_cloudy_rounded;
    }
  }
}
