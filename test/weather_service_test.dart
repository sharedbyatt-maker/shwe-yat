import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/models/weather_data.dart';
import 'package:shwe_yat/services/weather_service.dart';

void main() {
  group('WmoWeatherInfo', () {
    test('maps WMO codes to natural Burmese labels', () {
      expect(WmoWeatherInfo.fromCode(0).labelMm, 'သာယာကြည်လင်');
      expect(WmoWeatherInfo.fromCode(2).labelMm, 'တိမ်အနည်းငယ်');
      expect(WmoWeatherInfo.fromCode(61).labelMm, 'မိုးရွာနိုင်သည်');
      expect(WmoWeatherInfo.fromCode(95).labelMm, 'မိုးခြိမ်းမိုးရွာ');
    });
  });

  group('WeatherService offline-first caching & 30-min TTL', () {
    test('fetches, respects 30-min TTL, deduplicates, and falls back offline', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final bkk = CityPreset.fromId('bkk');
      var networkCalls = 0;

      final samplePayload = jsonEncode(<String, dynamic>{
        'utc_offset_seconds': 25200,
        'current': <String, dynamic>{
          'temperature_2m': 31.4,
          'weather_code': 2,
          'precipitation_probability': 15,
        },
        'daily': <String, dynamic>{
          'time': <String>[
            '2026-12-12', // past date when today is Dec 13
            '2026-12-13',
            '2026-12-14',
            '2026-12-15',
            '2026-12-16',
            '2026-12-17',
            '2026-12-18',
          ],
          'weather_code': <int>[2, 0, 0, 2, 61, 2, 0],
          'temperature_2m_max': <double>[32, 33, 33, 32, 30, 31, 32],
          'temperature_2m_min': <double>[24, 24, 25, 24, 23, 23, 24],
          'precipitation_probability_max': <int>[15, 10, 5, 20, 55, 20, 10],
        },
      });

      final onlineService = WeatherService(
        client: MockClient((_) async {
          networkCalls++;
          return http.Response(samplePayload, 200);
        }),
      );

      final liveResult = await onlineService.fetchWeather(bkk);
      expect(liveResult.fromCache, isFalse);
      expect(networkCalls, 1);

      // Within 30-minute TTL -> served from cache without hitting network
      final ttlResult = await onlineService.fetchWeather(bkk);
      expect(ttlResult.fromCache, isTrue);
      expect(ttlResult.isOfflineFallback, isFalse);
      expect(networkCalls, 1);

      // Past forecast days are dropped relative to city local date
      final upcoming = liveResult.report!
          .upcomingDaily(DateTime.utc(2026, 12, 13, 6, 0));
      expect(upcoming.length, 6);
      expect(upcoming.first.dateOnly, DateTime(2026, 12, 13));

      // Force refresh when offline -> gracefully falls back to cache
      final offlineService = WeatherService(
        client: MockClient((_) async => throw Exception('No network')),
      );
      final offlineResult = await offlineService.fetchWeather(
        bkk,
        forceRefresh: true,
      );
      expect(offlineResult.fromCache, isTrue);
      expect(offlineResult.isOfflineFallback, isTrue);
      expect(offlineResult.report?.roundedTemp, 31);
    });
  });
}
