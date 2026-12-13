import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/earthquake_event.dart';

/// Offline-first Myanmar region earthquake service using the official USGS
/// GeoJSON API (free, no API key).
class EarthquakeService {
  EarthquakeService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _cacheKey = 'earthquake_cache_v1';

  static final Uri _usgsUri = Uri.https(
    'earthquake.usgs.gov',
    '/fdsnws/event/1/query',
    <String, String>{
      'format': 'geojson',
      'minlatitude': '9.0',
      'maxlatitude': '29.5',
      'minlongitude': '91.5',
      'maxlongitude': '102.5',
      'minmagnitude': '3.0',
      'orderby': 'time',
      'limit': '25',
    },
  );

  Future<EarthquakeFeedSnapshot?> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      return EarthquakeFeedSnapshot.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<EarthquakeFetchResult> fetchRecentQuakes() async {
    try {
      final response =
          await _client.get(_usgsUri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw Exception('USGS HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final features = decoded['features'] as List<dynamic>? ?? const [];

      final events = <EarthquakeEvent>[];
      for (final item in features) {
        final feature = item as Map<String, dynamic>;
        final props = feature['properties'] as Map<String, dynamic>? ?? const {};
        final geom = feature['geometry'] as Map<String, dynamic>? ?? const {};
        final coords = geom['coordinates'] as List<dynamic>? ?? const [];
        if (coords.length < 2) continue;

        final lon = (coords[0] as num?)?.toDouble() ?? 0.0;
        final lat = (coords[1] as num?)?.toDouble() ?? 0.0;
        final depth = coords.length >= 3
            ? ((coords[2] as num?)?.toDouble() ?? 0.0)
            : 0.0;
        final mag = (props['mag'] as num?)?.toDouble() ?? 0.0;
        final timeMs = (props['time'] as num?)?.toInt() ?? 0;

        events.add(
          EarthquakeEvent(
            id: feature['id']?.toString() ?? '${timeMs}_${lat}_$lon',
            magnitude: mag,
            place: props['place']?.toString() ?? 'Myanmar region',
            timeUtc: DateTime.fromMillisecondsSinceEpoch(timeMs, isUtc: true),
            latitude: lat,
            longitude: lon,
            depthKm: depth,
          ),
        );
      }

      final snapshot = EarthquakeFeedSnapshot(
        events: events,
        fetchedAt: DateTime.now(),
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(snapshot.toJson()));

      return EarthquakeFetchResult(
        snapshot: snapshot,
        fromCache: false,
        isOfflineFallback: false,
      );
    } catch (_) {
      final cached = await loadCached();
      return EarthquakeFetchResult(
        snapshot: cached,
        fromCache: cached != null,
        isOfflineFallback: true,
      );
    }
  }
}
