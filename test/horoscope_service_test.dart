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

  group('Horoscope content & policy guardrails', () {
    test('has at least 30 variations in every category pool', () {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final pools = decoded['pools'] as Map<String, dynamic>;

      for (final key in ['summary', 'work', 'money', 'health', 'love', 'yadaya']) {
        final list = pools[key] as List<dynamic>;
        expect(list.length, greaterThanOrEqualTo(30),
            reason: 'Pool "$key" should have >= 30 variations');
        expect(list.toSet().length, list.length,
            reason: 'Pool "$key" should not have duplicates');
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
