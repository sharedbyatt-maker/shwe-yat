import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/app.dart';
import 'package:shwe_yat/models/user_profile.dart';

void main() {
  testWidgets('Onboarding renders and transitions to 4-tab MainShell',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(
      ShweYatApp(
        enableNetworkOnBoot: false,
        initialProfile: UserProfile(
          onboardingCompleted: false,
          sign: MyanmarSign.mon,
          city: CityPreset.fromId('bkk'),
          isDarkMode: false,
          showLocalHolidays: true,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('ရွှေရက် (Shwe Yat)'), findsOneWidget);
    expect(find.text('စတင်အသုံးပြုမည်'), findsOneWidget);

    await tester.tap(find.text('စတင်အသုံးပြုမည်'));
    await tester.pumpAndSettle();

    // 4-tab Bottom Navigation labels
    expect(find.text('ယနေ့'), findsOneWidget);
    expect(find.text('ပြက္ခဒိန်'), findsOneWidget);
    expect(find.text('ဟောစာတမ်း'), findsOneWidget);
    expect(find.text('အိမ်မက်'), findsOneWidget);
  });
}
