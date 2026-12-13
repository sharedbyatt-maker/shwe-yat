import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';

/// Worldwide city search via Open-Meteo Geocoding API (free, no API key).
class GeocodingService {
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<CityPreset>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final uri = Uri.https(
      'geocoding-api.open-meteo.com',
      '/v1/search',
      <String, String>{
        'name': trimmed,
        'count': '10',
        'language': 'en',
        'format': 'json',
      },
    );

    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception('Geocoding HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final results = decoded['results'] as List<dynamic>? ?? const [];

    return results.map((item) {
      final map = item as Map<String, dynamic>;
      final rawId = map['id']?.toString() ?? '${map['latitude']}_${map['longitude']}';
      final name = map['name']?.toString() ?? trimmed;
      final countryCode = (map['country_code']?.toString() ?? '').toUpperCase();
      final countryNameEn = map['country']?.toString();
      final admin1 = map['admin1']?.toString();
      final lat = (map['latitude'] as num).toDouble();
      final lng = (map['longitude'] as num).toDouble();

      // If this matches one of our curated Burmese presets, prefer its Burmese name.
      final matchingPreset = CityPreset.presets.cast<CityPreset?>().firstWhere(
            (p) =>
                p != null &&
                p.nameEn.toLowerCase() == name.toLowerCase() &&
                (p.countryCode == countryCode ||
                    (p.countryCode == 'UK' && countryCode == 'GB')),
            orElse: () => null,
          );
      if (matchingPreset != null) return matchingPreset;

      return CityPreset(
        id: 'geo_$rawId',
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
      );
    }).toList();
  }
}
