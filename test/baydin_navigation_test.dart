import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/screens/chant_screen.dart';
import 'package:shwe_yat/screens/fortune_screen.dart';
import 'package:shwe_yat/screens/horoscope_screen.dart';
import 'package:shwe_yat/screens/number_screen.dart';
import 'package:shwe_yat/screens/wallpaper_screen.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/analytics_service.dart';
import 'package:shwe_yat/services/horoscope_service.dart';

// Keep real JSON and bypass the platform channel and decoding isolate in fake time.
class _ReadingsBundle extends CachingAssetBundle {
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
}

void main() {
  testWidgets(
    'compact Baydin hub navigates all four tools and returns cleanly',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final service = HoroscopeService();
      await service.load(
        rawJsonOverride: File('assets/data/horoscope_templates.json')
            .readAsStringSync(),
      );
      await service.history.load();
      final ads = AdService();
      addTearDown(ads.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => DefaultAssetBundle(
            bundle: _ReadingsBundle(),
            child: child!,
          ),
          home: Scaffold(
            body: HoroscopeScreen(
              profile: UserProfile(
                onboardingCompleted: true,
                sign: MyanmarSign.mon,
                birthDate: DateTime(2000, 1, 3),
                city: CityPreset.fromId('ygn'),
                showLocalHolidays: true,
              ),
              horoscopeService: service,
              adService: ads,
              analytics: LocalAnalyticsService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final (i, screen) in [
        FortuneScreen,
        NumberScreen,
        WallpaperScreen,
        ChantScreen,
      ].indexed) {
        final tile = find.byKey(ValueKey('baydin-$i'));
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
        expect(tester.takeException(), isNull);
        if (i == 0) {
          expect(find.text('ယနေ့ အခမဲ့ ကံတုတ်ဆွဲမယ်'), findsOneWidget,
            reason: tester.widgetList<Text>(find.byType(Text)).map((w)=>w.data).join(' / '));
          await tester.tap(find.text('ယနေ့ အခမဲ့ ကံတုတ်ဆွဲမယ်'));
          await tester.pumpAndSettle();
          expect(find.textContaining('နောက်တစ်ချောင်း'), findsOneWidget);
        }
        if (i == 1) {
          await tester.enterText(find.byType(TextField), '09 123');
          await tester.tap(find.text('စစ်ဆေးမယ်'));
          await tester.pumpAndSettle();
          expect(find.textContaining('ဂဏန်း 6'), findsOneWidget);
        }
        if (i == 3) {
          await tester.tap(find.textContaining('အခေါက်ရေ'));
          await tester.pumpAndSettle();
          expect(find.textContaining('•  1'), findsOneWidget);
          await tester.tap(find.byTooltip('ပြန်စမယ်'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('မဖျက်တော့ပါ'));
          await tester.pumpAndSettle();
          expect(find.textContaining('•  1'), findsOneWidget);
          await tester.tap(find.byTooltip('ပြန်စမယ်'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('ပြန်စမယ်'));
          await tester.pumpAndSettle();
          expect(find.textContaining('•  0'), findsOneWidget);
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HoroscopeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
