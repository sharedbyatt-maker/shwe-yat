import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/baydin/baydin_engine.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../core/myanmar_calendar/myanmar_date.dart';
import '../models/daily_horoscope.dart';
import '../models/user_profile.dart';
import '../models/weekly_horoscope.dart';

/// 100% offline modular horoscope engine combining traditional Myanmar
/// planetary alignment (`BaydinEngine`) with deterministic 32-bit FNV-1a
/// selection for daily and weekly readings.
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

  /// Returns ISO-8601 year-week identifier such as `2026W50`.
  static String isoYearWeek(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    // ISO week date: Thursday of the current week determines the ISO week-year.
    final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
    final firstJan = DateTime(thursday.year, 1, 1);
    final weekNumber = ((thursday.difference(firstJan).inDays) ~/ 7) + 1;
    return '${thursday.year}W${weekNumber.toString().padLeft(2, '0')}';
  }

  /// Generates a consistent daily horoscope for [sign] on [date], driven by
  /// traditional Myanmar planetary alignment (`positive`/`balanced`/`cautious`).
  DailyHoroscope getDailyHoroscope(MyanmarSign sign, DateTime date) {
    final data = _templates;
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final dateKey = _yyyyMMdd(normalizedDate);
    final alignment = BaydinEngine.dailyAlignment(sign, normalizedDate);

    if (data == null) {
      return DailyHoroscope(
        sign: sign,
        date: normalizedDate,
        alignment: alignment,
        starRating: alignment.starRating,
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
    final tonedSummaries =
        data['toned_summaries'] as Map<String, dynamic>? ?? const {};
    final tonedWork = data['toned_work'] as Map<String, dynamic>? ?? const {};
    final colors = data['lucky_colors'] as List<dynamic>;
    final directions = data['directions_mm'] as List<dynamic>;

    String pickPool(String category) {
      final list = pools[category] as List<dynamic>? ?? const [];
      if (list.isEmpty) return '';
      final idx = _indexFor('${sign.id}_${dateKey}_$category', list.length);
      return list[idx].toString();
    }

    String pickToned(
      Map<String, dynamic> tonedMap,
      String fallbackCategory,
      String seedTag,
    ) {
      final list = tonedMap[alignment.toneKey] as List<dynamic>?;
      if (list != null && list.isNotEmpty) {
        final idx = _indexFor(
          '${sign.id}_${dateKey}_${alignment.toneKey}_$seedTag',
          list.length,
        );
        return list[idx].toString();
      }
      return pickPool(fallbackCategory);
    }

    final colorMap = colors[
        _indexFor('${sign.id}_${dateKey}_color', colors.length)]
        as Map<String, dynamic>;
    final direction = directions[
            _indexFor('${sign.id}_${dateKey}_direction', directions.length)]
        .toString();

    return DailyHoroscope(
      sign: sign,
      date: normalizedDate,
      alignment: alignment,
      starRating: alignment.starRating,
      summary: pickToned(tonedSummaries, 'summary', 'summary'),
      work: pickToned(tonedWork, 'work', 'work'),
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

  /// Generates a deterministic weekly outlook seeded by `signId + ISO_year_week`,
  /// highlighting the best day of the week via `BaydinEngine`.
  WeeklyHoroscope getWeeklyHoroscope(MyanmarSign sign, DateTime referenceDate) {
    final normalized =
        DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final weekStart =
        normalized.subtract(Duration(days: normalized.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 6));
    final weekKey = isoYearWeek(normalized);

    // Find best day of the week (Mon..Sun) using planetary alignment.
    DateTime bestDay = weekStart;
    var bestAlign = BaydinEngine.dailyAlignment(sign, weekStart);
    for (var i = 1; i < 7; i++) {
      final candidate = weekStart.add(Duration(days: i));
      final align = BaydinEngine.dailyAlignment(sign, candidate);
      if (align.starRating > bestAlign.starRating) {
        bestDay = candidate;
        bestAlign = align;
      }
    }

    final bestMm = MyanmarCalendarEngine.fromGregorian(bestDay);
    final bestDayLabelMm =
        '${bestMm.weekdayNameMm} (${MyanmarCalendarEngine.gregorianMonthNameMm(bestDay.month)} ${MyanmarDate.toMyanmarDigits(bestDay.day)})';
    final weekRangeLabelMm =
        '${MyanmarCalendarEngine.gregorianMonthNameMm(weekStart.month)} ${MyanmarDate.toMyanmarDigits(weekStart.day)} – ${MyanmarCalendarEngine.gregorianMonthNameMm(weekEnd.month)} ${MyanmarDate.toMyanmarDigits(weekEnd.day)}';

    final data = _templates;
    final weeklyPools =
        data?['weekly_pools'] as Map<String, dynamic>? ?? const {};
    final colors = data?['lucky_colors'] as List<dynamic>? ?? const [];

    String pickWeekly(String key, String fallback) {
      final list = weeklyPools[key] as List<dynamic>?;
      if (list == null || list.isEmpty) return fallback;
      final idx = _indexFor('${sign.id}_${weekKey}_$key', list.length);
      return list[idx].toString();
    }

    String luckyColorName = 'ရွှေဝါရောင်';
    Color luckyColor = const Color(0xFFD4A017);
    if (colors.isNotEmpty) {
      final cm = colors[_indexFor('${sign.id}_${weekKey}_color', colors.length)]
          as Map<String, dynamic>;
      luckyColorName = cm['name_mm']?.toString() ?? luckyColorName;
      luckyColor = _parseHexColor(cm['hex']?.toString() ?? '#D4A017');
    }

    return WeeklyHoroscope(
      sign: sign,
      isoYearWeek: weekKey,
      weekStart: weekStart,
      weekEnd: weekEnd,
      weekRangeLabelMm: weekRangeLabelMm,
      bestDayDate: bestDay,
      bestDayLabelMm: bestDayLabelMm,
      bestDayBadgeMm: bestAlign.badgeMm,
      overviewMm: pickWeekly(
        'overview',
        'ယခုတစ်ပတ်သည် တည်ငြိမ်စွာ တိုးတက်မှုရနိုင်သော အပတ်ဖြစ်သည်။',
      ),
      careerFocusMm: pickWeekly(
        'career_focus',
        'အရေးကြီးဆုံး ပန်းတိုင်များကို စနစ်တကျ ဦးစားပေး လုပ်ဆောင်ပါ။',
      ),
      relationshipFocusMm: pickWeekly(
        'relationship_focus',
        'မိသားစုနှင့် မိတ်ဆွေများအပေါ် စိတ်ရှည်နွေးထွေးစွာ ဆက်ဆံပါ။',
      ),
      wellbeingFocusMm: pickWeekly(
        'wellbeing_focus',
        'အိပ်ချိန်မှန်အောင် ဂရုစိုက်ပြီး နေ့စဉ် ရေလုံလောက်စွာ သောက်ပါ။',
      ),
      luckyColorNameMm: luckyColorName,
      luckyColor: luckyColor,
      disclaimer: data?['disclaimer']?.toString() ??
          'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
    );
  }
}
