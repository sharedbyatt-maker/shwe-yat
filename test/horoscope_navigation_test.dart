import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/app.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/screens/main_shell.dart';
import 'package:shwe_yat/services/dream_service.dart';
import 'package:shwe_yat/services/horoscope_service.dart';
import 'package:shwe_yat/services/reading_history.dart';
import 'package:shwe_yat/widgets/baydin/mahabote_view.dart';
import 'package:shwe_yat/widgets/baydin/weekly_view.dart';

void main() {
  testWidgets('only visits count, switch readings and clear through app', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = HoroscopeService();
    final history = service.history;
    await service.load(
      rawJsonOverride: File('assets/data/horoscope_templates.json')
          .readAsStringSync(),
    );
    final dreams = DreamService();
    await dreams.load(
      rawJsonOverride: File('assets/data/dreams.json').readAsStringSync(),
    );
    await history.load();
    final mother = ReadingProfile('အမေ', DateTime(1970, 1, 1));
    await history.add(mother);
    final owner = UserProfile(
      onboardingCompleted: true,
      sign: MyanmarSign.mon,
      birthDate: DateTime(2000, 1, 3),
      city: CityPreset.fromId('ygn'),
      showLocalHolidays: true,
    );
    // Allow startup futures and finite transitions to finish without
    // depending on unrelated continuous animations in the shell.
    Future<void> render() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
    }

    var clearedExports = false;
    await tester.pumpWidget(
      ShweYatApp(
        initialProfile: owner,
        clearReadingExports: () async { clearedExports = true; },
        enableNetworkOnBoot: false,
        dreamService: dreams,
        horoscopeService: service,
      ),
    );
    await render();
    expect(history.count, 0);
    Future<void> tap(String text) async {
      await tester.tap(find.text(text).first);
      await render();
    }

    await tap('ဟောစာတမ်း');
    expect(history.count, 1);
    await tap('အမေ');
    final today = service.getDailyHoroscope(mother.sign, DateTime.now());
    expect(find.text(today.summary), findsOneWidget);
    expect(find.text(today.quote), findsOneWidget);
    await tap('တစ်ပတ်စာ');
    expect(
      tester.widget<WeeklyView>(find.byType(WeeklyView)).viewedSign,
      mother.sign,
    );
    await tap('မဟာဘုတ်');
    DateTime? selectedBirth() => tester
        .widget<MahaboteView>(find.byType(MahaboteView))
        .profile
        .birthDate;
    expect(selectedBirth(), mother.birthDate);
    await tap('ကိုယ်တိုင်');
    expect(selectedBirth(), owner.birthDate);
    expect(history.count, 1);

    final shell = tester.widget<MainShell>(find.byType(MainShell));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('fortune_v1_self', ['2026-12-14', '3']);
    await prefs.setBool('chant_star_1', true);
    await prefs.setInt('chant_count_1', 3);
    await prefs.setInt('chant_last', 1);
    await prefs.setInt('chant_size', 23);
    await prefs.setInt('ads_last_open', 10);
    shell.adService.pacing.actions = 4;
    await shell.onClearLocalData();
    expect(clearedExports, isTrue);
    expect(shell.adService.pacing.actions, 0);
    for (final key in [
      "fortune_v1_self",
      "chant_star_1",
      "chant_count_1",
      "chant_last",
      "chant_size",
      "ads_last_open",
    ]) {
      expect(prefs.containsKey(key), false);
    }
    await render();
    expect(history.people, isEmpty);
    expect(history.count, 0);
    expect(find.byType(MainShell), findsNothing);
    final restored = ReadingHistory();
    await restored.load();
    expect(restored.people, isEmpty);
    expect(restored.count, 0);
  });
}
