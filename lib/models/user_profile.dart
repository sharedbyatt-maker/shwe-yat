/// 8 Myanmar birth-day signs (နေ့နံ ၈ မျိုး).
enum MyanmarSign {
  sun('sun', 'တနင်္ဂနွေ', 'တနင်္ဂနွေသား/သမီး'),
  mon('mon', 'တနင်္လာ', 'တနင်္လာသား/သမီး'),
  tue('tue', 'အင်္ဂါ', 'အင်္ဂါသား/သမီး'),
  wed('wed', 'ဗုဒ္ဓဟူး', 'ဗုဒ္ဓဟူးသား/သမီး'),
  rahu('rahu', 'ရာဟု', 'ရာဟုသား/သမီး'),
  thu('thu', 'ကြာသပတေး', 'ကြာသပတေးသား/သမီး'),
  fri('fri', 'သောကြာ', 'သောကြာသား/သမီး'),
  sat('sat', 'စနေ', 'စနေသား/သမီး');

  const MyanmarSign(this.id, this.nameMm, this.fullNameMm);

  final String id;
  final String nameMm;
  final String fullNameMm;

  static MyanmarSign fromId(String? id) {
    return MyanmarSign.values.firstWhere(
      (s) => s.id == id,
      orElse: () => MyanmarSign.mon,
    );
  }

  /// Auto-detects နေ့နံ from a Gregorian birth date.
  /// For Wednesday, [isWednesdayAfternoon] selects ရာဟု (Rahu) vs ဗုဒ္ဓဟူး.
  static MyanmarSign fromBirthDate(
    DateTime birthDate, {
    bool isWednesdayAfternoon = false,
  }) {
    switch (birthDate.weekday) {
      case DateTime.sunday:
        return MyanmarSign.sun;
      case DateTime.monday:
        return MyanmarSign.mon;
      case DateTime.tuesday:
        return MyanmarSign.tue;
      case DateTime.wednesday:
        return isWednesdayAfternoon ? MyanmarSign.rahu : MyanmarSign.wed;
      case DateTime.thursday:
        return MyanmarSign.thu;
      case DateTime.friday:
        return MyanmarSign.fri;
      case DateTime.saturday:
        return MyanmarSign.sat;
      default:
        return MyanmarSign.mon;
    }
  }
}

/// Quick preset cities for worldwide Myanmar users (PLAN_v2.md).
class CityPreset {
  const CityPreset({
    required this.id,
    required this.nameMm,
    required this.nameEn,
    required this.countryCode,
    required this.countryNameMm,
    required this.utcOffsetMinutes,
  });

  final String id;
  final String nameMm;
  final String nameEn;
  final String countryCode;
  final String countryNameMm;
  final int utcOffsetMinutes;

  bool get isMyanmar => countryCode == 'MM';

  static const List<CityPreset> presets = <CityPreset>[
    CityPreset(
      id: 'ygn',
      nameMm: 'ရန်ကုန်',
      nameEn: 'Yangon',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'mdy',
      nameMm: 'မန္တလေး',
      nameEn: 'Mandalay',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'bkk',
      nameMm: 'ဘန်ကောက်',
      nameEn: 'Bangkok',
      countryCode: 'TH',
      countryNameMm: 'ထိုင်း',
      utcOffsetMinutes: 420,
    ),
    CityPreset(
      id: 'sgp',
      nameMm: 'စင်ကာပူ',
      nameEn: 'Singapore',
      countryCode: 'SG',
      countryNameMm: 'စင်ကာပူ',
      utcOffsetMinutes: 480,
    ),
    CityPreset(
      id: 'kul',
      nameMm: 'ကွာလာလမ်ပူ',
      nameEn: 'Kuala Lumpur',
      countryCode: 'MY',
      countryNameMm: 'မလေးရှား',
      utcOffsetMinutes: 480,
    ),
    CityPreset(
      id: 'tyo',
      nameMm: 'တိုကျို',
      nameEn: 'Tokyo',
      countryCode: 'JP',
      countryNameMm: 'ဂျပန်',
      utcOffsetMinutes: 540,
    ),
    CityPreset(
      id: 'sel',
      nameMm: 'ဆိုးလ်',
      nameEn: 'Seoul',
      countryCode: 'KR',
      countryNameMm: 'ကိုရီးယား',
      utcOffsetMinutes: 540,
    ),
    CityPreset(
      id: 'lon',
      nameMm: 'လန်ဒန်',
      nameEn: 'London',
      countryCode: 'UK',
      countryNameMm: 'ယူကေ',
      utcOffsetMinutes: 0,
    ),
  ];

  static CityPreset fromId(String? id) {
    return presets.firstWhere(
      (c) => c.id == id,
      orElse: () => presets.first,
    );
  }
}

/// Persisted user preferences (login-free, 100% local).
class UserProfile {
  const UserProfile({
    required this.onboardingCompleted,
    required this.sign,
    required this.city,
    required this.isDarkMode,
    required this.showLocalHolidays,
    this.birthDate,
  });

  final bool onboardingCompleted;
  final DateTime? birthDate;
  final MyanmarSign sign;
  final CityPreset city;
  final bool isDarkMode;
  final bool showLocalHolidays;

  UserProfile copyWith({
    bool? onboardingCompleted,
    DateTime? birthDate,
    MyanmarSign? sign,
    CityPreset? city,
    bool? isDarkMode,
    bool? showLocalHolidays,
  }) {
    return UserProfile(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      birthDate: birthDate ?? this.birthDate,
      sign: sign ?? this.sign,
      city: city ?? this.city,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      showLocalHolidays: showLocalHolidays ?? this.showLocalHolidays,
    );
  }
}
