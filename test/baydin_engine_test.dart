import 'package:flutter_test/flutter_test.dart';
import 'package:shwe_yat/core/baydin/baydin_engine.dart';
import 'package:shwe_yat/core/baydin/mahabote_engine.dart';
import 'package:shwe_yat/models/user_profile.dart';

void main() {
  group('BaydinEngine planetary relationships', () {
    test('identifies all 4 Inner Friend pairs (အောင်-ပ၊ ကု-လား၊ ဆွေ-သား၊ တော်-ရင်း)', () {
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.sun, MyanmarSign.thu).relation,
        PlanetaryRelation.innerFriend,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.mon, MyanmarSign.wed).relation,
        PlanetaryRelation.innerFriend,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.tue, MyanmarSign.fri).relation,
        PlanetaryRelation.innerFriend,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.sat, MyanmarSign.rahu).relation,
        PlanetaryRelation.innerFriend,
      );
    });

    test('identifies all 4 Marriage/Harmony pairs (ဓမ္မာ-သောက-အင်းဝ-ရာဇာ)', () {
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.sat, MyanmarSign.thu).relation,
        PlanetaryRelation.harmonyPair,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.fri, MyanmarSign.mon).relation,
        PlanetaryRelation.harmonyPair,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.sun, MyanmarSign.wed).relation,
        PlanetaryRelation.harmonyPair,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.rahu, MyanmarSign.tue).relation,
        PlanetaryRelation.harmonyPair,
      );
    });

    test('identifies all 4 Inner Enemy pairs (ဦး-ညို၊ ခေ-မာ၊ သု-တ၊ ဝေ-ရာ)', () {
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.sun, MyanmarSign.tue).relation,
        PlanetaryRelation.innerEnemy,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.mon, MyanmarSign.thu).relation,
        PlanetaryRelation.innerEnemy,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.fri, MyanmarSign.sat).relation,
        PlanetaryRelation.innerEnemy,
      );
      expect(
        BaydinEngine.evaluatePair(MyanmarSign.wed, MyanmarSign.rahu).relation,
        PlanetaryRelation.innerEnemy,
      );
    });

    test('drives daily star rating (5/4/3) and tone from planetary relation', () {
      // Dec 17, 2026 is Thursday:
      // Sun + Thu = Inner Friend -> 5 stars, positive, မိတ်ဖက်နေ့
      final thuDate = DateTime(2026, 12, 17);
      final sunAlign = BaydinEngine.dailyAlignment(MyanmarSign.sun, thuDate);
      expect(sunAlign.starRating, 5);
      expect(sunAlign.toneKey, 'positive');
      expect(sunAlign.badgeMm, 'မိတ်ဖက်နေ့');

      // Sat + Thu = Harmony Pair (ဓမ္မာ) -> 5 stars, positive, သဟဇာတနေ့
      final satAlign = BaydinEngine.dailyAlignment(MyanmarSign.sat, thuDate);
      expect(satAlign.starRating, 5);
      expect(satAlign.toneKey, 'positive');
      expect(satAlign.badgeMm, 'သဟဇာတနေ့');

      // Mon + Thu = Inner Enemy (ခေ-မာ) -> 3 stars, cautious, သတိထားရန်နေ့
      final monAlign = BaydinEngine.dailyAlignment(MyanmarSign.mon, thuDate);
      expect(monAlign.starRating, 3);
      expect(monAlign.toneKey, 'cautious');
      expect(monAlign.badgeMm, 'သတိထားရန်နေ့');

      // Fri + Thu = Neutral -> 4 stars, balanced, သာမန်နေ့
      final friAlign = BaydinEngine.dailyAlignment(MyanmarSign.fri, thuDate);
      expect(friAlign.starRating, 4);
      expect(friAlign.toneKey, 'balanced');
      expect(friAlign.badgeMm, 'သာမန်နေ့');
    });
  });

  group('MahaboteEngine (+3 mod 7 traditional sequence)', () {
    test('maps all 7 houses in exact +3 mod 7 order and accounts for Thingyan', () {
      // Dec 13, 2026 -> ME 1388 -> 1388 % 7 = 2 (Monday)
      // Sequence: Binga=2, Marana=5, Ahtun=1, Thike=4, Yaza=0, Puti=3, Adipati=6
      // Dec 13, 2026 is Sunday (wd = 1) -> Ahtun (အထွန်း)
      final res = MahaboteEngine.calculate(DateTime(2026, 12, 13));
      expect(res.myanmarBirthYear, 1388);
      expect(res.remainder, 2);
      expect(res.houseToWeekday[MahaboteHouse.binga], 2);
      expect(res.houseToWeekday[MahaboteHouse.marana], 5);
      expect(res.houseToWeekday[MahaboteHouse.ahtun], 1);
      expect(res.houseToWeekday[MahaboteHouse.thike], 4);
      expect(res.houseToWeekday[MahaboteHouse.yaza], 0);
      expect(res.houseToWeekday[MahaboteHouse.puti], 3);
      expect(res.houseToWeekday[MahaboteHouse.adipati], 6);
      expect(res.userHouse, MahaboteHouse.ahtun);

      // Before Thingyan (e.g. Feb 10, 2026) is still ME 1387, not 1388!
      final preThingyan = MahaboteEngine.calculate(DateTime(2026, 2, 10));
      expect(preThingyan.myanmarBirthYear, 1387);
    });
  });
}
