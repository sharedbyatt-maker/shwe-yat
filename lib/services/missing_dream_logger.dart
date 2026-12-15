import 'analytics_service.dart';

/// Count failed searches without retaining potentially identifying free text.
class MissingDreamLogger {
  MissingDreamLogger({this.analytics});
  final AnalyticsService? analytics;

  Future<void> logQuery(String query) async {
    if (query.trim().length < 2) return;
    await (analytics ?? LocalAnalyticsService()).logEvent('dream_zero_result');
  }
}
