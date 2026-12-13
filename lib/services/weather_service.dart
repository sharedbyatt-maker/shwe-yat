import 'dart:convert';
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
      'ShweYat/1.0 (https://github.com/sharedbyatt-maker/shwe-yat)';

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
      'api.met.no',
      '/weatherapi/locationforecast/2.0/compact',
      <String, String>{
        'lat': city.latitude.toStringAsFixed(4),
        'lon': city.longitude.toStringAsFixed(4),
      },
    );

    try {
      final response = await _client.get(
        uri,
        headers: const <String, String>{
          'User-Agent': userAgent,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('MET Norway HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final report = _parseMetNorwayResponse(city.id, decoded);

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

  static int _rainProbabilityFromAmount(double amountMm, String? symbol) {
    final s = (symbol ?? '').toLowerCase();
    if (amountMm >= 3.0 || s.contains('heavyrain') || s.contains('thunder')) {
      return 85;
    }
    if (amountMm >= 0.8 || s.contains('rain')) {
      return 65;
    }
    if (amountMm > 0.0 || s.contains('lightrain') || s.contains('sleet')) {
      return 35;
    }
    if (s.contains('cloudy')) return 15;
    return 5;
  }

  WeatherReport _parseMetNorwayResponse(
    String cityId,
    Map<String, dynamic> json,
  ) {
    final properties = json['properties'] as Map<String, dynamic>? ?? const {};
    final timeseries =
        properties['timeseries'] as List<dynamic>? ?? const <dynamic>[];

    double currentTemp = 0.0;
    int currentCode = 2;
    int currentRain = 5;

    final dailyBuckets = <String, _DailyAccumulator>{};

    for (var i = 0; i < timeseries.length; i++) {
      final item = timeseries[i] as Map<String, dynamic>;
      final timeStr = item['time']?.toString();
      final utcTime =
          timeStr != null ? DateTime.tryParse(timeStr)?.toUtc() : null;
      if (utcTime == null) continue;
      final localTime = utcTime.toLocal();

      final data = item['data'] as Map<String, dynamic>? ?? const {};
      final instant = data['instant'] as Map<String, dynamic>? ?? const {};
      final instantDetails =
          instant['details'] as Map<String, dynamic>? ?? const {};
      final temp = (instantDetails['air_temperature'] as num?)?.toDouble();

      final next1h = data['next_1_hours'] as Map<String, dynamic>?;
      final next6h = data['next_6_hours'] as Map<String, dynamic>?;
      final next12h = data['next_12_hours'] as Map<String, dynamic>?;

      final symbol = (next1h?['summary'] as Map<String, dynamic>?)?['symbol_code']
              ?.toString() ??
          (next6h?['summary'] as Map<String, dynamic>?)?['symbol_code']
              ?.toString() ??
          (next12h?['summary'] as Map<String, dynamic>?)?['symbol_code']
              ?.toString();

      final precipAmount =
          ((next1h?['details'] as Map<String, dynamic>?)?['precipitation_amount']
                      as num?)
                  ?.toDouble() ??
              ((next6h?['details']
                          as Map<String, dynamic>?)?['precipitation_amount']
                      as num?)
                  ?.toDouble() ??
              0.0;

      final wmoCode = WmoWeatherInfo.wmoCodeFromMetNorwaySymbol(symbol);
      final rainProb = _rainProbabilityFromAmount(precipAmount, symbol);

      if (i == 0) {
        currentTemp = temp ?? 0.0;
        currentCode = wmoCode;
        currentRain = rainProb;
      }

      final dayKey =
          '${localTime.year.toString().padLeft(4, '0')}-${localTime.month.toString().padLeft(2, '0')}-${localTime.day.toString().padLeft(2, '0')}';
      final bucket = dailyBuckets.putIfAbsent(
        dayKey,
        () => _DailyAccumulator(
          date: DateTime(localTime.year, localTime.month, localTime.day),
        ),
      );
      if (temp != null) {
        bucket.addTemp(temp);
      }
      bucket.addWeather(wmoCode, rainProb, hour: localTime.hour);
    }

    final sortedKeys = dailyBuckets.keys.toList()..sort();
    final forecast = sortedKeys.take(7).map((k) {
      final b = dailyBuckets[k]!;
      return DailyForecast(
        date: b.date,
        weatherCode: b.representativeCode,
        tempMax: b.maxTemp ?? currentTemp,
        tempMin: b.minTemp ?? currentTemp,
        precipitationProbability: b.maxRainProb,
      );
    }).toList();

    return WeatherReport(
      cityId: cityId,
      currentTemp: currentTemp,
      weatherCode: currentCode,
      precipitationProbability: currentRain,
      daily: forecast,
      fetchedAt: DateTime.now(),
      utcOffsetSeconds: DateTime.now().timeZoneOffset.inSeconds,
    );
  }
}

class _DailyAccumulator {
  _DailyAccumulator({required this.date});

  final DateTime date;
  double? minTemp;
  double? maxTemp;
  int maxRainProb = 0;
  int representativeCode = 2;
  int _bestHourDiff = 99;

  void addTemp(double t) {
    if (minTemp == null || t < minTemp!) minTemp = t;
    if (maxTemp == null || t > maxTemp!) maxTemp = t;
  }

  void addWeather(int wmoCode, int rainProb, {required int hour}) {
    if (rainProb > maxRainProb) maxRainProb = rainProb;
    final diffFromNoon = (hour - 12).abs();
    if (diffFromNoon < _bestHourDiff) {
      _bestHourDiff = diffFromNoon;
      representativeCode = wmoCode;
    }
  }
}
