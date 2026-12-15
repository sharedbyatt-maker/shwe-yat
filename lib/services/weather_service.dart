import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import '../models/weather_data.dart';

/// Offline-first WeatherService powered by MET Norway Locationforecast 2.0
/// (commercial-safe, free, zero API keys required), with 30-minute cache TTL
/// and in-flight request deduplication.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, Future<WeatherFetchResult>> _inFlight =
      <String, Future<WeatherFetchResult>>{};

  static const Duration cacheTtl = Duration(minutes: 30);
  static const String userAgent =
      'ShweYat/1.0 (mailto:support@sharedbyatt.com)';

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

  /// Fetches live 7-day + current weather from MET Norway and updates cache.
  /// - Strictly respects MET Norway's HTTP `Expires` header (never sends a
  ///   network request before `expiresAt`, even on manual refresh).
  /// - Returns cached data immediately if age < 30 minutes (unless [forceRefresh] is true).
  /// - Deduplicates concurrent in-flight requests for the same city.
  /// - Falls back gracefully to cached weather if offline or request fails.
  Future<WeatherFetchResult> fetchWeather(
    CityPreset city, {
    bool forceRefresh = false,
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    final cached = await loadCachedWeather(city);
    if (cached != null) {
      // Strictly respect MET Norway Expires header even on manual refresh.
      if (cached.expiresAt != null &&
          current.toUtc().isBefore(cached.expiresAt!.toUtc())) {
        return WeatherFetchResult(
          report: cached,
          fromCache: true,
          isOfflineFallback: false,
        );
      }
      if (!forceRefresh) {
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

  static DateTime? _parseExpiresHeader(Map<String, String> headers) {
    final raw = headers['expires'] ?? headers['Expires'];
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return HttpDate.parse(raw.trim()).toUtc();
    } catch (_) {
      return null;
    }
  }

  Future<WeatherFetchResult> _performFetch(CityPreset city) async {
    final uri = Uri.https(
      'api.met.no',
      '/weatherapi/locationforecast/2.0/complete',
      <String, String>{
        'lat': city.latitude.toStringAsFixed(4),
        'lon': city.longitude.toStringAsFixed(4),
      },
    );

    try {
      final response = await _client
          .get(
            uri,
            headers: const <String, String>{
              'User-Agent': userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('MET Norway HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final expiresAt = _parseExpiresHeader(response.headers);
      final report = _parseMetNorwayResponse(
        city,
        decoded,
        expiresAt: expiresAt,
      );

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

  WeatherReport _parseMetNorwayResponse(
    CityPreset city,
    Map<String, dynamic> json, {
    DateTime? expiresAt,
  }) {
    final properties = json['properties'] as Map<String, dynamic>? ?? const {};
    final timeseries =
        properties['timeseries'] as List<dynamic>? ?? const <dynamic>[];

    if (timeseries.isEmpty) {
      throw const FormatException('Empty MET forecast');
    }
    final cityOffset = city.utcOffsetMinutes != null
        ? Duration(minutes: city.utcOffsetMinutes!)
        : DateTime.now().timeZoneOffset;

    double? currentTemp;
    int currentCode = 2;
    double currentPrecipMm = 0.0;

    final dailyBuckets = <String, _DailyAccumulator>{};

    for (var i = 0; i < timeseries.length; i++) {
      final item = timeseries[i] as Map<String, dynamic>;
      final timeStr = item['time']?.toString();
      final utcTime = timeStr != null
          ? DateTime.tryParse(timeStr)?.toUtc()
          : null;
      if (utcTime == null) continue;
      final cityLocal = utcTime.add(cityOffset);

      final data = item['data'] as Map<String, dynamic>? ?? const {};
      final instant = data['instant'] as Map<String, dynamic>? ?? const {};
      final instantDetails =
          instant['details'] as Map<String, dynamic>? ?? const {};
      final value = instantDetails['air_temperature'];
      if (value is! num || !value.isFinite) continue;
      final temp = value.toDouble();

      final next1h = data['next_1_hours'] as Map<String, dynamic>?;
      final next6h = data['next_6_hours'] as Map<String, dynamic>?;
      final next12h = data['next_12_hours'] as Map<String, dynamic>?;

      final symbol =
          (next1h?['summary'] as Map<String, dynamic>?)?['symbol_code']
              ?.toString() ??
          (next6h?['summary'] as Map<String, dynamic>?)?['symbol_code']
              ?.toString() ??
          (next12h?['summary'] as Map<String, dynamic>?)?['symbol_code']
              ?.toString();

      final precipAmount =
          ((next1h?['details']
                      as Map<String, dynamic>?)?['precipitation_amount']
                  as num?)
              ?.toDouble() ??
          ((next6h?['details']
                      as Map<String, dynamic>?)?['precipitation_amount']
                  as num?)
              ?.toDouble() ??
          0.0;

      final wmoCode = WmoWeatherInfo.wmoCodeFromMetNorwaySymbol(symbol);

      if (currentTemp == null) {
        currentTemp = temp;
        currentCode = wmoCode;
        currentPrecipMm = precipAmount;
      }

      final dayKey =
          '${cityLocal.year.toString().padLeft(4, '0')}-${cityLocal.month.toString().padLeft(2, '0')}-${cityLocal.day.toString().padLeft(2, '0')}';
      final bucket = dailyBuckets.putIfAbsent(
        dayKey,
        () => _DailyAccumulator(
          date: DateTime(cityLocal.year, cityLocal.month, cityLocal.day),
        ),
      );
      bucket.addTemp(temp);
      final chance =
          (next1h?['details'] as Map?)?['probability_of_precipitation'] ??
          (next6h?['details'] as Map?)?['probability_of_precipitation'];
      if (chance is num &&
          chance >= 0 &&
          chance <= 100 &&
          chance > (bucket.chance ?? -1) &&
          (wmoCode < 71 || wmoCode > 77) &&
          wmoCode != 85 &&
          wmoCode != 86) {
        bucket.chance = chance.toDouble();
      }
      bucket.addWeather(wmoCode, precipAmount, hour: cityLocal.hour);
    }

    final temperature = currentTemp;
    if (temperature == null) {
      throw const FormatException('No usable MET temperature');
    }
    final sortedKeys = dailyBuckets.keys.toList()..sort();
    final forecast = sortedKeys.take(7).map((k) {
      final b = dailyBuckets[k]!;
      return DailyForecast(
        date: b.date,
        weatherCode: b.representativeCode,
        tempMax: b.maxTemp ?? temperature,
        tempMin: b.minTemp ?? temperature,
        rainChance: b.chance,
        precipitationMm: b.maxPrecipMm,
      );
    }).toList();

    return WeatherReport(
      cityId: city.id,
      currentTemp: temperature,
      weatherCode: currentCode,
      precipitationMm: currentPrecipMm,
      daily: forecast,
      fetchedAt: DateTime.now(),
      utcOffsetSeconds: cityOffset.inSeconds,
      expiresAt: expiresAt,
    );
  }
}

class _DailyAccumulator {
  _DailyAccumulator({required this.date});

  final DateTime date;
  double? chance;
  double? minTemp;
  double? maxTemp;
  double maxPrecipMm = 0.0;
  int representativeCode = 2;
  int _bestHourDiff = 99;

  void addTemp(double t) {
    if (minTemp == null || t < minTemp!) minTemp = t;
    if (maxTemp == null || t > maxTemp!) maxTemp = t;
  }

  void addWeather(int wmoCode, double precipMm, {required int hour}) {
    if (precipMm > maxPrecipMm) maxPrecipMm = precipMm;
    final diffFromNoon = (hour - 12).abs();
    if (diffFromNoon < _bestHourDiff) {
      _bestHourDiff = diffFromNoon;
      representativeCode = wmoCode;
    }
  }
}
