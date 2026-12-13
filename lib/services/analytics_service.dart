import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Clean analytics abstraction ready to plug in Firebase Analytics once
/// `google-services.json` is configured.
abstract class AnalyticsService {
  Future<void> logEvent(String name, [Map<String, Object?> parameters = const {}]);

  Future<void> logHoroscopeViewed(String signId) =>
      logEvent('horoscope_viewed', <String, Object?>{'sign_id': signId});

  Future<void> logShareCardExported({
    required String signId,
    required String method,
  }) =>
      logEvent('share_card_exported', <String, Object?>{
        'sign_id': signId,
        'method': method,
      });

  Future<void> logYadayaUnlocked(String signId) =>
      logEvent('yadaya_unlocked', <String, Object?>{'sign_id': signId});

  Future<void> logDreamZeroResult(String query) =>
      logEvent('dream_zero_result', <String, Object?>{'query': query});

  Future<void> logCityChanged({
    required String cityId,
    required String countryCode,
  }) =>
      logEvent('city_changed', <String, Object?>{
        'city_id': cityId,
        'country_code': countryCode,
      });
}

/// Offline-safe local implementation storing event counters in `shared_preferences`.
class LocalAnalyticsService extends AnalyticsService {
  static const String _countsKey = 'local_analytics_event_counts_v1';

  @override
  Future<void> logEvent(
    String name, [
    Map<String, Object?> parameters = const {},
  ]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final counts = await getEventCounts();
      final updated = Map<String, int>.from(counts);
      updated[name] = (updated[name] ?? 0) + 1;
      await prefs.setString(_countsKey, jsonEncode(updated));
    } catch (_) {
      // Never impact UX if local analytics write fails.
    }
  }

  Future<Map<String, int>> getEventCounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_countsKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return const {};
    }
  }
}
