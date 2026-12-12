/// Lunar phase in the Myanmar calendar.
enum MyanmarMoonPhase {
  waxing, // လဆန်း (0)
  fullMoon, // လပြည့် (1)
  waning, // လပြည့်ကျော် / လဆုတ် (2)
  newMoon, // လကွယ် (3)
}

/// Auspicious / inauspicious day classification.
enum AuspiciousDay {
  yatyaza, // ရက်ရာဇာ
  pyathada, // ပြဿဒါး
  afternoonPyathada, // မွန်းလွဲပြဿဒါး
  normal, // သာမန်ရက်
}

/// Immutable Myanmar calendar date computed offline from a Gregorian date.
class MyanmarDate {
  const MyanmarDate({
    required this.gregorianDate,
    required this.myanmarYear,
    required this.yearType,
    required this.monthIndex,
    required this.monthLength,
    required this.monthDay,
    required this.fortnightDay,
    required this.moonPhase,
    required this.weekday,
    required this.isSabbath,
    required this.isSabbathEve,
    required this.isYatyaza,
    required this.pyathadaType,
  });

  final DateTime gregorianDate;

  /// Myanmar Era (ME) year, e.g. 1388.
  final int myanmarYear;

  /// 0 = common year, 1 = little watat, 2 = big watat.
  final int yearType;

  /// 0 = First Waso, 1 = Tagu .. 4 = Waso (2nd Waso in watat), .. 12 = Tabaung,
  /// 13 = Late Tagu, 14 = Late Kason.
  final int monthIndex;

  /// 29 or 30 days.
  final int monthLength;

  /// Day within the lunar month (1..30).
  final int monthDay;

  /// Fortnight day (1..15).
  final int fortnightDay;

  final MyanmarMoonPhase moonPhase;

  /// 0 = Sat, 1 = Sun, 2 = Mon, 3 = Tue, 4 = Wed, 5 = Thu, 6 = Fri.
  final int weekday;

  /// ဥပုသ်နေ့ (Waxing 8, Full Moon, Waning 8, New Moon).
  final bool isSabbath;

  /// အဖိတ်နေ့ (day before Sabbath).
  final bool isSabbathEve;

  /// ရက်ရာဇာ
  final bool isYatyaza;

  /// 0 = none, 1 = ပြဿဒါး, 2 = မွန်းလွဲပြဿဒါး
  final int pyathadaType;

  bool get isWatatYear => yearType > 0;
  bool get isFullMoon => moonPhase == MyanmarMoonPhase.fullMoon;
  bool get isNewMoon => moonPhase == MyanmarMoonPhase.newMoon;
  bool get isPyathada => pyathadaType > 0;

  AuspiciousDay get auspiciousDay {
    if (isYatyaza) return AuspiciousDay.yatyaza;
    if (pyathadaType == 1) return AuspiciousDay.pyathada;
    if (pyathadaType == 2) return AuspiciousDay.afternoonPyathada;
    return AuspiciousDay.normal;
  }

  String get auspiciousLabelMm {
    switch (auspiciousDay) {
      case AuspiciousDay.yatyaza:
        return 'ရက်ရာဇာ';
      case AuspiciousDay.pyathada:
        return 'ပြဿဒါး';
      case AuspiciousDay.afternoonPyathada:
        return 'မွန်းလွဲပြဿဒါး';
      case AuspiciousDay.normal:
        return 'သာမန်ရက်';
    }
  }

  String get monthNameMm {
    switch (monthIndex) {
      case 0:
        return 'ပထမဝါဆို';
      case 1:
        return 'တန်ခူး';
      case 2:
        return 'ကဆုန်';
      case 3:
        return 'နယုန်';
      case 4:
        return isWatatYear ? 'ဒုတိယဝါဆို' : 'ဝါဆို';
      case 5:
        return 'ဝါခေါင်';
      case 6:
        return 'တော်သလင်း';
      case 7:
        return 'သီတင်းကျွတ်';
      case 8:
        return 'တန်ဆောင်မုန်း';
      case 9:
        return 'နတ်တော်';
      case 10:
        return 'ပြာသို';
      case 11:
        return 'တပို့တွဲ';
      case 12:
        return 'တပေါင်း';
      case 13:
        return 'နှောင်းတန်ခူး';
      case 14:
        return 'နှောင်းကဆုန်';
      default:
        return 'တန်ခူး';
    }
  }

  String get weekdayNameMm {
    const names = <String>[
      'စနေနေ့',
      'တနင်္ဂနွေနေ့',
      'တနင်္လာနေ့',
      'အင်္ဂါနေ့',
      'ဗုဒ္ဓဟူးနေ့',
      'ကြာသပတေးနေ့',
      'သောကြာနေ့',
    ];
    return names[weekday % 7];
  }

  String get yearMm => toMyanmarDigits(myanmarYear);

  /// Compact label for calendar grid cells, e.g. `ဆန်း ၅`, `လပြည့်`, `ဆုတ် ၈`, `လကွယ်`.
  String get shortLunarLabelMm {
    switch (moonPhase) {
      case MyanmarMoonPhase.waxing:
        return 'ဆန်း ${toMyanmarDigits(fortnightDay)}';
      case MyanmarMoonPhase.fullMoon:
        return 'လပြည့်';
      case MyanmarMoonPhase.waning:
        return 'ဆုတ် ${toMyanmarDigits(fortnightDay)}';
      case MyanmarMoonPhase.newMoon:
        return 'လကွယ်';
    }
  }

  /// Full Burmese lunar date, e.g. `နတ်တော်လဆန်း ၅ ရက်`, `နတ်တော်လပြည့်နေ့`.
  String get fullLunarLabelMm {
    switch (moonPhase) {
      case MyanmarMoonPhase.waxing:
        return '$monthNameMmလဆန်း ${toMyanmarDigits(fortnightDay)} ရက်';
      case MyanmarMoonPhase.fullMoon:
        return '$monthNameMmလပြည့်နေ့';
      case MyanmarMoonPhase.waning:
        return '$monthNameMmလပြည့်ကျော် ${toMyanmarDigits(fortnightDay)} ရက်';
      case MyanmarMoonPhase.newMoon:
        return '$monthNameMmလကွယ်နေ့';
    }
  }

  /// Converts ASCII digits to Myanmar numerals (e.g. 1388 -> ၁၃၈၈).
  static String toMyanmarDigits(int value) {
    const digits = <String>['၀', '၁', '၂', '၃', '၄', '၅', '၆', '၇', '၈', '၉'];
    final raw = value.toString();
    final buffer = StringBuffer();
    for (final codeUnit in raw.codeUnits) {
      if (codeUnit >= 48 && codeUnit <= 57) {
        buffer.write(digits[codeUnit - 48]);
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString();
  }
}
