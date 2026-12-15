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

/// City model supporting both quick presets and any worldwide city via
/// offline presets + Photon Geocoding API.
class CityPreset {
  const CityPreset({
    required this.id,
    required this.nameMm,
    required this.nameEn,
    required this.countryCode,
    required this.countryNameMm,
    required this.latitude,
    required this.longitude,
    this.admin1,
    this.utcOffsetMinutes,
  });

  final String id;
  final String nameMm;
  final String nameEn;
  final String countryCode;
  final String countryNameMm;
  final double latitude;
  final double longitude;
  final String? admin1;
  final int? utcOffsetMinutes;

  bool get isMyanmar => countryCode.toUpperCase() == 'MM';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'nameMm': nameMm,
        'nameEn': nameEn,
        'countryCode': countryCode,
        'countryNameMm': countryNameMm,
        'latitude': latitude,
        'longitude': longitude,
        if (admin1 != null) 'admin1': admin1,
        if (utcOffsetMinutes != null) 'utcOffsetMinutes': utcOffsetMinutes,
      };

  static CityPreset fromJson(Map<String, dynamic> json) {
    return CityPreset(
      id: json['id']?.toString() ?? 'ygn',
      nameMm: json['nameMm']?.toString() ?? json['nameEn']?.toString() ?? 'ရန်ကုန်',
      nameEn: json['nameEn']?.toString() ?? 'Yangon',
      countryCode: json['countryCode']?.toString() ?? 'MM',
      countryNameMm: json['countryNameMm']?.toString() ??
          countryNameForCode(json['countryCode']?.toString() ?? 'MM'),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 16.8661,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 96.1951,
      admin1: json['admin1']?.toString(),
      utcOffsetMinutes: (json['utcOffsetMinutes'] as num?)?.toInt(),
    );
  }

  static String countryNameForCode(String code, {String? fallback}) {
    const map = <String, String>{
      'MM': 'မြန်မာ',
      'TH': 'ထိုင်း',
      'SG': 'စင်ကာပူ',
      'MY': 'မလေးရှား',
      'JP': 'ဂျပန်',
      'KR': 'ကိုရီးယား',
      'GB': 'ယူကေ',
      'UK': 'ယူကေ',
      'US': 'အမေရိကန်',
      'AU': 'ဩစတြေးလျ',
      'AE': 'ယူအေအီး',
      'CA': 'ကနေဒါ',
      'DE': 'ဂျာမနီ',
      'FR': 'ပြင်သစ်',
      'CN': 'တရုတ်',
      'TW': 'ထိုင်ဝမ်',
      'IN': 'အိန္ဒိယ',
    };
    return map[code.toUpperCase()] ?? fallback ?? code.toUpperCase();
  }

  static const List<CityPreset> presets = <CityPreset>[
    CityPreset(
      id: 'ygn',
      nameMm: 'ရန်ကုန်',
      nameEn: 'Yangon',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      latitude: 16.8661,
      longitude: 96.1951,
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'mdy',
      nameMm: 'မန္တလေး',
      nameEn: 'Mandalay',
      countryCode: 'MM',
      countryNameMm: 'မြန်မာ',
      latitude: 21.9588,
      longitude: 96.0891,
      utcOffsetMinutes: 390,
    ),
    CityPreset(
      id: 'bkk',
      nameMm: 'ဘန်ကောက်',
      nameEn: 'Bangkok',
      countryCode: 'TH',
      countryNameMm: 'ထိုင်း',
      latitude: 13.7563,
      longitude: 100.5018,
      utcOffsetMinutes: 420,
    ),
    CityPreset(
      id: 'sgp',
      nameMm: 'စင်ကာပူ',
      nameEn: 'Singapore',
      countryCode: 'SG',
      countryNameMm: 'စင်ကာပူ',
      latitude: 1.3521,
      longitude: 103.8198,
      utcOffsetMinutes: 480,
    ),
    CityPreset(
      id: 'kul',
      nameMm: 'ကွာလာလမ်ပူ',
      nameEn: 'Kuala Lumpur',
      countryCode: 'MY',
      countryNameMm: 'မလေးရှား',
      latitude: 3.1390,
      longitude: 101.6869,
      utcOffsetMinutes: 480,
    ),
    CityPreset(
      id: 'tyo',
      nameMm: 'တိုကျို',
      nameEn: 'Tokyo',
      countryCode: 'JP',
      countryNameMm: 'ဂျပန်',
      latitude: 35.6762,
      longitude: 139.6503,
      utcOffsetMinutes: 540,
    ),
    CityPreset(
      id: 'sel',
      nameMm: 'ဆိုးလ်',
      nameEn: 'Seoul',
      countryCode: 'KR',
      countryNameMm: 'ကိုရီးယား',
      latitude: 37.5665,
      longitude: 126.9780,
      utcOffsetMinutes: 540,
    ),
    CityPreset(
      id: 'lon',
      nameMm: 'လန်ဒန်',
      nameEn: 'London',
      countryCode: 'UK',
      countryNameMm: 'ယူကေ',
      latitude: 51.5072,
      longitude: -0.1276,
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

/// App theme preference supporting System, Light, and Dark modes.
enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemeMode(this.id);
  final String id;

  static AppThemeMode fromId(String? id) {
    return AppThemeMode.values.firstWhere(
      (m) => m.id == id,
      orElse: () => AppThemeMode.system,
    );
  }
}

/// Persisted user preferences (login-free, 100% local).
class UserProfile {
  const UserProfile({
    required this.onboardingCompleted,
    required this.sign,
    required this.city,
    required this.showLocalHolidays,
    this.themeMode = AppThemeMode.light,
    this.birthDate,
    this.dailyHoroscopeReminder = true,
    this.morningReminderHour = 7,
    this.morningReminderMinute = 0,
    this.sabbathEveReminder = true,
    this.weeklyHoroscopeReminder = true,
    this.personalReminders = true,
    this.birthdayGreeting = true,
    this.rainAlert = true,
  });

  final bool onboardingCompleted;
  final DateTime? birthDate;
  final MyanmarSign sign;
  final CityPreset city;
  final AppThemeMode themeMode;
  final bool showLocalHolidays;
  final bool dailyHoroscopeReminder;
  final int morningReminderHour;
  final int morningReminderMinute;
  final bool sabbathEveReminder;
  final bool weeklyHoroscopeReminder;
    final bool personalReminders;
    final bool birthdayGreeting;
    final bool rainAlert;

  bool get isDarkMode => themeMode == AppThemeMode.dark;

  UserProfile copyWith({
    bool? onboardingCompleted,
    DateTime? birthDate,
    MyanmarSign? sign,
    CityPreset? city,
    AppThemeMode? themeMode,
    bool? showLocalHolidays,
    bool? dailyHoroscopeReminder,
    int? morningReminderHour,
    int? morningReminderMinute,
    bool? sabbathEveReminder,
    bool? weeklyHoroscopeReminder,
    bool? personalReminders,
    bool? birthdayGreeting,
    bool? rainAlert,
  }) {
    return UserProfile(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      birthDate: birthDate ?? this.birthDate,
      sign: sign ?? this.sign,
      city: city ?? this.city,
      themeMode: themeMode ?? this.themeMode,
      showLocalHolidays: showLocalHolidays ?? this.showLocalHolidays,
      dailyHoroscopeReminder:
          dailyHoroscopeReminder ?? this.dailyHoroscopeReminder,
      morningReminderHour: morningReminderHour ?? this.morningReminderHour,
      morningReminderMinute:
          morningReminderMinute ?? this.morningReminderMinute,
      sabbathEveReminder: sabbathEveReminder ?? this.sabbathEveReminder,
      weeklyHoroscopeReminder:
          weeklyHoroscopeReminder ?? this.weeklyHoroscopeReminder,
    personalReminders: personalReminders ?? this.personalReminders,
    birthdayGreeting: birthdayGreeting ?? this.birthdayGreeting,
    rainAlert: rainAlert ?? this.rainAlert,
    );
  }
}
