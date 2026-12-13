import 'package:flutter_test/flutter_test.dart';
import 'package:shwe_yat/core/myanmar_calendar/myanmar_calendar_engine.dart';
import 'package:shwe_yat/core/myanmar_calendar/myanmar_date.dart';

void main() {
  group('MyanmarCalendarEngine (Thandeikta / Yan Naing Aye)', () {
    test('accurately computes 2026 (ME 1388) key lunar dates', () {
      // 2nd Waso Full Moon 1388 ME (Big Watat year)
      final wasoFull = MyanmarCalendarEngine.fromGregorian(DateTime(2026, 7, 29));
      expect(wasoFull.myanmarYear, 1388);
      expect(wasoFull.isWatatYear, isTrue);
      expect(wasoFull.yearType, 2); // Big Watat
      expect(wasoFull.moonPhase, MyanmarMoonPhase.fullMoon);
      expect(wasoFull.isSabbath, isTrue);
      expect(wasoFull.fullLunarLabelMm, 'ဒုတိယဝါဆိုလပြည့်နေ့');

      // Thadingyut Full Moon 1388 ME
      final thadingyutFull =
          MyanmarCalendarEngine.fromGregorian(DateTime(2026, 10, 26));
      expect(thadingyutFull.myanmarYear, 1388);
      expect(thadingyutFull.moonPhase, MyanmarMoonPhase.fullMoon);
      expect(thadingyutFull.fullLunarLabelMm, 'သီတင်းကျွတ်လပြည့်နေ့');

      // Tazaungmon New Moon 1388 ME
      final dec9 = MyanmarCalendarEngine.fromGregorian(DateTime(2026, 12, 9));
      expect(dec9.myanmarYear, 1388);
      expect(dec9.moonPhase, MyanmarMoonPhase.newMoon);
      expect(dec9.isSabbath, isTrue);
      expect(dec9.fullLunarLabelMm, 'တန်ဆောင်မုန်းလကွယ်နေ့');

      // Dec 13, 2026
      final dec13 = MyanmarCalendarEngine.fromGregorian(DateTime(2026, 12, 13));
      expect(dec13.myanmarYear, 1388);
      expect(dec13.monthNameMm, 'နတ်တော်');
      expect(dec13.moonPhase, MyanmarMoonPhase.waxing);
      expect(dec13.fortnightDay, 4);
      expect(dec13.weekdayNameMm, 'တနင်္ဂနွေနေ့');
      expect(dec13.fullLunarLabelMm, 'နတ်တော်လဆန်း ၄ ရက်');

      // Nadaw Full Moon 1388 ME
      final dec24 = MyanmarCalendarEngine.fromGregorian(DateTime(2026, 12, 24));
      expect(dec24.myanmarYear, 1388);
      expect(dec24.moonPhase, MyanmarMoonPhase.fullMoon);
      expect(dec24.isSabbath, isTrue);
      expect(dec24.fullLunarLabelMm, 'နတ်တော်လပြည့်နေ့');
    });

    test('accurately returns Late Tagu (နှောင်းတန်ခူး) and Thingyan transitions', () {
      // 18 Mar 2026: Late Tagu (13) in ME 1387
      final mar18 = MyanmarCalendarEngine.fromGregorian(DateTime(2026, 3, 18));
      expect(mar18.myanmarYear, 1387);
      expect(mar18.monthIndex, 13);
      expect(mar18.monthNameMm, 'နှောင်းတန်ခူး');

      // 10 Apr 2026: Late Tagu (13) in ME 1387 (just before Thingyan)
      final apr10_2026 =
          MyanmarCalendarEngine.fromGregorian(DateTime(2026, 4, 10));
      expect(apr10_2026.myanmarYear, 1387);
      expect(apr10_2026.monthIndex, 13);
      expect(apr10_2026.monthNameMm, 'နှောင်းတန်ခူး');

      // 17 Apr 2026: Myanmar New Year transitions to ME 1388 (Kason / Tagu)
      final apr17_2026 =
          MyanmarCalendarEngine.fromGregorian(DateTime(2026, 4, 17));
      expect(apr17_2026.myanmarYear, 1388);
      expect(apr17_2026.monthIndex, lessThanOrEqualTo(2));

      // 10 Apr 2027: Late Tagu (13) in ME 1388
      final apr10_2027 =
          MyanmarCalendarEngine.fromGregorian(DateTime(2027, 4, 10));
      expect(apr10_2027.myanmarYear, 1388);
      expect(apr10_2027.monthIndex, 13);
      expect(apr10_2027.monthNameMm, 'နှောင်းတန်ခူး');

      // 17 Apr 2027: Myanmar New Year transitions to ME 1389 (common year)
      final apr17_2027 =
          MyanmarCalendarEngine.fromGregorian(DateTime(2027, 4, 17));
      expect(apr17_2027.myanmarYear, 1389);
      expect(apr17_2027.isWatatYear, isFalse);
    });

    test('computes Yatyaza and Pyathada deterministically', () {
      // Dec 16, 2026 is Wednesday in Nadaw (monthIndex 9 -> 9 % 4 = 1):
      // Yatyaza for m1 == 1 is Wed (4) & Fri (6).
      final dec16 = MyanmarCalendarEngine.fromGregorian(DateTime(2026, 12, 16));
      expect(dec16.weekday, 4); // Wednesday
      expect(dec16.isYatyaza, isTrue);
      expect(dec16.auspiciousDay, AuspiciousDay.yatyaza);

      // Dec 10, 2026 is Thursday in Nadaw (m1 == 1):
      // Pyathada wda = [1,3,3,0,2,1,2] -> Thu (5) has wda[5] == 1.
      final dec10 = MyanmarCalendarEngine.fromGregorian(DateTime(2026, 12, 10));
      expect(dec10.weekday, 5); // Thursday
      expect(dec10.isPyathada, isTrue);
    });

    test('finds next Sabbath day', () {
      final next = MyanmarCalendarEngine.nextSabbath(DateTime(2026, 12, 13));
      expect(next.gregorianDate, DateTime(2026, 12, 17));
      expect(next.fortnightDay, 8);
      expect(next.isSabbath, isTrue);
    });
  });
}
