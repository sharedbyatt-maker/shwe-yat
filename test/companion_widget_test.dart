import 'package:shwe_yat/services/holiday_service.dart';

import 'dart:io';

import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:shwe_yat/screens/settings_screen.dart';
import 'package:shwe_yat/screens/diagnostics_screen.dart';
import 'package:shwe_yat/services/reading_history.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/app.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/screens/main_shell.dart';
import 'package:shwe_yat/screens/reminder_screen.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/analytics_service.dart';
import 'package:shwe_yat/services/crash_monitor_service.dart';
import 'package:shwe_yat/services/dream_service.dart';
import 'package:shwe_yat/services/horoscope_service.dart';
import 'package:shwe_yat/services/reminders.dart';
import 'package:shwe_yat/widgets/baydin/companion_view.dart';
import 'package:shwe_yat/widgets/baydin/compatibility_view.dart';
import 'package:shwe_yat/theme/app_theme.dart';

class _Ads extends AdService {
  RewardedAdOutcome outcome = RewardedAdOutcome.dismissedBeforeReward;
  @override
  Future<RewardedAdOutcome> reward() async => outcome;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Noto Sans Myanmar')
          ..addFont(rootBundle.load('assets/fonts/NotoSansMyanmar-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/NotoSansMyanmar-Bold.ttf')))
        .load();
  });
  for (final dark in [false, true]) {
    final profile = UserProfile(
      onboardingCompleted: true,
      sign: MyanmarSign.rahu,
      city: CityPreset.fromId('bkk'),
      showLocalHolidays: true,
      themeMode: dark ? AppThemeMode.dark : AppThemeMode.light,
    );
    testWidgets('360 dashboard, reminders, calendar and clear (dark $dark)', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await t.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final service = HoroscopeService();
      await service.load(
        rawJsonOverride: File('assets/data/horoscope_templates.json')
            .readAsStringSync(),
      );
      final holidays = HolidayService();
      await t.runAsync(holidays.load);
      final dreams = DreamService();
      await dreams.load(
        rawJsonOverride: File('assets/data/dreams.json').readAsStringSync(),
      );
      await t.pumpWidget(
        ShweYatApp(
          initialProfile: profile,
          holidayService: holidays,
          enableNetworkOnBoot: false,
          dreamService: dreams,
          horoscopeService: service,
          clearReadingExports: () async {},
        ),
      );
      Future<void> settle() async {
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));
        await t.pump(const Duration(milliseconds: 600));
        expect(t.takeException(), isNull);
      }

      await settle();
      await t.tap(find.byTooltip('ဆက်တင်များ'));
      await settle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Diagnostics'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await settle();
      await t.ensureVisible(find.text('Diagnostics'));
      await settle();
      await t.tap(find.text('Diagnostics'));
      await settle();
      expect(find.byType(DiagnosticsScreen), findsOneWidget);
      await t.pageBack();
      await settle();
      await t.pageBack();
      await settle();
      final mother = ReadingProfile('အမေ', DateTime(1970, 1, 1));
      await service.history.add(mother);
      await t.tap(find.text('ဟောစာတမ်း').last);
      await settle();
      await t.tap(find.text('အမေ').first);
      await settle();
      await t.tap(find.text('ယနေ့').last);
      await settle();
      expect(find.text('အမေ'), findsOneWidget);
      final badge = find.text('ယနေ့ သတိပေးချက်များ');
      await t.ensureVisible(badge);
      await settle();
      await t.tap(badge);
      await settle();
      expect(find.byType(ReminderScreen), findsOneWidget);
      await t.tap(find.textContaining('အတွက် ထည့်မယ်'));
      await settle();
      await t.enterText(find.byType(TextField), 'private');
      await t.ensureVisible(find.text('သိမ်းမယ်'));
      await settle();
      await t.tap(find.text('သိမ်းမယ်'));
      await settle();
      expect(find.text('private'), findsOneWidget);
      await t.pageBack();
      await settle();
      await t.tap(find.text('ပြက္ခဒိန်').last);
      await settle();
      final shell = t.widget<MainShell>(find.byType(MainShell));
      final state = ReminderScope.of(t.element(find.byType(MainShell)))!;
      expect(state.items, hasLength(1));
      await CrashMonitorService().record(
        ErrorOrigin.framework,
        StateError('private'),
      );
      await shell.onClearLocalData();
      await settle();
      expect(state.items, isEmpty);
      expect(await CrashMonitorService().read(), isEmpty);
      expect(await LocalAnalyticsService().getEventCounts(), isEmpty);
      expect(
        (await SharedPreferences.getInstance()).containsKey(ReminderStore.key),
        isFalse,
      );
    });
    testWidgets('360 Baydin pro and free couple share (dark $dark)', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final prefs = await SharedPreferences.getInstance();
      final ads = _Ads();
      addTearDown(ads.dispose);
      Future<void> mount(Widget body) async {
        await t.pumpWidget(
          MaterialApp(
            theme: dark ? ShweYatTheme.dark() : ShweYatTheme.light(),
            home: body,
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      await mount(
        CompanionView(
          profile.sign,
          'a',
          ads,
          prefs,
          yearly: false,
          key: const ValueKey(1),
        ),
      );
      await mount(
        CompanionView(
          profile.sign,
          'a',
          ads,
          prefs,
          yearly: true,
          key: const ValueKey(2),
        ),
      );
      final button = find.textContaining('ကြော်ငြာကြည့်ပြီး');
      await t.scrollUntilVisible(button, 250);
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(prefs.containsKey('annual_a'), isFalse);
      ads.outcome = RewardedAdOutcome.unlocked;
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
      expect(prefs.containsKey('annual_a'), isTrue);
      expect(prefs.containsKey('annual_b'), isFalse);
      await mount(
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: CompatibilityView(
              profile: profile,
              ads: ads,
              analytics: LocalAnalyticsService(),
            ),
          ),
        ),
      );
      await t.tap(find.text('စစ်ဆေးမယ်'));
      await t.pumpAndSettle();
      expect(find.text('အိမ်ထောင်ရေးအမြင်'), findsOneWidget);
      final share = find.textContaining('Share Card ထုတ်မည်');
      await t.ensureVisible(share);
      await t.tap(share);
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
