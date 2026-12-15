import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/core/baydin/baydin_engine.dart';
import 'package:shwe_yat/core/baydin/companion.dart';
import 'package:shwe_yat/core/myanmar_calendar/myanmar_calendar_engine.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/models/weather_data.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/analytics_service.dart';
import 'package:shwe_yat/services/crash_monitor_service.dart';
import 'package:shwe_yat/services/notification_plan.dart';
import 'package:shwe_yat/services/reminders.dart';

void main() {
  final now = DateTime(2026, 12, 20, 6);
  final city = CityPreset.fromId('bkk');
  final profile = UserProfile(
    onboardingCompleted: true,
    sign: MyanmarSign.mon,
    city: city,
    showLocalHolidays: true,
    birthDate: DateTime(1998, 12, 20),
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'all occasions exclude clashes, passed dates and unfavorable lunar days',
    () {
      expect(Occasion.values.length, 8);
      for (final event in Occasion.values) {
        for (final sign in MyanmarSign.values) {
          final choices = auspiciousDays(sign, event, now, now);
          expect(choices, isNotEmpty);
          var last = 100;
          for (final d in choices) {
            expect(d.date.day, greaterThanOrEqualTo(20));
            expect(d.date.month, 12);
            expect(d.rank, lessThanOrEqualTo(last));
            last = d.rank;
            expect(d.reason, isNotEmpty);
            final lunar = MyanmarCalendarEngine.fromGregorian(d.date);
            expect(lunar.isPyathada || warameittu(lunar), isFalse);
            expect(
              BaydinEngine.evaluatePair(
                sign,
                MyanmarSign.fromBirthDate(d.date),
              ).relation,
              isNot(PlanetaryRelation.innerEnemy),
            );
          }
        }
      }
    },
  );
  test(
    'yearly readings are reproducible, varied and policy safe for all signs',
    () {
      final banned = RegExp(
        '2D|3D|လောင်းကစား|ထီပေါက်|သေချာပေါက်|အတိအကျ|၁၀၀%',
        caseSensitive: false,
      );
      for (final sign in MyanmarSign.values) {
        final rows = outlook(sign, 2027);
        expect(rows, outlook(sign, 2027));
        expect(rows, isNot(outlook(sign, 2028)));
        expect(rows.length, 12);
        expect(rows.map((e) => e.focus).toSet(), hasLength(12));
        expect(rows.map((e) => e.work).toSet(), hasLength(12));
        for (final r in rows) {
          expect(r.score, inInclusiveRange(60, 98));
          expect(banned.hasMatch(r.toString()), isFalse);
        }
        for (final other in MyanmarSign.values) {
          final r = BaydinEngine.checkCompatibility(sign, other);
          expect(r.sections.length, 5);
          expect(
            r.percent,
            BaydinEngine.checkCompatibility(other, sign).percent,
          );
          expect(r.percent, inInclusiveRange(0, 98));
          expect(banned.hasMatch(r.sections.toString()), isFalse);
        }
      }
    },
  );
  test('reminders survive restart, merge edits by id and reject invalid restore atomically', () async {
    final store = ReminderStore();
    await store.put(Reminder('1', 'note', now));
    expect(store.count(now), 1);
    await store.put(Reminder('1', 'edited', now, lead: 7));
    final copy = ReminderStore();
    await copy.load();
    expect(copy.items.single.title, 'edited');
    final json = copy.backup();
    await copy.remove('1');
    expect(copy.items, isEmpty);
    await copy.restore(json);
    expect(copy.items.single.lead, 7);
    expect(
      () => copy.restore(json.replaceFirst('2026-12-20', '2026-02-31')),
      throwsFormatException,
    );
    expect(copy.backup(), json);
  });
  test('calendar recurrence keeps original month anchor, leap day and lunar phases', () {
    final month = Reminder(
      '1',
      'x',
      DateTime(2024, 1, 31),
      repeat: RepeatRule.monthly,
    );
    expect(month.next(DateTime(2024, 2)), DateTime(2024, 2, 29));
    expect(month.next(DateTime(2024, 3)), DateTime(2024, 3, 31));
    final year = Reminder(
      '2',
      'x',
      DateTime(2024, 2, 29),
      repeat: RepeatRule.yearly,
    );
    expect(year.next(DateTime(2025)), DateTime(2025, 2, 28));
    final lunar = Reminder('3', 'x', now, repeat: RepeatRule.lunar);
    final days = [
      for (int i = 0; i < 60; i++)
        if (lunar.occurs(civil(now, i)))
          MyanmarCalendarEngine.fromGregorian(civil(now, i)),
    ];
    expect(days.any((d) => d.isFullMoon), isTrue);
    expect(days.any((d) => d.isNewMoon), isTrue);
  });
  test('smart briefing merges Sunday, birthday and rain alongside private lead alerts', () {
    final weather = WeatherReport(
      cityId: city.id,
      currentTemp: 29,
      weatherCode: 61,
      fetchedAt: now,
      daily: [
        DailyForecast(
          date: now,
          weatherCode: 61,
          tempMax: 30,
          tempMin: 20,
          rainChance: 70,
        ),
      ],
    );
    final notes = [
      for (final n in Reminder.leads)
        Reminder('$n', 'private', civil(now, n), lead: n),
    ];
    final plan = planAlerts(
      profile,
      now,
      notes,
      WeatherReport.fromJson(jsonDecode(jsonEncode(weather.toJson()))),
      horizon: 1,
    );
    expect(plan, hasLength(2));
    expect(plan.first.at.hour, 8);
    expect(plan.first.message, isNot(contains('private')));
    expect(plan.last.message, contains('မွေးနေ့'));
    expect(plan.last.message, contains('မိုးရွာ'));
    expect(plan.last.payload, 'weekly_horoscope');
    expect(
      planAlerts(
        profile.copyWith(
          personalReminders: false,
          weeklyHoroscopeReminder: false,
          sabbathEveReminder: false,
          birthdayGreeting: false,
          rainAlert: false,
        ),
        now,
        notes,
        weather,
      ),
      isEmpty,
    );
  });
  test('allowlist discards arbitrary input, no ad events before consent, crash reports are bounded', () async {
    const secret = 'private-09-12345';
    final metrics = LocalAnalyticsService();
    await metrics.logEvent(secret);
    await Future.wait([
      for (int i = 0; i < 4; i++) metrics.logEvent('session', {'note': secret}),
    ]);
    await metrics.visit(now);
    await metrics.visit(now);
    await metrics.visit(civil(now, 1));
    final ad = AdService();
    addTearDown(ad.dispose);
    expect(await ad.reward(), RewardedAdOutcome.unavailable);
    expect(await metrics.getEventCounts(), {
      'session': 4,
      'active_days': 2,
      'return_days': 1,
    });
    final monitor = CrashMonitorService();
    for (int i = 0; i < 32; i++) {
      await monitor.record(ErrorOrigin.platform, FormatException(secret));
    }
    expect(await monitor.read(), hasLength(30));
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      expect(prefs.get(key).toString(), isNot(contains(secret)));
    }
    await monitor.clear();
    await LocalAnalyticsService.clear();
    expect(await monitor.read(), isEmpty);
    expect(await metrics.getEventCounts(), isEmpty);
  });
}
