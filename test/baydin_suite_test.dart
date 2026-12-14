import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/core/baydin/destiny.dart';
import 'package:shwe_yat/core/baydin/mahabote_engine.dart';
import 'package:shwe_yat/core/baydin/numerology.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/services/reading_history.dart';
import 'package:shwe_yat/services/baydin_store.dart';
import 'package:shwe_yat/core/myanmar_calendar/myanmar_date.dart';

void main() {
  Destiny birth(int y, int m, int d) =>
      ReadingProfile('A', DateTime(y, m, d)).destiny;
  test('Chinese civil dates on either side of lunar new year', () {
    expect(Destiny.newYears, hasLength(116));
    for (final (year, month, day) in [
      (1930, 1, 30),
      (1954, 2, 3),
      (2023, 1, 22),
      (2024, 2, 10),
      (2027, 2, 6),
      (2030, 2, 3),
      (2035, 2, 8),
    ]) {
      expect(birth(year, month, day - 1).lunarYear, year - 1);
      expect(birth(year, month, day).lunarYear, year);
    }
    expect(birth(2024, 2, 9).animal.$1, 'ယုန်');
    expect(birth(2024, 2, 9).element, 'ရေ');
    expect(birth(2024, 2, 10).animal.$1, 'နဂါး');
    expect(birth(2024, 2, 10).element, 'သစ်');
  });
  test('seven-house calculation, Rahu and Western date cutoffs', () {
    final date = DateTime(2000, 1, 5);
    final pm = ReadingProfile('A', date, afternoon: true).destiny;
    expect(pm.sign, MyanmarSign.rahu);
    expect(birth(2000, 1, 5).sign, MyanmarSign.wed);
    expect(pm.mahabote.userHouse, MahaboteEngine.calculate(date).userHouse);
    expect(birth(1990, 3, 20).western.$1, 'မိန်');
    expect(birth(1990, 3, 21).western.$1, 'မိဿ');
    expect(birth(1990, 12, 22).western, birth(1991, 1, 19).western);
    expect(birth(1990, 12, 31).lifePath, 8);
    expect(birth(2000, 2, 29).lifePath, 6);
  });

  test(
    'numbers include prefixes, local scripts and plates, skip punctuation',
    () {
      NumberReading? read(String s) => NumberReading.parse(s, MyanmarSign.sun);
      for (final (input, n) in [
        ('၀၉ ၁၂၃', 6),
        ('+66 81-23', 8),
        ('+65 12', 5),
        ('+60 12', 9),
        ('1A-1234', 2),
        ('YGN 9N/5678', 8),
        ('กข ๑๒๓๔', 1),
        ('กข 1234', 1),
      ]) {
        expect(read(input)?.root, n, reason: input);
      }
      expect(read('ABC'), isNull);
      expect(read('000'), isNull);
      expect(read('5')!.harmony, 'အတွင်းမိတ်');
      expect(read('4')!.harmony, 'သဟဇာတ');
      expect(read('3')!.harmony, 'သတိပြုရန်');
      expect(read('9')!.harmony, 'သာမန်');
      for (final sign in MyanmarSign.values) {
        for (int i = 1; i < 100; i++) {
          expect(
            NumberReading.parse('$i', sign)!.score,
            inInclusiveRange(60, 98),
          );
        }
      }
    },
  );

  List<Entry> rows(String file) {
    final raw = File('assets/data/$file.json').readAsStringSync();
    expect(
      RegExp(
        '2D|3D|၂ဒီ|၃ဒီ|ထီထိုး|ထီပေါက်|ထီဂဏန်း|လောင်းကစား|အတိအကျ|သေချာပေါက်|ဧကန်မုချ|၁၀၀%|100%|lottery|gambling',
        caseSensitive: false,
      ).hasMatch(raw),
      false,
    );
    return (jsonDecode(raw) as List).cast<Entry>();
  }

  test('60 unique complete sticks in order', () {
    final sticks = rows('fortune_sticks');
    expect(sticks, hasLength(60));
    for (final (i, s) in sticks.indexed) {
      expect(s['id'], i + 1);
      expect(s['number_mm'], MyanmarDate.toMyanmarDigits(i + 1));
      expect([
        'အထူးကောင်း',
        'ကောင်း',
        'သာမန်',
        'သတိပြုရန်',
      ], contains(s['grade']));
    }
    for (final k in [
      'title',
      'verse',
      'summary',
      'work',
      'love',
      'money',
      'advice',
    ]) {
      final entries = sticks.map((e) => (e[k] as String).trim()).toSet();
      expect(entries, hasLength(60));
      expect(entries, isNot(contains('')));
    }
  });
  test('12 distinct chants with meanings', () {
    final chants = rows('daily_chants');
    expect(chants, hasLength(12));
    for (final key in [
      'title',
      'category',
      'benefit',
      'pali_or_text',
      'meaning_mm',
    ]) {
      final values = chants.map((e) => (e[key] as String).trim()).toSet();
      expect(values, isNot(contains('')));
      if (key != 'category') expect(values, hasLength(12));
    }
  });
  test(
    'per-profile draw persists, extra requires a reward and resets at midnight',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = BaydinStore(prefs);
      final now = DateTime(2026, 12, 31, 23, 59);
      final first = await store.draw('a', now);
      expect(first, isNotNull);
      expect(await BaydinStore(prefs).draw('a', now), isNull);
      expect(await store.draw('b', now), isNotNull);
      expect(await store.draw('a', now, rewarded: true), isNot(first));
      expect(await store.draw('a', DateTime(2027)), isNotNull);
      await store.toggle(4);
      await store.countTap(4);
      expect(BaydinStore(prefs).bookmarked(4), true);
      expect(BaydinStore(prefs).count(4), 1);
      await store.countTap(4, reset: true);
      expect(store.count(4), 0);
    },
  );
}
