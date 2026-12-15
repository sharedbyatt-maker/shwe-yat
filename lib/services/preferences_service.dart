import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

class PreferencesService {
  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyBirthDateIso = 'birth_date_iso';
  static const String _keySignId = 'sign_id';
  static const String _keyCityId = 'city_id';
  static const String _keyCityJson = 'city_json';
  static const String _keyIsDarkMode = 'is_dark_mode';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyShowLocalHolidays = 'show_local_holidays';
  static const String _keyDailyHoroscopeReminder = 'daily_horoscope_reminder';
  static const String _keyMorningHour = 'morning_reminder_hour';
  static const String _keyMorningMinute = 'morning_reminder_minute';
  static const String _keySabbathEveReminder = 'sabbath_eve_reminder';
  static const String _keyWeeklyHoroscopeReminder = 'weekly_horoscope_reminder';

  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final onboardingCompleted = prefs.getBool(_keyOnboardingCompleted) ?? false;
    final birthDateIso = prefs.getString(_keyBirthDateIso);
    final birthDate = birthDateIso != null
        ? DateTime.tryParse(birthDateIso)
        : null;
    final sign = MyanmarSign.fromId(prefs.getString(_keySignId));

    CityPreset city;
    final cityJsonStr = prefs.getString(_keyCityJson);
    if (cityJsonStr != null && cityJsonStr.isNotEmpty) {
      try {
        city = CityPreset.fromJson(
          jsonDecode(cityJsonStr) as Map<String, dynamic>,
        );
      } catch (_) {
        city = CityPreset.fromId(prefs.getString(_keyCityId));
      }
    } else {
      city = CityPreset.fromId(prefs.getString(_keyCityId));
    }

    final savedThemeId = prefs.getString(_keyThemeMode);
    AppThemeMode themeMode;
    if (savedThemeId != null) {
      themeMode = AppThemeMode.fromId(savedThemeId);
    } else {
      final legacyDark = prefs.getBool(_keyIsDarkMode) ?? false;
      themeMode = legacyDark ? AppThemeMode.dark : AppThemeMode.light;
    }

    final showLocalHolidays = prefs.getBool(_keyShowLocalHolidays) ?? true;
    final dailyHoroscopeReminder =
        prefs.getBool(_keyDailyHoroscopeReminder) ?? true;
    final morningHour = prefs.getInt(_keyMorningHour) ?? 7;
    final morningMinute = prefs.getInt(_keyMorningMinute) ?? 0;
    final sabbathEveReminder = prefs.getBool(_keySabbathEveReminder) ?? true;
    final weeklyHoroscopeReminder =
        prefs.getBool(_keyWeeklyHoroscopeReminder) ?? true;

    return UserProfile(
      onboardingCompleted: onboardingCompleted,
      birthDate: birthDate,
      sign: sign,
      city: city,
      themeMode: themeMode,
      showLocalHolidays: showLocalHolidays,
      dailyHoroscopeReminder: dailyHoroscopeReminder,
      morningReminderHour: morningHour,
      morningReminderMinute: morningMinute,
      sabbathEveReminder: sabbathEveReminder,
      weeklyHoroscopeReminder: weeklyHoroscopeReminder,
      personalReminders: prefs.getBool('personalReminders') ?? true,
      birthdayGreeting: prefs.getBool('birthdayGreeting') ?? true,
      rainAlert: prefs.getBool('rainAlert') ?? true,
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rainAlert', profile.rainAlert);
    await prefs.setBool('birthdayGreeting', profile.birthdayGreeting);
    await prefs.setBool('personalReminders', profile.personalReminders);
    await prefs.setBool(_keyOnboardingCompleted, profile.onboardingCompleted);
    if (profile.birthDate != null) {
      await prefs.setString(
        _keyBirthDateIso,
        profile.birthDate!.toIso8601String(),
      );
    }
    await prefs.setString(_keySignId, profile.sign.id);
    await prefs.setString(_keyCityId, profile.city.id);
    await prefs.setString(_keyCityJson, jsonEncode(profile.city.toJson()));
    await prefs.setString(_keyThemeMode, profile.themeMode.id);
    await prefs.setBool(_keyIsDarkMode, profile.isDarkMode);
    await prefs.setBool(_keyShowLocalHolidays, profile.showLocalHolidays);
    await prefs.setBool(
      _keyDailyHoroscopeReminder,
      profile.dailyHoroscopeReminder,
    );
    await prefs.setInt(_keyMorningHour, profile.morningReminderHour);
    await prefs.setInt(_keyMorningMinute, profile.morningReminderMinute);
    await prefs.setBool(_keySabbathEveReminder, profile.sabbathEveReminder);
    await prefs.setBool(
      _keyWeeklyHoroscopeReminder,
      profile.weeklyHoroscopeReminder,
    );
  }
}
