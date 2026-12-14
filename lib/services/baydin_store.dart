import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Entry = Map<String, dynamic>;

Future<List<Entry>> loadReadings(AssetBundle bundle, String asset) async {
  final data = await bundle.loadString('assets/data/$asset.json');
  return (jsonDecode(data) as List).cast<Entry>();
}

class BaydinStore {
  BaydinStore(this.prefs);
  final SharedPreferences prefs;

  static String _day(DateTime now) => now.toIso8601String().split('T').first;
  String _key(String profile) => 'fortune_v1_$profile';
  int? drawn(String profile, DateTime now) {
    final row = prefs.getStringList(_key(profile));
    if (row == null || row.length != 2 || row.first != _day(now)) return null;
    final index = int.tryParse(row.last);
    return index != null && index >= 0 && index < 60 ? index : null;
  }

  Future<int?> draw(
    String profile,
    DateTime now, {
    bool rewarded = false,
  }) async {
    final previous = drawn(profile, now);
    if (previous != null && !rewarded) return null;
    final random = Random();
    final index = previous == null
        ? random.nextInt(60)
        : (previous + 1 + random.nextInt(59)) % 60;
    if (!await prefs.setStringList(_key(profile), [_day(now), '$index'])) {
      throw StateError('draw');
    }
    return index;
  }

  int lastChant(int length) {
    final id = prefs.getInt('chant_last') ?? 0;
    return id >= 0 && id < length ? id : 0;
  }

  Future<bool> selectChant(int id) => prefs.setInt('chant_last', id);
  int get textSize => (prefs.getInt('chant_size') ?? 19).clamp(15, 33);
  Future<bool> resize(int size) => prefs.setInt('chant_size', size.clamp(15, 33));

  bool bookmarked(int id) => prefs.getBool('chant_star_$id') ?? false;
  Future<bool> toggle(int id) =>
      prefs.setBool('chant_star_$id', !bookmarked(id));
  int count(int id) => prefs.getInt('chant_count_$id') ?? 0;
  Future<bool> countTap(int id, {bool reset = false}) =>
      prefs.setInt('chant_count_$id', reset ? 0 : count(id) + 1);
}
