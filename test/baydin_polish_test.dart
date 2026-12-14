import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/baydin_store.dart';
import 'package:shwe_yat/services/reading_exports.dart';
import 'package:shwe_yat/services/reading_history.dart';
import 'package:shwe_yat/screens/wallpaper_screen.dart';
import 'package:shwe_yat/theme/app_theme.dart';
import 'package:shwe_yat/widgets/baydin/destiny_card.dart';

void main() {
  test('reader restores bounded settings and rejects a missing chant', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = BaydinStore(prefs);
    expect(store.textSize, 19);
    await store.resize(25);
    await store.selectChant(7);
    expect(BaydinStore(prefs).lastChant(12), 7);
    expect(BaydinStore(prefs).textSize, 25);
    expect(store.lastChant(5), 0);
    await store.resize(99);
    expect(store.textSize, 33);
    await store.resize(-1);
    expect(store.textSize, 15);
  });

  test('clear only removes generated PNGs in the share cache', () async {
    final root = await Directory.systemTemp.createTemp('shwe_test_');
    addTearDown(() => root.delete(recursive: true));
    for (final name in [
      'shwe_yat_123456789.png',
      'shwe_yat_compat_sat_sun.png',
      'shwe_yat_rahu_20261213.png',
      'shwe_yat_emblem.png',
      'other.png',
    ]) {
      await File('${root.path}/$name').create();
    }
    await ReadingExports.clear(directory: root);
    expect(root.listSync().map((e) => e.uri.pathSegments.last),
        unorderedEquals(['shwe_yat_emblem.png', 'other.png']));
  });

  testWidgets('narrow dark summary expands and resets on profile change', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show(bool afternoon) async {
      final profile = ReadingProfile('A', DateTime(2000, 1, 5), afternoon: afternoon);
      await tester.pumpWidget(MaterialApp(
        theme: ShweYatTheme.dark(),
        home: Scaffold(body: SingleChildScrollView(
          child: DestinyCard(profile.destiny, key: ValueKey(profile.sign)),
        )),
      ));
      await tester.pumpAndSettle();
    }

    await show(false);
    expect(find.text('ဗုဒ္ဓဟူး'), findsOneWidget);
    await tester.tap(find.text('အသေးစိတ်'));
    await tester.pumpAndSettle();
    expect(find.text('အကျဉ်းချုပ်'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await show(true);
    expect(find.text('ရာဟု'), findsOneWidget);
    expect(find.text('အသေးစိတ်'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all eight wallpaper previews render at 360 by 640 before scaling', (tester) async {
    final ads = AdService();
    addTearDown(ads.dispose);
    for (final sign in MyanmarSign.values) {
      await tester.pumpWidget(MaterialApp(
        theme: ShweYatTheme.light(),
        home: WallpaperScreen(sign, ads, key: ValueKey(sign)),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('${sign.nameMm} •'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is SizedBox &&
          w.width == 360 && w.height == 640), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
