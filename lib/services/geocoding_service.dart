import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';
import 'weather_service.dart';

/// Offline-first worldwide city search: matches built-in Myanmar & diaspora
/// cities offline first, and only queries Photon (commercial-safe, free, zero
/// API keys) when no offline match is found.
class GeocodingService {
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const List<CityPreset> _extraOfflineCities = <CityPreset>[
    CityPreset(
      id: 'npt',
      nameMm: 'နေပြည်တော်',
      nameEn: 'Naypyidaw',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      latitude: 19.7633,
      longitude: 96.0785,
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'mlm',
      nameMm: 'မော်လမြိုင်',
      nameEn: 'Mawlamyine',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      latitude: 16.4905,
      longitude: 97.6283,
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'tgi',
      nameMm: 'တောင်ကြီး',
      nameEn: 'Taunggyi',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      latitude: 20.7892,
      longitude: 97.0378,
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'bgo',
      nameMm: 'ပဲခူး',
      nameEn: 'Bago',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      latitude: 17.3352,
      longitude: 96.4814,
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'mkn',
      nameMm: 'မြစ်ကြီးနား',
      nameEn: 'Myitkyina',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      latitude: 25.3833,
      longitude: 97.4000,
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'cnx',
      nameMm: 'ချင်းမိုင်',
      nameEn: 'Chiang Mai',
      countryCode: 'TH',
      countryNameMm: 'ထိုင်း',
      latitude: 18.7883,
      longitude: 98.9853,
      utcOffsetMinutes: 420,
    ),
    CityPreset(
      id: 'mst',
      nameMm: 'မဲဆောက်',
      nameEn: 'Mae Sot',
      countryCode: 'TH',
      countryNameMm: 'ထိုင်း',
      latitude: 16.7167,
      longitude: 98.5667,
      utcOffsetMinutes: 420,
    ),
    CityPreset(
      id: 'pen',
      nameMm: 'ပီနန်',
      nameEn: 'Penang',
      countryCode: 'MY',
      countryNameMm: 'မလေးရှား',
      latitude: 5.4164,
      longitude: 100.3327,
      utcOffsetMinutes: 480,
    ),
    CityPreset(
      id: 'osa',
      nameMm: 'အိုဆာကာ',
      nameEn: 'Osaka',
      countryCode: 'JP',
      countryNameMm: 'ဂျပန်',
      latitude: 34.6937,
      longitude: 135.5023,
      utcOffsetMinutes: 540,
    ),
    CityPreset(
      id: 'syd',
      nameMm: 'ဆစ်ဒနီ',
      nameEn: 'Sydney',
      countryCode: 'AU',
      countryNameMm: 'ဩစတြေးလျ',
      latitude: -33.8688,
      longitude: 151.2093,
      utcOffsetMinutes: 600,
    ),
    CityPreset(
      id: 'dxb',
      nameMm: 'ဒူဘိုင်း',
      nameEn: 'Dubai',
      countryCode: 'AE',
      countryNameMm: 'ယူအေအီး',
      latitude: 25.2048,
      longitude: 55.2708,
      utcOffsetMinutes: 240,
    ),
  ];

  static List<CityPreset> _searchOffline(String query) {
    final q = query.toLowerCase();
    final all = <CityPreset>[...CityPreset.presets, ..._extraOfflineCities];
    return all.where((c) {
      return c.nameEn.toLowerCase().contains(q) ||
          c.nameMm.toLowerCase().contains(q) ||
          c.countryNameMm.toLowerCase().contains(q);
    }).toList();
  }

  Future<List<CityPreset>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    // 1. Offline-first search across curated Myanmar & diaspora cities.
    final offlineMatches = _searchOffline(trimmed);
    if (offlineMatches.isNotEmpty) {
      return offlineMatches;
    }

    // 2. Fall back to Photon only when no offline city matches.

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
