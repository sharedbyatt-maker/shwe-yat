import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/models/weather_data.dart';
import 'package:shwe_yat/services/weather_service.dart';

void main() {
  test('invalid MET data never replaces a cache or fabricates zero', () async {
    SharedPreferences.setMockInitialValues({});
    final city = CityPreset.fromId('bkk');
    final rows = <Map<String, dynamic>>[];
    final service = WeatherService(
      client: MockClient((request) async {
        expect(
          request.headers['User-Agent'],
          'ShweYat/1.0 (mailto:support@sharedbyatt.com)',
        );
        return http.Response(
          jsonEncode({
            'properties': {'timeseries': rows},
          }),
          200,
        );
      }),
    );
    Future<WeatherFetchResult> refresh() =>
        service.fetchWeather(city, forceRefresh: true);
    expect((await refresh()).report, isNull);
    rows.add({'time': '2026-12-12T06:00:00Z'});
    expect((await refresh()).report, isNull);
    expect(await service.loadCachedWeather(city), isNull);
    rows.add({
      'time': '2026-12-12T07:00:00Z',
      'data': {
        'instant': {
          'details': {'air_temperature': 0.0},
        },
      },
    });
    final valid = await refresh();
    expect(valid.report?.currentTemp, 0.0);
    expect(valid.fromCache, isFalse);
    rows.clear();
    final fallback = await refresh();
    expect(fallback.fromCache, isTrue);
    expect(fallback.isOfflineFallback, isTrue);
    expect(fallback.report?.fetchedAt, valid.report?.fetchedAt);
  });

  group('WmoWeatherInfo & MET Norway symbol mapping', () {
    test('maps WMO codes and MET Norway symbols to Burmese labels', () {
      expect(WmoWeatherInfo.fromCode(0).labelMm, 'သာယာကြည်လင်');
      expect(WmoWeatherInfo.fromCode(2).labelMm, 'တိမ်အနည်းငယ်');
      expect(WmoWeatherInfo.fromCode(61).labelMm, 'မိုးရွာနိုင်သည်');
      expect(WmoWeatherInfo.fromCode(95).labelMm, 'မိုးခြိမ်းမိုးရွာ');

      expect(WmoWeatherInfo.wmoCodeFromMetNorwaySymbol('clearsky_day'), 0);
      expect(WmoWeatherInfo.wmoCodeFromMetNorwaySymbol('partlycloudy_day'), 2);
      expect(WmoWeatherInfo.wmoCodeFromMetNorwaySymbol('heavyrain'), 63);
      expect(WmoWeatherInfo.wmoCodeFromMetNorwaySymbol('rainandthunder'), 95);
    });
  });

  group('WeatherService (MET Norway) offline-first caching & 30-min TTL', () {
    test('sends User-Agent, parses timeseries, respects 30-min TTL, falls back offline', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final bkk = CityPreset.fromId('bkk');
      var networkCalls = 0;
      String? capturedUserAgent;

      final samplePayload = jsonEncode(<String, dynamic>{
        'properties': <String, dynamic>{
          'timeseries': <Map<String, dynamic>>[
            <String, dynamic>{
              'time': '2026-12-12T06:00:00Z',
              'data': <String, dynamic>{
                'instant': <String, dynamic>{
                  'details': <String, dynamic>{'air_temperature': 31.4},
                },
                'next_1_hours': <String, dynamic>{
                  'summary': <String, dynamic>{
                    'symbol_code': 'partlycloudy_day',
                  },
                  'details': <String, dynamic>{'precipitation_amount': 0.0},
                },
              },
            },
            <String, dynamic>{
              'time': '2026-12-13T06:00:00Z',
              'data': <String, dynamic>{
                'instant': <String, dynamic>{
                  'details': <String, dynamic>{'air_temperature': 32.0},
                },
                'next_6_hours': <String, dynamic>{
                  'summary': <String, dynamic>{'symbol_code': 'clearsky_day'},
                  'details': <String, dynamic>{'precipitation_amount': 0.0},
                },
              },
            },
            <String, dynamic>{
              'time': '2026-12-14T06:00:00Z',
              'data': <String, dynamic>{
                'instant': <String, dynamic>{
                  'details': <String, dynamic>{'air_temperature': 29.0},
                },
                'next_6_hours': <String, dynamic>{
                  'summary': <String, dynamic>{'symbol_code': 'rain'},
                  'details': <String, dynamic>{
                    'precipitation_amount': 2.5,
                    'probability_of_precipitation': 78,
                  },
                },
              },
            },
          ],
        },
      });

      final futureExpires = DateTime.now().toUtc().add(
        const Duration(hours: 2),
      );
      const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final expiresHeader =
          '${weekdays[futureExpires.weekday - 1]}, '
          '${futureExpires.day.toString().padLeft(2, '0')} '
          '${months[futureExpires.month - 1]} '
          '${futureExpires.year} '
          '${futureExpires.hour.toString().padLeft(2, '0')}:'
          '${futureExpires.minute.toString().padLeft(2, '0')}:'
          '${futureExpires.second.toString().padLeft(2, '0')} GMT';

      final onlineService = WeatherService(
        client: MockClient((req) async {
          networkCalls++;
          capturedUserAgent = req.headers['User-Agent'];
          return http.Response(
            samplePayload,
            200,
            headers: <String, String>{'expires': expiresHeader},
          );
        }),
      );

      final liveResult = await onlineService.fetchWeather(bkk);
      expect(capturedUserAgent, WeatherService.userAgent);
      expect(liveResult.fromCache, isFalse);
      expect(networkCalls, 1);
      expect(liveResult.report?.roundedTemp, 31);
      expect(liveResult.report?.utcOffsetSeconds, 420 * 60);
      expect(liveResult.report?.daily.last.precipitationMm, 2.5);
      expect(liveResult.report?.daily.last.rainChance, 78);
      expect(liveResult.report?.daily.first.rainChance, isNull);

      // Within MET Norway Expires window -> served from cache even on forceRefresh
      final expiresResult = await onlineService.fetchWeather(
        bkk,
        forceRefresh: true,
      );
      expect(expiresResult.fromCache, isTrue);
      expect(expiresResult.isOfflineFallback, isFalse);
      expect(networkCalls, 1);

      // Past forecast days are dropped relative to city local date
      final upcoming = liveResult.report!.upcomingDaily(
        DateTime.utc(2026, 12, 13, 6, 0),
      );
      expect(upcoming.length, 2);
      expect(upcoming.first.dateOnly, DateTime(2026, 12, 13));

      // After Expires window when offline -> gracefully falls back to cache
      final offlineService = WeatherService(
        client: MockClient((_) async => throw Exception('No network')),
      );
      final offlineResult = await offlineService.fetchWeather(
        bkk,
        forceRefresh: true,
        now: futureExpires.add(const Duration(minutes: 5)),
      );
      expect(offlineResult.fromCache, isTrue);
      expect(offlineResult.isOfflineFallback, isTrue);
      expect(offlineResult.report?.roundedTemp, 31);
    });
  });
}
