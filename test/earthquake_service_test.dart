import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/earthquake_event.dart';
import 'package:shwe_yat/services/earthquake_service.dart';

void main() {
  group('EarthquakeEvent Haversine & Burmese formatting', () {
    test('identifies nearest Myanmar city and formats relative time', () {
      final now = DateTime.utc(2026, 12, 13, 12, 0);
      final quakeNearMandalay = EarthquakeEvent(
        id: 'eq1',
        magnitude: 4.8,
        place: '15 km NW of Mandalay, Myanmar',
        timeUtc: now.subtract(const Duration(hours: 2)),
        latitude: 22.05,
        longitude: 96.05,
        depthKm: 12.4,
      );

      final nearest = quakeNearMandalay.nearestMyanmarCity;
      expect(nearest.cityNameMm, 'မန္တလေး');
      expect(nearest.distanceKm, lessThan(25));
      expect(quakeNearMandalay.relativeTimeMm(now), 'လွန်ခဲ့သော ၂ နာရီက');
      expect(quakeNearMandalay.isRecentAlert(now), isTrue);
    });
  });

  group('EarthquakeService USGS parsing & offline caching', () {
    test('fetches, caches, and falls back to cache when offline', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final tMs = DateTime.utc(2026, 12, 13, 10, 0).millisecondsSinceEpoch;
      final payload = jsonEncode(<String, dynamic>{
        'type': 'FeatureCollection',
        'features': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'us1001',
            'properties': <String, dynamic>{
              'mag': 4.6,
              'place': 'Myanmar',
              'time': tMs,
            },
            'geometry': <String, dynamic>{
              'type': 'Point',
              'coordinates': <double>[96.08, 21.95, 10.0],
            },
          },
        ],
      });

      final online = EarthquakeService(
        client: MockClient((_) async => http.Response(payload, 200)),
      );
      final live = await online.fetchRecentQuakes();
      expect(live.fromCache, isFalse);
      expect(live.snapshot?.events.length, 1);
      expect(live.snapshot?.latest?.magnitude, 4.6);

      final offline = EarthquakeService(
        client: MockClient((_) async => throw Exception('Offline')),
      );
      final fallback = await offline.fetchRecentQuakes();
      expect(fallback.fromCache, isTrue);
      expect(fallback.isOfflineFallback, isTrue);
      expect(fallback.snapshot?.events.length, 1);
    });
  });
}
