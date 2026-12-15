import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/ad_pacing.dart';

class FakeItem extends Fake implements RewardItem {}
class FakeReward extends Fake implements RewardedAd {
  FakeReward(this.earned);
  final bool earned;
  @override
  FullScreenContentCallback<RewardedAd>? fullScreenContentCallback;
  @override
  Future<void> show({required Function onUserEarnedReward}) async {
    fullScreenContentCallback!.onAdShowedFullScreenContent!(this);
    if(earned)onUserEarnedReward(this,FakeItem());
    fullScreenContentCallback!.onAdDismissedFullScreenContent!(this);
  }
  @override
  Future<void> dispose() async {}
}
class FakeOpen extends Fake implements AppOpenAd {
  int displays=0;
  @override
  FullScreenContentCallback<AppOpenAd>? fullScreenContentCallback;
  @override
  Future<void> show()async{
    displays++;
    fullScreenContentCallback!.onAdShowedFullScreenContent!(this);
    fullScreenContentCallback!.onAdDismissedFullScreenContent!(this);
  }
  @override
  Future<void> dispose() async {}
}
class FakeInterstitial extends Fake implements InterstitialAd {
  int displays=0;
  @override
  FullScreenContentCallback<InterstitialAd>? fullScreenContentCallback;
  @override
  Future<void> show()async{
    displays++;
    fullScreenContentCallback!.onAdShowedFullScreenContent!(this);
    fullScreenContentCallback!.onAdDismissedFullScreenContent!(this);
  }
  @override
  Future<void> dispose() async {}
}
void main(){
  late AdService ads;
  late SharedPreferences prefs;
  setUp(()async{
    SharedPreferences.setMockInitialValues({'ads_session_seen':true});
    prefs=await SharedPreferences.getInstance();
    ads=AdService();
    await ads.pacing.begin(prefs);
    ads.pacing.actions=2;
  });
  tearDown(()=>ads.dispose());
  test('no consent refuses all fullscreen requests',()async{
    expect(ads.readyForResume,false);
    expect(await ads.reward(), RewardedAdOutcome.unavailable);
    await ads.naturalBreak();
    expect(prefs.containsKey('ads_last_fullscreen'),false);
  });
  test('no preload skips interruption and cannot unlock',()async{
    ads.simulateReady();
    expect(ads.readyForResume,false);
    expect(await ads.showYadayaRewardedAd(), RewardedAdOutcome.unavailable);
    expect(await ads.isYadayaUnlockedToday(),false);
    await ads.naturalBreak();
    expect(prefs.containsKey('ads_last_fullscreen'),false);
  });
  test('cancelled rewarded does not unlock and restarts cooldown',()async{
    ads.simulateReady(FullScreenKind.rewarded,FakeReward(false));
    expect(await ads.showYadayaRewardedAd(),RewardedAdOutcome.dismissedBeforeReward);
    expect(await ads.isYadayaUnlockedToday(),false);
    expect(prefs.containsKey('ads_last_fullscreen'),true);
  });
  test('reward callback unlocks once for today, survives reopen',()async{
    ads.simulateReady(FullScreenKind.rewarded,FakeReward(true));
    expect(await ads.showYadayaRewardedAd(),RewardedAdOutcome.unlocked);
    expect(await AdService().isYadayaUnlockedToday(),true);
    expect(await ads.showYadayaRewardedAd(),RewardedAdOutcome.unlocked);
  });
  test('third dream uses preload once and persists cooldown',()async{
    final ad=FakeInterstitial();
    ads.simulateReady(FullScreenKind.interstitial,ad);
    await ads.beforeDream();await ads.beforeDream();
    expect(ad.displays,0);
    await ads.beforeDream();
    expect(ad.displays,1);
    expect(prefs.getInt('interstitial_count_v1'),1);
    expect(ads.pacing.actions,0);
    expect(ads.pacing.canInterrupt(DateTime.now()),false);
  });
  test('resume callback displays once, resets actions, blocks immediate ad',()async{
    final ad=FakeOpen();
    ads.simulateReady(FullScreenKind.appOpen,ad);
    expect(ads.readyForResume,true);
    await ads.onResume();
    expect(ad.displays,1);
    expect(ads.pacing.actions,0);
    final other=FakeInterstitial();
    ads.simulateReady(FullScreenKind.interstitial,other);
    ads.pacing.actions=2;
    await ads.naturalBreak();
    expect(other.displays,0);
  });
}
