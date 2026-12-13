import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';

/// Offline-first WeatherService powered by Open-Meteo Forecast API (free, no API key),
/// with 30-minute cache TTL and in-flight request deduplication.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, Future<WeatherFetchResult>> _inFlight =
      <String, Future<WeatherFetchResult>>{};

  static const Duration cacheTtl = Duration(minutes: 30);

  static String _cacheKey(String cityId) => 'weather_cache_v1_$cityId';

  /// Loads cached weather for [city] immediately without network.
  Future<WeatherReport?> loadCachedWeather(CityPreset city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(city.id));
      if (raw == null || raw.isEmpty) return null;
      return WeatherReport.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Fetches live 7-day + current weather from Open-Meteo and updates cache.
  /// - Returns cached data immediately if age < 30 minutes (unless [forceRefresh] is true).
  /// - Deduplicates concurrent in-flight requests for the same city.
  /// - Falls back gracefully to cached weather if offline or request fails.
  Future<WeatherFetchResult> fetchWeather(
    CityPreset city, {
    bool forceRefresh = false,
    DateTime? now,
  }) async {
    if (!forceRefresh) {
      final cached = await loadCachedWeather(city);
      if (cached != null) {
        final current = now ?? DateTime.now();
        final age = current.difference(cached.fetchedAt);
        if (!age.isNegative && age < cacheTtl) {
          return WeatherFetchResult(
            report: cached,
            fromCache: true,
            isOfflineFallback: false,
          );
        }
      }
    }

    final existing = _inFlight[city.id];
    if (existing != null) return existing;

    final future = _performFetch(city).whenComplete(() {
      _inFlight.remove(city.id);
    });
    _inFlight[city.id] = future;
    return future;
  }

  Future<WeatherFetchResult> _performFetch(CityPreset city) async {
    final uri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      <String, String>{
        'latitude': city.latitude.toStringAsFixed(4),
        'longitude': city.longitude.toStringAsFixed(4),
        'current': 'temperature_2m,weather_code,precipitation_probability',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
        'forecast_days': '7',
        'timezone': 'auto',
      },
    );

    try {
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw Exception('Open-Meteo HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final report = _parseOpenMeteoResponse(city.id, decoded);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey(city.id), jsonEncode(report.toJson()));

      return WeatherFetchResult(
        report: report,
        fromCache: false,
        isOfflineFallback: false,
      );
    } catch (_) {
      final cached = await loadCachedWeather(city);
      return WeatherFetchResult(
        report: cached,
        fromCache: cached != null,
        isOfflineFallback: true,
      );
    }
  }

  WeatherReport _parseOpenMeteoResponse(
    String cityId,
    Map<String, dynamic> json,
  ) {
    final current = json['current'] as Map<String, dynamic>? ?? const {};
    final daily = json['daily'] as Map<String, dynamic>? ?? const {};
    final utcOffsetSeconds = (json['utc_offset_seconds'] as num?)?.toInt();

    final dates = (daily['time'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();
    final codes = (daily['weather_code'] as List<dynamic>? ?? const [])
        .map((e) => (e as num?)?.toInt() ?? 0)
        .toList();
    final maxTemps = (daily['temperature_2m_max'] as List<dynamic>? ?? const [])
        .map((e) => (e as num?)?.toDouble() ?? 0.0)
        .toList();
    final minTemps = (daily['temperature_2m_min'] as List<dynamic>? ?? const [])
        .map((e) => (e as num?)?.toDouble() ?? 0.0)
        .toList();
    final rainProbs =
        (daily['precipitation_probability_max'] as List<dynamic>? ?? const [])
            .map((e) => (e as num?)?.toInt() ?? 0)
            .toList();

    final count = dates.length;
    final forecast = <DailyForecast>[];
    for (var i = 0; i < count; i++) {
      forecast.add(
        DailyForecast(
          date: DateTime.tryParse(dates[i]) ??
              DateTime.now().add(Duration(days: i)),
          weatherCode: i < codes.length ? codes[i] : 0,
          tempMax: i < maxTemps.length ? maxTemps[i] : 0,
          tempMin: i < minTemps.length ? minTemps[i] : 0,
          precipitationProbability: i < rainProbs.length ? rainProbs[i] : 0,
        ),
      );
    }

    final currentTemp = (current['temperature_2m'] as num?)?.toDouble() ??
        (forecast.isNotEmpty ? forecast.first.tempMax : 0.0);
    final currentCode = (current['weather_code'] as num?)?.toInt() ??
        (forecast.isNotEmpty ? forecast.first.weatherCode : 0);
    final currentRain =
        (current['precipitation_probability'] as num?)?.toInt() ??
            (forecast.isNotEmpty ? forecast.first.precipitationProbability : 0);

    return WeatherReport(
      cityId: cityId,
      currentTemp: currentTemp,
      weatherCode: currentCode,
      precipitationProbability: currentRain,
      daily: forecast,
      fetchedAt: DateTime.now(),
      utcOffsetSeconds: utcOffsetSeconds,
    );
  }
}
