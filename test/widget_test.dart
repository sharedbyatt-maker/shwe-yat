import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/app.dart';
import 'package:shwe_yat/widgets/brand_emblem.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/services/dream_service.dart';
import 'package:shwe_yat/services/horoscope_service.dart';

void main() {
  testWidgets('Onboarding renders and transitions to 4-tab MainShell',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final dreamService = DreamService();
    await dreamService.load(
      rawJsonOverride: File('assets/data/dreams.json').readAsStringSync(),
    );
    final horoscopeService = HoroscopeService();
    await horoscopeService.load(
      rawJsonOverride:
          File('assets/data/horoscope_templates.json').readAsStringSync(),
    );

    await tester.pumpWidget(
      ShweYatApp(
        enableNetworkOnBoot: false,
        dreamService: dreamService,
        horoscopeService: horoscopeService,
        initialProfile: UserProfile(
          onboardingCompleted: false,
          sign: MyanmarSign.mon,
          city: CityPreset.fromId('bkk'),
          themeMode: AppThemeMode.light,
          showLocalHolidays: true,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(BrandEmblem), findsOneWidget);
    expect(find.text('ရွှေရက် (Shwe Yat)'), findsOneWidget);
    expect(find.text('စတင်အသုံးပြုမည်'), findsOneWidget);

    await tester.tap(find.text('စတင်အသုံးပြုမည်'));
    await tester.pumpAndSettle();

    expect(find.byType(BrandEmblem), findsOneWidget);

    // 4-tab Bottom Navigation labels
    expect(find.text('ယနေ့'), findsOneWidget);
    expect(find.text('ပြက္ခဒိန်'), findsOneWidget);
    expect(find.text('ဟောစာတမ်း'), findsOneWidget);
    expect(find.text('အိမ်မက်'), findsOneWidget);
  });
}
