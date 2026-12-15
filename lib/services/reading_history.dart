import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/baydin/destiny.dart';
import '../models/user_profile.dart';

class ReadingProfile {
  ReadingProfile(
    this.name,
    this.birthDate, {
    this.afternoon = false,
    String? id,
  }) : id =
           id ??
           base64Url.encode(List.generate(12, (_) => _random.nextInt(256)));
  static final _random = Random.secure();
  final String id;

  final String name;
  final DateTime birthDate;
  final bool afternoon;

  Destiny get destiny => Destiny(birthDate, sign);

  MyanmarSign get sign =>
      MyanmarSign.fromBirthDate(birthDate, isWednesdayAfternoon: afternoon);

  String encode() =>
      jsonEncode([name, birthDate.toIso8601String(), afternoon, id]);

  static ReadingProfile decode(String raw) {
    final row = jsonDecode(raw) as List<dynamic>;
    return ReadingProfile(
      row[0] as String,
      DateTime.parse(row[1] as String),
      afternoon: row[2] as bool,
      id: row.length > 3 ? row[3] as String : null,
    );
  }
}

/// The existing onboarding profile occupies the first of five slots.
/// One streak belongs to the reader regardless of whose sign is viewed.
class ReadingHistory {
  static const maxExtras = 4;
  static const _peopleKey = 'horoscope_people_v1';
  static const _streakKey = 'horoscope_streak_v1';
  ReadingProfile? active;
  final List<ReadingProfile> _people = [];
  List<ReadingProfile> get people => List.unmodifiable(_people);
  SharedPreferences? _prefs;
  int? _lastDay;
  int _count = 0;
  int get count => _count;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    active = null;
    _people.clear();
    final stored = prefs.getStringList(_peopleKey) ?? <String>[];
    bool migrated = false;
    for (final raw in stored.take(maxExtras)) {
      try {
        final member = ReadingProfile.decode(raw);
        _people.add(member);
        if (member.encode() != raw) migrated = true;
      } on Object {
        // A malformed entry must not hide other family members.
        continue;
      }
    }
    if (migrated) {
      await _save();
    }
    final pair = prefs.getStringList(_streakKey);
    _lastDay = pair?.length == 2 ? int.tryParse(pair![0]) : null;
    _count = _lastDay == null ? 0 : int.tryParse(pair![1]) ?? 0;
  }

  Future<bool> add(ReadingProfile person) async {
    if (_people.length >= maxExtras || person.name.trim().isEmpty) return false;
    _people.add(person);
    if (await _save()) return true;
    _people.remove(person);
    return false;
  }

  Future<bool> remove(ReadingProfile person) async {
    final index = _people.indexOf(person);
    if (index < 0) return false;
    _people.removeAt(index);
    if (await _save()) {
      if (active == person) active = null;
      await _prefs?.remove('annual_${person.id}');
      for (var month = 1; month <= 12; month++) {
        await _prefs?.remove('finder_${person.id}_$month');
      }
      await _prefs?.remove('fortune_v1_${person.id}');
      return true;
    }
    _people.insert(index, person);
    return false;
  }

  Future<bool> _save() async {
    final prefs = _prefs;
    if (prefs == null) return false;
    try {
      return await prefs.setStringList(
        _peopleKey,
        _people.map((p) => p.encode()).toList(),
      );
    } on Exception {
      return false;
    }
  }

  Future<void> visit(DateTime local) async {
    // Count civil dates even across 23/25-hour daylight saving days.
    final day = DateTime.utc(
      local.year,
      local.month,
      local.day,
    ).difference(DateTime.utc(1970)).inDays;
    if (_lastDay == day) return;
    _count = _lastDay == day - 1 ? _count + 1 : 1;
    _lastDay = day;
    try {
      await _prefs?.setStringList(_streakKey, ['$day', '$_count']);
    } on Exception {
      // Keep this session's badge even when device storage is unavailable.
    }
  }

  void resetInMemory() {
    active = null;
    _people.clear();
    _lastDay = null;
    _count = 0;
  }

  Future<void> clear() async {
    resetInMemory();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await Future.wait([prefs.remove(_peopleKey), prefs.remove(_streakKey)]);
  }
}
