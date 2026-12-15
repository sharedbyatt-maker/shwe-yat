import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/myanmar_calendar/myanmar_calendar_engine.dart';

DateTime civil(DateTime d, [int offset = 0]) =>
    DateTime(d.year, d.month, d.day + offset);
int daysUntil(DateTime date, DateTime now) => DateTime.utc(
  date.year,
  date.month,
  date.day,
).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

enum RepeatRule {
  once('တစ်ကြိမ်တည်း'),
  monthly('လစဉ်'),
  yearly('နှစ်စဉ်'),
  lunar('မြန်မာလပြည့်/လကွယ်နေ့');

  const RepeatRule(this.label);
  final String label;
}

class Reminder {
  const Reminder(
    this.id,
    this.title,
    this.date, {
    this.category = 5,
    this.repeat = RepeatRule.once,
    this.lead = 0,
  });
  final String id, title;
  final DateTime date;
  final int category, lead;
  final RepeatRule repeat;
  static const categories = [
    'မွေးနေ့',
    'နှစ်ပတ်လည်',
    'အလှူအတန်း',
    'Passport / Visa / Work Permit',
    'လစာ / ဘေလ်ပေးရက်',
    'ကိုယ်ပိုင်မှတ်စု',
  ];
  static const leads = [0, 1, 7, 30];
  bool occurs(DateTime day) {
    if (daysUntil(day, date) < 0) return false;
    switch (repeat) {
      case RepeatRule.once:
        return daysUntil(day, date) == 0;
      case RepeatRule.yearly:
        if (day.month != date.month) return false;
        continue monthly;
      monthly:
      case RepeatRule.monthly:
        return day.day ==
            date.day.clamp(1, DateTime(day.year, day.month + 1, 0).day);
      case RepeatRule.lunar:
        final m = MyanmarCalendarEngine.fromGregorian(day);
        return m.isNewMoon || m.isFullMoon;
    }
  }

  DateTime? next(DateTime from) {
    final start = daysUntil(date, from) > 0 ? date : from;
    if (repeat == RepeatRule.once) return occurs(start) ? date : null;
    for (var i = 0; i <= 366; i++) {
      final d = civil(start, i);
      if (occurs(d)) return d;
    }
    return null;
  }

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'date': civil(date).toIso8601String().split('T').first,
    'category': category,
    'repeat': repeat.name,
    'lead': lead,
  };
  factory Reminder.parse(Map<String, dynamic> item) {
    final date = DateTime.parse(item['date'] as String);
    final r = Reminder(
      item['id'] as String,
      item['title'] as String,
      date,
      category: item['category'] as int,
      repeat: RepeatRule.values.byName(item['repeat'] as String),
      lead: item['lead'] as int,
    );
    if (r.toJson()['date'] != item['date'] ||
        date.year < 1900 ||
        date.year > 2200 ||
        !RegExp(r'^[0-9]{1,24}$').hasMatch(r.id) ||
        r.title.trim().isEmpty ||
        r.title.runes.length > 240 ||
        r.category < 0 ||
        r.category >= categories.length ||
        !leads.contains(r.lead)) {
      throw const FormatException();
    }
    return r;
  }
}

class ReminderStore extends ChangeNotifier {
  static const key = 'personal_reminders_v1';
  List<Reminder> _items = [];
  List<Reminder> get items => List.unmodifiable(_items);
  int count(DateTime d) => _items.where((r) => r.occurs(d)).length;
  String backup() => _encode(_items);
  String _encode(List<Reminder> rows) => jsonEncode({
    'shweYatReminders': 1,
    'items': rows.map((r) => r.toJson()).toList(),
  });
  static List<Reminder> decode(String text) {
    if (text.length > 1000000) throw const FormatException();
    final data = jsonDecode(text) as Map<String, dynamic>;
    final raw = data['items'] as List;
    if (data['shweYatReminders'] != 1 || raw.length > 500) {
      throw const FormatException();
    }
    final rows = [
      for (final item in raw) Reminder.parse(item as Map<String, dynamic>),
    ];
    if (rows.map((r) => r.id).toSet().length != rows.length) {
      throw const FormatException();
    }
    return rows;
  }

  Future<void> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw != null) _items = decode(raw);
  }

  Future<void> _save(List<Reminder> rows) async {
    final data = _encode(rows);
    final validated = decode(data);
    if (!await (await SharedPreferences.getInstance()).setString(key, data)) {
      throw StateError('storage');
    }
    _items = validated;
    notifyListeners();
  }

  Future<void> restore(String data) => _save(decode(data));
  Future<void> put(Reminder item) =>
      _save([..._items.where((r) => r.id != item.id), item]);
  Future<void> remove(String id) =>
      _save(_items.where((r) => r.id != id).toList());
  void reset() {
    _items = [];
    notifyListeners();
  }
}
