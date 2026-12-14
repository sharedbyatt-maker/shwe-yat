import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/analytics_service.dart';
import 'package:shwe_yat/services/missing_dream_logger.dart';

void main() {
  group('AdService pacing rules & daily Yadaya persistence', () {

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
