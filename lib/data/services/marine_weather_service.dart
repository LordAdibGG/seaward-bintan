import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:seaward/data/models/marine_weather_model.dart';

abstract class IMarineWeatherService {
  Future<MarineWeatherModel> getBintanMarineWeather({
    double latitude = 1.13,
    double longitude = 104.45,
  });
}

/// Service untuk mengambil data cuaca maritim dan gelombang laut Bintan via REST API Open-Meteo
class MarineWeatherService implements IMarineWeatherService {
  final http.Client _client;
  MarineWeatherModel? _cachedWeather;

  MarineWeatherService({http.Client? client}) : _client = client ?? http.Client();

  @override
  Future<MarineWeatherModel> getBintanMarineWeather({
    double latitude = 1.13,
    double longitude = 104.45,
  }) async {
    try {
      final marineUri = Uri.parse(
        'https://marine-api.open-meteo.com/v1/marine'
        '?latitude=$latitude'
        '&longitude=$longitude'
        '&current=wave_height,wave_direction,wave_period'
        '&timezone=Asia%2FJakarta',
      );

      final forecastUri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=$latitude'
        '&longitude=$longitude'
        '&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code'
        '&timezone=Asia%2FJakarta',
      );

      // Jalankan kedua request REST API secara paralel dengan timeout 6 detik
      final results = await Future.wait([
        _client.get(marineUri).timeout(const Duration(seconds: 6)),
        _client.get(forecastUri).timeout(const Duration(seconds: 6)),
      ]);

      final marineResponse = results[0];
      final forecastResponse = results[1];

      if (marineResponse.statusCode == 200 && forecastResponse.statusCode == 200) {
        final marineData = jsonDecode(marineResponse.body) as Map<String, dynamic>;
        final forecastData = jsonDecode(forecastResponse.body) as Map<String, dynamic>;

        final model = MarineWeatherModel.fromOpenMeteo(
          marineJson: marineData,
          forecastJson: forecastData,
        );

        _cachedWeather = model;
        debugPrint('MarineWeatherService: Berhasil memuat cuaca maritim live dari REST API');
        return model;
      } else {
        debugPrint(
          'MarineWeatherService: Gagal memuat REST API (${marineResponse.statusCode}/${forecastResponse.statusCode}), menggunakan cache/fallback',
        );
        return _cachedWeather ?? MarineWeatherModel.fallback(note: 'Data Offline');
      }
    } catch (e) {
      debugPrint('MarineWeatherService Exception: $e. Menggunakan cache/fallback.');
      return _cachedWeather ?? MarineWeatherModel.fallback(note: 'Koneksi Terbatas');
    }
  }

  void dispose() {
    _client.close();
  }
}
