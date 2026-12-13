import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';
import 'weather_service.dart';

/// Worldwide city search via Photon (commercial-safe, free, zero API keys).
class GeocodingService {
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<CityPreset>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final uri = Uri.https(
      'photon.komoot.io',
      '/api/',
      <String, String>{
        'q': trimmed,
        'limit': '8',
      },
    );

    final response = await _client.get(
      uri,
      headers: const <String, String>{
        'User-Agent': WeatherService.userAgent,
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw Exception('Photon HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final features = decoded['features'] as List<dynamic>? ?? const [];

    final seen = <String>{};
    final out = <CityPreset>[];

    for (final item in features) {
      final feature = item as Map<String, dynamic>;
      final props = feature['properties'] as Map<String, dynamic>? ?? const {};
      final geom = feature['geometry'] as Map<String, dynamic>? ?? const {};
      final coords = geom['coordinates'] as List<dynamic>? ?? const [];
      if (coords.length < 2) continue;

      final lng = (coords[0] as num).toDouble();
      final lat = (coords[1] as num).toDouble();
      final name = props['name']?.toString() ??
          props['city']?.toString() ??
          trimmed;
      final countryCode =
          (props['countrycode']?.toString() ?? '').toUpperCase();
      final countryNameEn = props['country']?.toString();
      final admin1 = props['state']?.toString();

      final dedupKey = '${name.toLowerCase()}_$countryCode';
      if (!seen.add(dedupKey)) continue;

      // Prefer curated Burmese preset if it matches.
      final matchingPreset = CityPreset.presets.cast<CityPreset?>().firstWhere(
            (p) =>
                p != null &&
                p.nameEn.toLowerCase() == name.toLowerCase() &&
                (p.countryCode == countryCode ||
                    (p.countryCode == 'UK' && countryCode == 'GB')),
            orElse: () => null,
          );
      if (matchingPreset != null) {
        out.add(matchingPreset);
        continue;
      }

      final osmId = props['osm_id']?.toString() ?? '${lat}_$lng';
      out.add(
        CityPreset(
          id: 'geo_$osmId',
          nameMm: name,
          nameEn: name,
          countryCode: countryCode.isEmpty ? 'INTL' : countryCode,
          countryNameMm: CityPreset.countryNameForCode(
            countryCode,
            fallback: countryNameEn,
          ),
          latitude: lat,
          longitude: lng,
          admin1: admin1,
        ),
      );
    }

    return out;
  }
}
