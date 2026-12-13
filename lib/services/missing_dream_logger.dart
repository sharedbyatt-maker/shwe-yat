import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'analytics_service.dart';

/// Logs zero-result dream search queries locally in `shared_preferences`
/// and forwards them to [AnalyticsService].
class MissingDreamLogger {
  MissingDreamLogger({this.analytics});

  final AnalyticsService? analytics;
  static const String _storageKey = 'missing_dream_queries_v1';
  static const int _maxStoredQueries = 200;

  Future<void> logQuery(String query) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.length < 2) return;

    await analytics?.logDreamZeroResult(normalized);

    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = await getLoggedQueries();
      final updated = Map<String, int>.from(existing);
      updated[normalized] = (updated[normalized] ?? 0) + 1;

      if (updated.length > _maxStoredQueries) {
        final sortedKeys = updated.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final trimmed = <String, int>{
          for (final e in sortedKeys.take(_maxStoredQueries)) e.key: e.value,
        };
        await prefs.setString(_storageKey, jsonEncode(trimmed));
      } else {
        await prefs.setString(_storageKey, jsonEncode(updated));
      }
    } catch (_) {
      // Never block search UX if storage fails.
    }
  }

  Future<Map<String, int>> getLoggedQueries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return const {};
    }
  }
}
