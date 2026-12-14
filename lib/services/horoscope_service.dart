import 'dart:convert';
import 'reading_history.dart';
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
  final history = ReadingHistory();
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
    final d = DateTime.utc(date.year, date.month, date.day);
    // ISO week date: Thursday of the current week determines the ISO week-year.
    final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
    final firstJan = DateTime.utc(thursday.year, 1, 1);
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
        health: 'ကိုယ့်အတွက် အေးဆေးနားချိန်လေး ရှာကြည့်ပါ။',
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
    final seed = '${sign.id}_$dateKey';
    final (base, width) = switch (alignment.relation) {
      PlanetaryRelation.innerFriend => (90, 9),
      PlanetaryRelation.harmonyPair => (83, 7),
      PlanetaryRelation.neutral => (72, 11),
      PlanetaryRelation.innerEnemy => (60, 12),
    };
    const times = [
      'မနက် ၇:၀၀ – ၉:၀၀',
      'မနက် ၈:၀၀ – ၁၀:၀၀',
      'မနက် ၉:၀၀ – ၁၁:၀၀',
      'နေ့လယ် ၁:၀၀ – ၃:၀၀',
      'နေ့လယ် ၂:၀၀ – ၄:၀၀',
      'ညနေ ၄:၀၀ – ၆:၀၀',
    ];

    // The planetary pattern repeats weekly. Count occurrences of this
    // tone since Monday 1970-01-05, independent of missed app visits.
    final monday = DateTime.utc(date.year, date.month, date.day - date.weekday + 1);
    final weeks = monday.difference(DateTime.utc(1970, 1, 5)).inDays ~/ 7;
    var perWeek = 0;
    var earlier = 0;
    for (var i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      if (BaydinEngine.dailyAlignment(sign, day).toneKey == alignment.toneKey) {
        perWeek++;
        if (day.weekday < date.weekday) earlier++;
      }
    }
    final ordinal = weeks * perWeek + earlier;

    String pick(String category) {
      final tones = pools[category] as Map<String, dynamic>;
      final list = tones[alignment.toneKey] as List<dynamic>;
      final key = '${sign.id}_${alignment.toneKey}_$category';
      // Coprime strides visit every entry before repeating. Vary the
      // permutation by cycle so the six categories do not repeat together.
      final n = list.length;
      final cycle = (ordinal - ordinal % n) ~/ n;
      var step = 4 + _indexFor(key, n ~/ 2);
      while (step.gcd(n) != 1) {
        step++;
      }
      // Stagger cycle starts to keep combinations fresh across the year.
      final advance = switch (category) {
        'summary' => 0,
        'work' => 1,
        'money' => 2,
        'health' => 3,
        'love' => 4,
        _ => 5,
      };
      final shift = _indexFor('${key}_start', n);
      return list[((ordinal + cycle * advance) * step + shift) % n] as String;
    }

    String extra(String key) {
      final list = data[key] as List<dynamic>;
      final day = weeks * 7 + date.weekday;
      // Reorder within four-day blocks each cycle. Every entry still appears
      // once per cycle, and repeats are at least length - 3 days apart.
      final n = list.length;
      final position = day % n;
      final cycle = (day - position) ~/ n;
      final start = position - position % 4;
      final size = (n - start).clamp(1, 4);
      final offset = _indexFor('${sign.id}_${key}_${cycle}_$start', size);
      final slot = start + (position - start + offset) % size;
      return list[(slot + _indexFor('${sign.id}_$key', n)) % n] as String;
    }

    final colorMap = colors[
        _indexFor('${sign.id}_${dateKey}_color_v2', colors.length)]
        as Map<String, dynamic>;
    final direction = directions[
            _indexFor('${dateKey}_${sign.id}_dir_v2', directions.length)]
        .toString();

    return DailyHoroscope(
      sign: sign,
      date: normalizedDate,
      alignment: alignment,
      starRating: alignment.starRating,
      scores: {
        for (final key in ['work', 'money', 'love', 'health'])
          key: base + _indexFor('${seed}_score_$key', width),
      },
      luckyTime: times[_indexFor('${seed}_time', times.length)],
      avoidTip: extra('avoid_tips'),
      quote: extra('daily_quotes'),
      summary: pick('summary'),
      work: pick('work'),
      money: pick('money'),
      health: pick('health'),
      love: pick('love'),
      yadaya: pick('yadaya'),
      luckyColorNameMm: colorMap['name_mm']?.toString() ?? 'ရွှေဝါရောင်',
      luckyColor: _parseHexColor(colorMap['hex']?.toString() ?? '#D4A017'),
      luckyDirectionMm: direction,
      disclaimer: data['disclaimer']?.toString() ??
          'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
    );
  }

  /// The Sunday evening reminder announces the coming week.
  static DateTime weeklyReference(DateTime local) {
    if (local.weekday == DateTime.sunday && local.hour >= 19) {
      return DateTime(local.year, local.month, local.day + 1);
    }
    return local;
  }

  /// Generates a deterministic weekly outlook seeded by `signId + ISO_year_week`,
  /// highlighting the best day of the week via `BaydinEngine`.
  WeeklyHoroscope getWeeklyHoroscope(MyanmarSign sign, DateTime referenceDate) {
    final normalized =
        DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    // Civil weekdays must not move when a DST transition changes day length.
    DateTime dayOfWeek(int offset) => DateTime(
      normalized.year,
      normalized.month,
      normalized.day - normalized.weekday + 1 + offset,
    );
    final weekStart = dayOfWeek(0);
    final weekEnd = dayOfWeek(6);
    final weekKey = isoYearWeek(normalized);

    // Find best day of the week (Mon..Sun) using planetary alignment.
    DateTime bestDay = weekStart;
    var bestAlign = BaydinEngine.dailyAlignment(sign, weekStart);
    for (var i = 1; i < 7; i++) {
      final candidate = dayOfWeek(i);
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

    // Count Mondays independently of DST or an ISO week-year rollover.
    final weekOrdinal = DateTime.utc(weekStart.year, weekStart.month, weekStart.day)
        .difference(DateTime.utc(1970, 1, 5)).inDays ~/ 7;

    String pickWeekly(String key, String fallback) {
      final list = weeklyPools[key] as List<dynamic>?;
      if (list == null || list.isEmpty) return fallback;
      // A coprime step visits every item once before reusing it. The
      // current pool lengths (12, 10, 10, 9) yield 180 distinct weekly sets.
      final seed = '${sign.id}_$key';
      final start = _indexFor(seed, list.length);
      var step = 1 + _indexFor('${seed}_stride', list.length);
      while (step.gcd(list.length) != 1) {
        step++;
      }
      return list[(start + weekOrdinal * step) % list.length].toString();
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
        'ကိုယ်နှစ်သက်တဲ့ ဝါသနာလေးကို အချိန်ပေးကြည့်ပါ။',
      ),
      luckyColorNameMm: luckyColorName,
      luckyColor: luckyColor,
      disclaimer: data?['disclaimer']?.toString() ??
          'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
    );
  }
}
