import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Clean analytics abstraction ready to plug in Firebase Analytics once
/// `google-services.json` is configured.
abstract class AnalyticsService {
  Future<void> logEvent(
    String name, [
    Map<String, Object?> parameters = const {},
  ]);

  Future<void> logHoroscopeViewed(String signId) =>
      logEvent('horoscope_viewed', <String, Object?>{'sign_id': signId});

  Future<void> logShareCardExported({
    required String signId,
    required String method,
  }) => logEvent('share_card_exported', <String, Object?>{
    'sign_id': signId,
    'method': method,
  });

  Future<void> logYadayaUnlocked(String signId) =>
      logEvent('yadaya_unlocked', <String, Object?>{'sign_id': signId});

  Future<void> logDreamZeroResult(String query) =>
      logEvent('dream_zero_result');

  Future<void> logCityChanged({
    required String cityId,
    required String countryCode,
  }) => logEvent('city_changed', <String, Object?>{
    'city_id': cityId,
    'country_code': countryCode,
  });
}

/// Offline-safe local implementation storing event counters in `shared_preferences`.
class LocalAnalyticsService extends AnalyticsService {
  static const String _countsKey = 'local_analytics_event_counts_v1';

  static const allowed = {
    'app_open',
    'session',
    'active_days',
    'return_days',
    'calendar',
    'home',
    'dreams',
    'baydin',
    'reminders',
    'sticks',
    'wallpaper',
    'numbers',
    'chants',
    'compatibility',
    'yearly',
    'finder',
    'horoscope_viewed',
    'share_card_exported',
    'yadaya_unlocked',
    'dream_zero_result',
    'city_changed',
    'reward_requested',
    'reward_completed',
    'reward_unavailable',
    'reward_dismissed',
  };
  static const _last = 'last_active_day_v1';
  Future<void> visit(DateTime now) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Retire the previous free-text telemetry on upgrade.
      if (prefs.containsKey('missing_dream_queries_v1')) {
        await prefs.remove('missing_dream_queries_v1');
      }
      final today =
          DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
      final old = prefs.getInt(_last);
      if (old == today) return;
      await prefs.setInt(_last, today);
      await logEvent('active_days');
      if (old != null) await logEvent('return_days');
    } catch (_) {}
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_countsKey);
    await prefs.remove(_last);
  }

  static Map<String, int> _read(SharedPreferences prefs) {
    final raw = prefs.getString(_countsKey);
    if (raw == null) return {};
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final e in data.entries)
        if (allowed.contains(e.key) && e.value is int) e.key: e.value as int,
    };
  }

  @override
  Future<void> logEvent(
    String name, [
    Map<String, Object?> parameters = const {},
  ]) async {
    if (!allowed.contains(name)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      // Synchronous cache read and update keep concurrent increments atomic.
      final counts = _read(prefs);
      counts[name] = (counts[name] ?? 0) + 1;
      await prefs.setString(_countsKey, jsonEncode(counts));
    } catch (_) {}
  }

  Future<Map<String, int>> getEventCounts() async {
    try {
      return _read(await SharedPreferences.getInstance());
    } catch (_) {
      return {};
    }
  }
}
