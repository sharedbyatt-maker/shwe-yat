import 'package:shared_preferences/shared_preferences.dart';

enum FullScreenKind { interstitial, rewarded, appOpen }

/// Session eligibility is latched once. Persist wall-clock deadlines across
/// process death, but never carry actions into a new session.
class AdPacing {
  AdPacing(this.started);
  final DateTime started;
  static const cooldown = Duration(minutes: 3);
  static const openInterval = Duration(hours: 4);
  static const _session = 'ads_session_seen';
  static const _last = 'ads_last_fullscreen';
  static const _open = 'ads_last_open';
  static const _day = 'interstitial_count_date_v1';
  static const _count = 'interstitial_count_v1';
  static const _opens = 'ads_open_count';
  SharedPreferences? _prefs;
  bool first = true;
  int actions = 0;
  int _dreams = 0;

  Future<void> begin(SharedPreferences prefs) async {
    if (_prefs != null) return;
    _prefs = prefs;
    first = prefs.getBool(_session) != true;
    await prefs.setBool(_session, true);
  }

  void resetSession() {
    first = true;
    actions = 0;
    _dreams = 0;
  }

  bool dreamOpened() => ++_dreams % 3 == 0;
  String _date(DateTime now) => now.toIso8601String().split('T').first;
  int _today(String key, DateTime now) =>
      _prefs?.getString(_day) == _date(now) ? (_prefs?.getInt(key) ?? 0) : 0;
  bool _elapsed(String key, DateTime now, Duration delay) {
    final stamp = _prefs?.getInt(key);
    return stamp == null ||
        now.millisecondsSinceEpoch - stamp >= delay.inMilliseconds;
  }

  bool canInterrupt(DateTime now) =>
      !first &&
      actions >= 2 &&
      now.difference(started) >= const Duration(seconds: 45) &&
      _today(_count, now) < 8 &&
      _elapsed(_last, now, cooldown);

  bool canOpen(DateTime now, DateTime? loaded) =>
      !first &&
      loaded != null &&
      !loaded.isAfter(now) &&
      now.difference(loaded) < openInterval &&
      _today(_opens, now) < 3 &&
      _elapsed(_open, now, openInterval) &&
      _elapsed(_last, now, cooldown);

  Future<void> shown(FullScreenKind kind, DateTime now) async {
    final prefs = _prefs;
    if (prefs == null || kind == FullScreenKind.rewarded) return;
    final open = kind == FullScreenKind.appOpen;
    final count = _today(_count, now);
    final opens = _today(_opens, now);
    actions = 0;
    await Future.wait([
      prefs.setInt(_count, count + (open ? 0 : 1)),
      prefs.setInt(_opens, opens + (open ? 1 : 0)),
      prefs.setString(_day, _date(now)),
      prefs.setInt(_last, now.millisecondsSinceEpoch),
      if (open) prefs.setInt(_open, now.millisecondsSinceEpoch),
    ]);
  }

  Future<void> dismissed(DateTime now) async {
    actions = 0;
    await _prefs?.setInt(_last, now.millisecondsSinceEpoch);
  }
}
