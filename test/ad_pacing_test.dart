import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/services/ad_pacing.dart';

void main() {
  final start = DateTime(2026, 12, 1);
  DateTime at(int seconds) => start.add(Duration(seconds: seconds));
  late SharedPreferences prefs;
  late AdPacing policy;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final initial = AdPacing(start);
    await initial.begin(prefs);
    initial.actions = 8;
    expect(initial.canInterrupt(at(600)), false);
    expect(initial.canOpen(at(600), start), false);
    policy = AdPacing(start);
    await policy.begin(prefs);
  });
  test('two completed actions, 45 seconds, cooldown, daily rollover', () async {
    policy.actions = 1;
    expect(policy.canInterrupt(at(45)), false);
    policy.actions = 2;
    expect(policy.canInterrupt(at(44)), false);
    for (int i = 0; i < 8; i++) {
      final t = 45 + 180 * i;
      policy.actions = 2;
      expect(policy.canInterrupt(at(t)), true);
      await policy.shown(FullScreenKind.interstitial, at(t));
      expect(policy.actions, 0);
      policy.actions = 2;
      expect(policy.canInterrupt(at(t + 179)), false);
    }
    expect(policy.canInterrupt(at(2000)), false);
    expect(policy.canInterrupt(at(86400)), true);
    expect(List.generate(6, (_) => policy.dreamOpened()), [
      false,
      false,
      true,
      false,
      false,
      true,
    ]);
  });
  test('open requires fresh cache, four hours between shows and max three per day across sessions', () async {
    expect(policy.canOpen(at(1), null), false);
    expect(policy.canOpen(at(14400), start), false);
    for (int i = 0; i < 3; i++) {
      final t = i * 14400;
      expect(policy.canOpen(at(t), at(t)), true);
      await policy.shown(FullScreenKind.appOpen, at(t));
      await policy.dismissed(at(t + 10));
      policy = AdPacing(at(t + 12));
      await policy.begin(prefs);
      policy.actions = 2;
      expect(policy.canInterrupt(at(t + 189)), false);
      expect(policy.canInterrupt(at(t + 190)), true);
      expect(policy.canOpen(at(t + 14399), at(t + 14390)), false);
    }
    expect(policy.canOpen(at(50000), at(49999)), false);
    expect(policy.canOpen(at(86400), at(86300)), true);
  });
  test('rewarded dismissal restarts cooldown and actions', () async {
    policy.actions = 4;
    await policy.shown(FullScreenKind.rewarded, at(50));
    await policy.dismissed(at(90));
    expect(policy.actions, 0);
    policy.actions = 2;
    expect(policy.canInterrupt(at(269)), false);
    expect(policy.canInterrupt(at(270)), true);
    policy.resetSession();
    expect(policy.canInterrupt(at(900)), false);
  });
}
