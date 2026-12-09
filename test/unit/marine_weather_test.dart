import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/data/models/marine_weather_model.dart';

void main() {
  group('MarineWeatherModel Unit Tests', () {
    test('fromOpenMeteo correctly parses Open-Meteo REST API JSON', () {
      final marineJson = {
        'current': {
          'wave_height': 0.48,
          'wave_period': 7.45,
          'wave_direction': 29.0,
        }
      };

      final forecastJson = {
        'current': {
          'temperature_2m': 30.1,
          'relative_humidity_2m': 71,
          'wind_speed_10m': 9.1,
          'weather_code': 51,
        }
      };

      final model = MarineWeatherModel.fromOpenMeteo(
        marineJson: marineJson,
        forecastJson: forecastJson,
      );

      expect(model.waveHeight, 0.48);
      expect(model.wavePeriod, 7.45);
      expect(model.waveDirection, 29.0);
      expect(model.temperature, 30.1);
      expect(model.relativeHumidity, 71);
      expect(model.windSpeed, 9.1);
      expect(model.weatherCode, 51);
      expect(model.isLive, true);
      expect(model.seaCondition, 'Tenang (Calm)');
      expect(model.weatherDescription, 'Gerimis Ringan');
      expect(model.safetyRecommendation, contains('Sangat aman'));
    });

    test('seaCondition correctly categorizes wave heights', () {
      final calm = MarineWeatherModel(
        waveHeight: 0.3,
        wavePeriod: 5,
        waveDirection: 0,
        temperature: 28,
        windSpeed: 8,
        relativeHumidity: 70,
        weatherCode: 0,
        lastUpdated: DateTime.now(),
      );
      expect(calm.seaCondition, 'Tenang (Calm)');

      final moderate = MarineWeatherModel(
        waveHeight: 0.9,
        wavePeriod: 6,
        waveDirection: 0,
        temperature: 28,
        windSpeed: 15,
        relativeHumidity: 70,
        weatherCode: 1,
        lastUpdated: DateTime.now(),
      );
      expect(moderate.seaCondition, 'Sedang (Moderate)');

      final rough = MarineWeatherModel(
        waveHeight: 1.8,
        wavePeriod: 8,
        waveDirection: 0,
        temperature: 28,
        windSpeed: 25,
        relativeHumidity: 85,
        weatherCode: 61,
        lastUpdated: DateTime.now(),
      );
      expect(rough.seaCondition, 'Berombak (Rough)');

      final veryRough = MarineWeatherModel(
        waveHeight: 3.2,
        wavePeriod: 10,
        waveDirection: 0,
        temperature: 27,
        windSpeed: 40,
        relativeHumidity: 90,
        weatherCode: 95,
        lastUpdated: DateTime.now(),
      );
      expect(veryRough.seaCondition, 'Tinggi / Berbahaya (Very Rough)');
    });

    test('fallback returns valid offline model', () {
      final fallback = MarineWeatherModel.fallback(note: 'Uji Offline');
      expect(fallback.isLive, false);
      expect(fallback.waveHeight, greaterThan(0));
      expect(fallback.temperature, greaterThan(20));
      expect(fallback.locationName, contains('Uji Offline'));
    });

    test('toJson and fromJson serialize symmetrically', () {
      final original = MarineWeatherModel.fallback();
      final json = original.toJson();
      final restored = MarineWeatherModel.fromJson(json);

      expect(restored.waveHeight, original.waveHeight);
      expect(restored.temperature, original.temperature);
      expect(restored.windSpeed, original.windSpeed);
      expect(restored.weatherCode, original.weatherCode);
      expect(restored.isLive, original.isLive);
    });
  });
}
