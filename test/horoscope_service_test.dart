import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/services/horoscope_service.dart';

void main() {
  late String rawJson;
  late HoroscopeService service;

  setUpAll(() async {
    rawJson = File('assets/data/horoscope_templates.json').readAsStringSync();
    service = HoroscopeService();
    await service.load(rawJsonOverride: rawJson);
  });

  test('Sunday evening opens the new ISO week across the year boundary', () {
    final before = HoroscopeService.weeklyReference(DateTime(2023, 12, 31, 18, 59));
    final after = HoroscopeService.weeklyReference(DateTime(2023, 12, 31, 19));
    expect(service.getWeeklyHoroscope(MyanmarSign.sun, before).weekEnd,
        DateTime(2023, 12, 31));
    final weekly = service.getWeeklyHoroscope(MyanmarSign.sun, after);
    expect(weekly.weekStart, DateTime(2024, 1, 1));
    expect(weekly.weekEnd, DateTime(2024, 1, 7));
    expect(weekly.isoYearWeek, '2024W01');
    expect(HoroscopeService.isoYearWeek(DateTime(2021, 1, 1)), '2020W53');
  });

  test('weekly texts rotate across the year without early repeats', () {
    for (final sign in MyanmarSign.values) {
      final sets = <List<String>>[];
      for (var i = 0; i < 53; i++) {
        final monday = DateTime(2026, 12, 28 + 7 * i);
        final week = service.getWeeklyHoroscope(sign, monday);
        expect(week.weekStart, monday);
        expect(week.weekEnd, DateTime(2026, 12, 28 + 7 * i + 6));
        sets.add([
          week.overviewMm,
          week.careerFocusMm,
          week.relationshipFocusMm,
          week.wellbeingFocusMm,
        ]);
      }
      expect(sets.map((s) => s.join('|')).toSet(), hasLength(53));
      for (final (column, size) in [12, 10, 10, 9].indexed) {
        for (var i = 0; i + size <= sets.length; i++) {
          final window = sets.getRange(i, i + size).map((s) => s[column]);
          expect(window.toSet(), hasLength(size));
        }
      }
    }
  });

  test('quotes and tips change order without short repeats', () {
    for (final sign in MyanmarSign.values) {
      final quotes = <String, int>{};
      final tips = <String, int>{};
      for (int i = 0; i < 365; i++) {
        final h = service.getDailyHoroscope(sign, DateTime(2027, 1, i + 1));
        expect(i - (quotes[h.quote] ?? -100), greaterThanOrEqualTo(38));
        expect(i - (tips[h.avoidTip] ?? -100), greaterThanOrEqualTo(29));
        quotes[h.quote] = i;
        tips[h.avoidTip] = i;
      }
      expect(quotes.length, 41);
      expect(tips.length, 32);
    }
  });

  group('Horoscope content & policy guardrails', () {
    test('six tone pools have 480+ globally distinct entries and unique extras', () {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final pools = decoded['pools'] as Map<String, dynamic>;
      final seen = <String>{};
      for (final key in ['summary', 'work', 'money', 'health', 'love', 'yadaya']) {
        final group = pools[key] as Map<String, dynamic>;
        var count = 0;
        for (final tone in ['positive', 'balanced', 'cautious']) {
          final items = (group[tone] as List).cast<String>();
          expect(items, isNotEmpty);
          for (final line in items) {
            expect(line.trim(), isNotEmpty);
            expect(seen.add(line.trim()), isTrue, reason: line);
            count++;
          }
        }
        expect(count, greaterThanOrEqualTo(80));
      }
      expect(seen.length, greaterThanOrEqualTo(480));
      for (final key in ['avoid_tips', 'daily_quotes']) {
        final pool = (decoded[key] as List).cast<String>();
        expect(pool.length, greaterThanOrEqualTo(key == 'avoid_tips' ? 30 : 40));
        for (final line in pool) {
          expect(line.trim(), isNotEmpty);
          expect(seen.add(line.trim()), isTrue);
        }
      }
    });

    test('365 distinct readings for each sign with stable aligned scores', () {
      for (final sign in MyanmarSign.values) {
        final seen = <String>{};
        for (var day = 1; day <= 365; day++) {
          final date = DateTime(2027, 1, day);
          final h = service.getDailyHoroscope(sign, date);
          final other = service.getDailyHoroscope(sign, date);
          expect(h.scores, other.scores);
          expect(h.scores.length, 4);
          final (low, high) = switch (h.starRating) {
            5 => (83, 98),
            4 => (72, 82),
            _ => (60, 71),
          };
          expect(h.scores.values, everyElement(inInclusiveRange(low, high)));
          expect(h.quote, other.quote);
          expect(h.avoidTip, other.avoidTip);
          expect(h.luckyTime, other.luckyTime);
          expect(seen.add([h.summary, h.work, h.money, h.health, h.love, h.yadaya]
              .join('|')), isTrue, reason: '$sign $date');
        }
      }
    });

    test('contains zero forbidden lottery/gambling or guarantee terms', () {
      const forbidden = <String>[
        '2D',
        '3D',
        'ထီထိုး',
        'ထီပေါက်',
        'ထီဂဏန်း',
        'လောင်းကစား',
        'သေချာပေါက်',
        'အတိအကျ',
        'ဧကန်မုချ',
      ];
      for (final word in forbidden) {
        expect(rawJson.contains(word), isFalse,
            reason: 'Forbidden policy term "$word" found in templates');
      }
    });
  });

  group('HoroscopeService deterministic FNV-1a engine', () {
    test('returns identical output for the same sign and date', () {
      final date = DateTime(2026, 12, 13);
      final first = service.getDailyHoroscope(MyanmarSign.mon, date);
      final second = service.getDailyHoroscope(MyanmarSign.mon, date);

      expect(first.summary, second.summary);
      expect(first.work, second.work);
      expect(first.money, second.money);
      expect(first.health, second.health);
      expect(first.love, second.love);
      expect(first.yadaya, second.yadaya);
      expect(first.starRating, second.starRating);
      expect(first.luckyColorNameMm, second.luckyColorNameMm);
      expect(first.luckyDirectionMm, second.luckyDirectionMm);
    });

    test('produces star ratings in 3..5 and fresh combinations across days', () {
      final summaries = <String>{};
      for (var d = 1; d <= 14; d++) {
        final h = service.getDailyHoroscope(
          MyanmarSign.sun,
          DateTime(2026, 12, d),
        );
        expect(h.starRating, inInclusiveRange(3, 5));
        expect(h.summary, isNotEmpty);
        expect(h.yadaya, isNotEmpty);
        summaries.add(h.summary);
      }
      expect(summaries.length, greaterThan(5));
    });
  });
}
