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
  static const String _keyShowLocalHolidays = 'show_local_holidays';

  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final onboardingCompleted = prefs.getBool(_keyOnboardingCompleted) ?? false;
    final birthDateIso = prefs.getString(_keyBirthDateIso);
    final birthDate =
        birthDateIso != null ? DateTime.tryParse(birthDateIso) : null;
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

    final isDarkMode = prefs.getBool(_keyIsDarkMode) ?? false;
    final showLocalHolidays = prefs.getBool(_keyShowLocalHolidays) ?? true;

    return UserProfile(
      onboardingCompleted: onboardingCompleted,
      birthDate: birthDate,
      sign: sign,
      city: city,
      isDarkMode: isDarkMode,
      showLocalHolidays: showLocalHolidays,
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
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
    await prefs.setBool(_keyIsDarkMode, profile.isDarkMode);
    await prefs.setBool(_keyShowLocalHolidays, profile.showLocalHolidays);
  }
}
