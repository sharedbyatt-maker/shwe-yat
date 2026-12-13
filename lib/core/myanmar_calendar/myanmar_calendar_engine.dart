import 'myanmar_date.dart';

/// Pure-Dart 100% offline Myanmar Calendar engine based on Dr. Yan Naing Aye's
/// traditional Myanmar Calendar algorithm (ME Eras 1–3).
class MyanmarCalendarEngine {
  const MyanmarCalendarEngine._();

  /// Solar year in days (1577917828 / 4320000).
  static const double _solarYear = 1577917828.0 / 4320000.0;

  /// Lunar month in days (1577917828 / 53433336).
  static const double _lunarMonth = 1577917828.0 / 53433336.0;

  /// Starting offset of Myanmar Era 0.
  static const double _myanmarOffset = 1954168.050623;

  /// Converts a Gregorian date to Julian Day Number (at noon).
  static int gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        (153 * m + 2) ~/ 5 +
        365 * y +
        y ~/ 4 -
        y ~/ 100 +
        y ~/ 400 -
        32045;
  }

  /// Computes a [MyanmarDate] for any Gregorian [DateTime] completely offline.
  static MyanmarDate fromGregorian(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final jdn = gregorianToJdn(normalized.year, normalized.month, normalized.day);
    return fromJdn(jdn, normalized);
  }

  /// Computes a [MyanmarDate] from a Julian Day Number.
  static MyanmarDate fromJdn(int jdn, DateTime gregorianDate) {
    final my = ((jdn - 0.5 - _myanmarOffset) / _solarYear).floor();
    final yearInfo = _checkMyanmarYear(my);

    var dd = jdn - yearInfo.firstTagu + 1;
    final b = yearInfo.yearType ~/ 2; // 1 if big watat
    final c = yearInfo.yearType == 0 ? 1 : 0; // 1 if common year
    final myl = 354 + (1 - c) * 30 + b;
    final mmy = ((dd - 1) / myl).floor();
    dd -= mmy * myl;

    final a = ((dd + 423) / 512).floor();
    var mm = ((dd - b * a + c * a * 30 + 29.26) / 29.544).floor();
    final e = ((mm + 12) / 16).floor();
    final f = ((mm + 11) / 16).floor();
    final md = dd - (29.544 * mm - 29.26).floor() - b * e + c * f * 30;
    mm += f * 3 - e * 4 + 12 * mmy;

    var mml = 30 - (mm % 2);
    if (mm == 3) {
      mml += b; // Nayon has 30 days in a big watat year.
    }

    final mpIndex = ((md + 1) ~/ 16) + (md ~/ 16) + (md ~/ mml);
    final moonPhase = MyanmarMoonPhase.values[mpIndex.clamp(0, 3)];
    final fortnightDay = md - 15 * (md ~/ 16);
    final weekday = (jdn + 2) % 7;

    final isSabbath = md == 8 || md == 15 || md == 23 || md == mml;
    final isSabbathEve = md == 7 || md == 14 || md == 22 || md == mml - 1;

    final isYatyaza = _isYatyaza(mm, weekday);
    final pyathadaType = _pyathadaType(mm, weekday);

    return MyanmarDate(
      gregorianDate: gregorianDate,
      myanmarYear: my,
      yearType: yearInfo.yearType,
      monthIndex: mm,
      monthLength: mml,
      monthDay: md,
      fortnightDay: fortnightDay,
      moonPhase: moonPhase,
      weekday: weekday,
      isSabbath: isSabbath,
      isSabbathEve: isSabbathEve,
      isYatyaza: isYatyaza,
      pyathadaType: pyathadaType,
    );
  }

  /// Finds the next Sabbath (ဥပုသ်နေ့) on or after [fromDate] (or strictly after if [includeToday] is false).
  static MyanmarDate nextSabbath(DateTime fromDate, {bool includeToday = false}) {
    var cursor = DateTime(fromDate.year, fromDate.month, fromDate.day);
    if (!includeToday) {
      cursor = cursor.add(const Duration(days: 1));
    }
    for (var i = 0; i < 10; i++) {
      final mmDate = fromGregorian(cursor);
      if (mmDate.isSabbath) return mmDate;
      cursor = cursor.add(const Duration(days: 1));
    }
    return fromGregorian(cursor);
  }

  /// Formats a Gregorian month name in Burmese.
  static String gregorianMonthNameMm(int month) {
    const months = <String>[
      'ဇန်နဝါရီ',
      'ဖေဖော်ဝါရီ',
      'မတ်',
      'ဧပြီ',
      'မေ',
      'ဇွန်',
      'ဇူလိုင်',
      'ဩဂုတ်',
      'စက်တင်ဘာ',
      'အောက်တိုဘာ',
      'နိုဝင်ဘာ',
      'ဒီဇင်ဘာ',
    ];
    return months[(month - 1).clamp(0, 11)];
  }

  /// Yatyaza (ရက်ရာဇာ) calculation per Dr. Yan Naing Aye's algorithm.
  static bool _isYatyaza(int mm, int wd) {
    final m1 = mm % 4;
    final wd1 = (m1 ~/ 2) + 4;
    final wd2 = ((1 - (m1 ~/ 2)) + (m1 % 2)) * (1 + 2 * (m1 % 2));
    return wd == wd1 || wd == wd2;
  }

  /// Pyathada (ပြဿဒါး) calculation: 0 = none, 1 = full day, 2 = afternoon.
  static int _pyathadaType(int mm, int wd) {
    final m1 = mm % 4;
    const wda = <int>[1, 3, 3, 0, 2, 1, 2];
    if (m1 == wda[wd]) return 1;
    if (m1 == 0 && wd == 4) return 2;
    return 0;
  }

  static _MyanmarYearInfo _checkMyanmarYear(int my) {
    var yd = 0;
    final y2 = _checkWatat(my);
    var myt = y2.watat;

    late _WatatInfo y1;
    do {
      yd++;
      y1 = _checkWatat(my - yd);
    } while (y1.watat == 0 && yd < 3);

    if (myt > 0) {
      final nd = (y2.fullMoonJdn - y1.fullMoonJdn) % 354;
      myt = (nd ~/ 31) + 1; // 1 = little watat, 2 = big watat
    }

    final firstTagu = y1.fullMoonJdn + 354 * yd - 102;
    return _MyanmarYearInfo(yearType: myt, firstTagu: firstTagu);
  }

  static _WatatInfo _checkWatat(int my) {
    double ei;
    double wo;
    int nm;
    Map<int, int> fme;
    Set<int> wte;

    if (my >= 1312) {
      ei = 3;
      wo = -0.5;
      nm = 8;
      fme = const {1377: 1};
      wte = const {1344, 1345};
    } else if (my >= 1217) {
      ei = 2;
      wo = -1.0;
      nm = 4;
      fme = const {1234: 1, 1261: -1};
      wte = const {1263, 1264};
    } else {
      ei = 1.3;
      wo = -0.85;
      nm = -1;
      fme = const {};
      wte = const {};
    }

    final ta = (_solarYear / 12 - _lunarMonth) * (12 - nm);
    var ed = (_solarYear * (my + 3739)) % _lunarMonth;
    if (ed < ta) ed += _lunarMonth;

    var fm = (_solarYear * my + _myanmarOffset - ed + 4.5 * _lunarMonth + wo).round();
    var watat = 0;

    if (ei >= 2) {
      final tw = _lunarMonth - (_solarYear / 12 - _lunarMonth) * nm;
      if (ed >= tw) watat = 1;
    } else {
      var w = (my * 7 + 2) % 19;
      if (w < 0) w += 19;
      watat = w ~/ 12;
    }

    if (wte.contains(my)) {
      watat ^= 1;
    }
    if (fme.containsKey(my)) {
      fm += fme[my]!;
    }

    return _WatatInfo(watat: watat, fullMoonJdn: fm);
  }
}

class _WatatInfo {
  const _WatatInfo({required this.watat, required this.fullMoonJdn});
  final int watat;
  final int fullMoonJdn;
}

class _MyanmarYearInfo {
  const _MyanmarYearInfo({required this.yearType, required this.firstTagu});
  final int yearType;
  final int firstTagu;
}
