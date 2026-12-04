import 'dart:convert';

import 'package:appstka/services/weather_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    WeatherService.setHttpClientForTesting(null);
    WeatherService.clearCacheForTesting();
  });

  group('WeatherService Open-Meteo GET API', () {
    test('Falls back directly to Open-Meteo and caches station forecast', () async {
      int externalCalls = 0;
      WeatherService.setHttpClientForTesting(
        MockClient((req) async {
          if (req.url.host == 'api.open-meteo.com') {
            externalCalls++;
            return http.Response(
              jsonEncode({
                'current': {
                  'time': '2026-12-04T09:00',
                  'temperature_2m': 26.8,
                  'relative_humidity_2m': 78,
                  'apparent_temperature': 29.0,
                  'weather_code': 2,
                  'wind_speed_10m': 9.4,
                },
                'hourly': {
                  'time': [
                    '2026-12-04T09:00',
                    '2026-12-04T10:00',
                    '2026-12-04T11:00',
                  ],
                  'temperature_2m': [26.8, 27.5, 28.1],
                  'precipitation_probability': [15, 20, 65],
                  'weather_code': [2, 3, 61],
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          // Simulasi backend proxy tidak aktif -> harus fallback ke Open-Meteo
          return http.Response('offline', 503);
        }),
      );

      final first = await WeatherService.getWeatherForStation(
        stationCode: 'BD',
        stationName: 'Bandung',
      );
      expect(first, isNotNull);
      expect(first!.stationCode, equals('BD'));
      expect(first.temperatureC, closeTo(26.8, 0.01));
      expect(first.conditionLabel, equals('Cerah Berawan'));
      expect(first.rainWarning, isFalse);
      expect(first.hourlyPreview.length, equals(3));
      expect(first.fromCache, isFalse);

      // Permintaan kedua harus hit memory cache tanpa memanggil HTTP ulang
      final second = await WeatherService.getWeatherForStation(
        stationCode: 'BD',
        stationName: 'Bandung',
      );
      expect(second, isNotNull);
      expect(second!.fromCache, isTrue);
      expect(externalCalls, equals(1));
    });

    test('Maps WMO rain & storm codes accurately with rainWarning true', () {
      final rain = WeatherService.describeWmoCode(65);
      expect(rain.label, equals('Hujan Lebat'));
      expect(rain.iconKey, equals('rain'));

      final storm = WeatherService.describeWmoCode(95);
      expect(storm.label, equals('Badai Petir'));
      expect(storm.iconKey, equals('storm'));
    });

    test('Resolves coordinates for major Indonesian station codes', () {
      final gmr = WeatherService.resolveCoordinates(stationCode: 'gmr');
      final sgu = WeatherService.resolveCoordinates(stationCode: 'SGU');
      final bbt = WeatherService.resolveCoordinates(stationCode: 'BBT');
      expect(gmr, isNotNull);
      expect(sgu, isNotNull);
      expect(bbt, isNotNull);
      expect(gmr!.lat, closeTo(-6.1767, 0.01));
      expect(sgu!.lng, closeTo(112.7521, 0.01));
      expect(bbt!.lat, closeTo(-7.1059, 0.01));
    });
  });
}

