import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/analytics_service.dart';
import 'package:shwe_yat/services/missing_dream_logger.dart';

void main() {
  group('AdService pacing rules & daily Yadaya persistence', () {
    test('enforces 3-min session warmup, >=6 switches, 5-min cooldown, max 4/day', () {
      final adService = AdService();
      final sessionStart = DateTime(2026, 12, 13, 10, 0);

      // Session < 3 minutes -> blocked even with 6 switches
      expect(
        adService.shouldShowInterstitialNow(
          switchCount: 6,
          lastShownAt: null,
          now: sessionStart.add(const Duration(minutes: 2)),
          sessionStartedAt: sessionStart,
        ),
        isFalse,
      );

      // Session >= 3 min, < 6 switches -> blocked
      expect(
        adService.shouldShowInterstitialNow(
          switchCount: 5,
          lastShownAt: null,
          now: sessionStart.add(const Duration(minutes: 3)),
          sessionStartedAt: sessionStart,
        ),
        isFalse,
      );

      // Session >= 3 min, >= 6 switches, first ad -> allowed
      final firstShow = sessionStart.add(const Duration(minutes: 3));
      expect(
        adService.shouldShowInterstitialNow(
          switchCount: 6,
          lastShownAt: null,
          now: firstShow,
          sessionStartedAt: sessionStart,
        ),
        isTrue,
      );

      // Cooldown < 5 min -> blocked
      expect(
        adService.shouldShowInterstitialNow(
          switchCount: 7,
          lastShownAt: firstShow,
          now: firstShow.add(const Duration(minutes: 4)),
          sessionStartedAt: sessionStart,
          dailyShownCount: 1,
        ),
        isFalse,
      );

      // Cooldown >= 5 min, dailyShownCount < 4 -> allowed
      expect(
        adService.shouldShowInterstitialNow(
          switchCount: 6,
          lastShownAt: firstShow,
          now: firstShow.add(const Duration(minutes: 5)),
          sessionStartedAt: sessionStart,
          dailyShownCount: 3,
        ),
        isTrue,
      );

      // Daily cap reached (4/day) -> blocked
      expect(
        adService.shouldShowInterstitialNow(
          switchCount: 10,
          lastShownAt: firstShow,
          now: firstShow.add(const Duration(minutes: 30)),
          sessionStartedAt: sessionStart,
          dailyShownCount: 4,
        ),
        isFalse,
      );
    });

    test('persists Yadaya unlock per yyyy-MM-dd and resets next day', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final adService = AdService();
      final day1 = DateTime(2026, 12, 13, 8, 0);
      final day2 = DateTime(2026, 12, 14, 8, 0);

      expect(await adService.isYadayaUnlockedToday(day1), isFalse);
      await adService.markYadayaUnlockedToday(day1);
      expect(await adService.isYadayaUnlockedToday(day1), isTrue);
      expect(await adService.isYadayaUnlockedToday(day2), isFalse);
    });
  });

  group('AnalyticsService & MissingDreamLogger integration', () {
    test('tracks key events and forwards zero-result dream queries', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final analytics = LocalAnalyticsService();
      final logger = MissingDreamLogger(analytics: analytics);

      await analytics.logHoroscopeViewed('mon');
      await analytics.logShareCardExported(signId: 'mon', method: 'png');
      await analytics.logYadayaUnlocked('mon');
      await analytics.logCityChanged(cityId: 'bkk', countryCode: 'TH');
      await logger.logQuery('အာကာသ');

      final counts = await analytics.getEventCounts();
      expect(counts['horoscope_viewed'], 1);
      expect(counts['share_card_exported'], 1);
      expect(counts['yadaya_unlocked'], 1);
      expect(counts['city_changed'], 1);
      expect(counts['dream_zero_result'], 1);
    });
  });
}
