import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/services/preferences_service.dart';

void main() {
  final service = PreferencesService();

  void expectEnabled(UserProfile profile) {
    expect(profile.dailyHoroscopeReminder, isTrue);
    expect(profile.sabbathEveReminder, isTrue);
    expect(profile.weeklyHoroscopeReminder, isTrue);
  }

  test('fresh install, onboarding and reset default to all reminders on', () async {
    SharedPreferences.setMockInitialValues({});
    expectEnabled(UserProfile(
      onboardingCompleted: false,
      sign: MyanmarSign.mon,
      city: CityPreset.presets.first,
      showLocalHolidays: true,
    ));
    final profile = await service.loadProfile();
    expectEnabled(profile);
    await service.saveProfile(profile.copyWith(onboardingCompleted: true));
    expectEnabled(await service.loadProfile());
  });

  test('persisted opt-outs survive reload until local data is cleared', () async {
    SharedPreferences.setMockInitialValues({'daily_horoscope_reminder': false});
    final profile = await service.loadProfile();
    expect(profile.dailyHoroscopeReminder, isFalse);
    expect(profile.weeklyHoroscopeReminder, isTrue);
    await service.saveProfile(profile.copyWith(
      sabbathEveReminder: false,
      weeklyHoroscopeReminder: false,
    ));
    final saved = await service.loadProfile();
    expect(saved.dailyHoroscopeReminder, isFalse);
    expect(saved.sabbathEveReminder, isFalse);
    expect(saved.weeklyHoroscopeReminder, isFalse);
    await (await SharedPreferences.getInstance()).clear();
    expectEnabled(await service.loadProfile());
  });
}
