import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/daily_horoscope.dart';
import '../models/user_profile.dart';

/// 100% offline modular horoscope engine using deterministic 32-bit FNV-1a
/// hashing on `signId + "_" + yyyyMMdd + "_" + category`.
class HoroscopeService {
  Map<String, dynamic>? _templates;
  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> load({String? rawJsonOverride}) async {
    if (_loaded && rawJsonOverride == null) return;
    final raw = rawJsonOverride ??
        await rootBundle.loadString('assets/data/horoscope_templates.json');
    _templates = jsonDecode(raw) as Map<String, dynamic>;
    _loaded = true;
  }

  /// Pure deterministic 32-bit FNV-1a hash over UTF-8 bytes (never uses Dart's
  /// non-deterministic `String.hashCode`).
  static int fnv1a32(String input) {
    const int fnvPrime = 0x01000193;
    var hash = 0x811c9dc5;
    final bytes = utf8.encode(input);
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * fnvPrime) & 0xffffffff;
    }
    return hash;
  }

  static int _indexFor(String seed, int length) {
    if (length <= 0) return 0;
    return fnv1a32(seed) % length;
  }

  static Color _parseHexColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse('FF$cleaned', radix: 16) ?? 0xFFC89B3C;
    return Color(value);
  }

  static String _yyyyMMdd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  /// Generates a consistent daily horoscope for [sign] on [date].
  DailyHoroscope getDailyHoroscope(MyanmarSign sign, DateTime date) {
    final data = _templates;
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final dateKey = _yyyyMMdd(normalizedDate);

    if (data == null) {
      return DailyHoroscope(
        sign: sign,
        date: normalizedDate,
        starRating: 4,
        summary: 'စိတ်ချမ်းသာစရာ သတင်းကောင်း ကြားရတတ်သော နေ့ဖြစ်သည်။',
        work: 'စနစ်တကျ အာရုံစိုက် လုပ်ဆောင်ပါက အဆင်ပြေနိုင်သည်။',
        money: 'မလိုအပ်သော အသုံးစရိတ်များကို သတိထား စိစစ်သင့်သည်။',
        health: 'အိပ်ချိန်မှန်အောင် ဂရုစိုက်ပြီး ရေများများသောက်ပါ။',
        love: 'စကားချိုချိုသာသာ ပြောဆိုခြင်းဖြင့် နွေးထွေးမှု ရရှိနိုင်သည်။',
        yadaya: 'အိမ်ဘုရားတွင် သောက်တော်ရေ ကပ်လှူပြီး မေတ္တာပို့ ဆုတောင်းပါ။',
        luckyColorNameMm: 'ရွှေဝါရောင်',
        luckyColor: const Color(0xFFD4A017),
        luckyDirectionMm: 'အရှေ့အရပ်',
        disclaimer: 'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
      );
    }

    final pools = data['pools'] as Map<String, dynamic>;
    final colors = data['lucky_colors'] as List<dynamic>;
    final directions = data['directions_mm'] as List<dynamic>;

    String pickPool(String category) {
      final list = pools[category] as List<dynamic>? ?? const [];
      if (list.isEmpty) return '';
      final idx = _indexFor('${sign.id}_${dateKey}_$category', list.length);
      return list[idx].toString();
    }

    final colorMap = colors[
        _indexFor('${sign.id}_${dateKey}_color', colors.length)]
        as Map<String, dynamic>;
    final direction = directions[
            _indexFor('${sign.id}_${dateKey}_direction', directions.length)]
        .toString();
    final starRating = 3 + (_indexFor('${sign.id}_${dateKey}_rating', 3));

    return DailyHoroscope(
      sign: sign,
      date: normalizedDate,
      starRating: starRating,
      summary: pickPool('summary'),
      work: pickPool('work'),
      money: pickPool('money'),
      health: pickPool('health'),
      love: pickPool('love'),
      yadaya: pickPool('yadaya'),
      luckyColorNameMm: colorMap['name_mm']?.toString() ?? 'ရွှေဝါရောင်',
      luckyColor: _parseHexColor(colorMap['hex']?.toString() ?? '#D4A017'),
      luckyDirectionMm: direction,
      disclaimer: data['disclaimer']?.toString() ??
          'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
    );
  }
}
