import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;

/// Live Android ads require release mode and an explicit build-time opt-in.
class AdConfig {
  const AdConfig._();

  // Official Google AdMob Test Unit IDs (safe for development & QA).
  static const String _testAndroidBanner =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';

  static const String _testIosBanner = 'ca-app-pub-3940256099942544/2435281174';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';

  static const _liveAds = bool.fromEnvironment('SHWE_YAT_LIVE_ADS');

  static const String _prodAndroidBanner =
      'ca-app-pub-7351657203026829/9994391461';
  static const String _prodAndroidInterstitial =
      'ca-app-pub-7351657203026829/1213883318';
  static const String _prodAndroidRewarded =
      'ca-app-pub-7351657203026829/7176656432';

  static const String _prodIosBanner =
      'ca-app-pub-REPLACE_WITH_PROD/BANNER_IOS';
  static const String _prodIosInterstitial =
      'ca-app-pub-REPLACE_WITH_PROD/INTERSTITIAL_IOS';
  static const String _prodIosRewarded =
      'ca-app-pub-REPLACE_WITH_PROD/REWARDED_IOS';

  static String _resolve({required String testId, required String prodId}) {
    if (!kReleaseMode || !_liveAds || prodId.contains('REPLACE_WITH')) {
      return testId;
    }
    return prodId;
  }

  static bool get isSupportedMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static String get appOpenAdUnitId {
    if (!isSupportedMobilePlatform) return "";
    return Platform.isAndroid
        ? _resolve(
            testId: "ca-app-pub-3940256099942544/9257395921",
            prodId: const String.fromEnvironment(
              "SHWE_YAT_APP_OPEN_ID",
              defaultValue: "ca-app-pub-7351657203026829/8945014191",
            ),
          )
        : "ca-app-pub-3940256099942544/5575463023";
  }

  static String get bannerUnitId {
    if (!isSupportedMobilePlatform) return '';
    return Platform.isAndroid
        ? _resolve(testId: _testAndroidBanner, prodId: _prodAndroidBanner)
        : _resolve(testId: _testIosBanner, prodId: _prodIosBanner);
  }

  static String get interstitialUnitId {
    if (!isSupportedMobilePlatform) return '';
    return Platform.isAndroid
        ? _resolve(
            testId: _testAndroidInterstitial,
            prodId: _prodAndroidInterstitial,
          )
        : _resolve(testId: _testIosInterstitial, prodId: _prodIosInterstitial);
  }

  static String get rewardedUnitId {
    if (!isSupportedMobilePlatform) return '';
    return Platform.isAndroid
        ? _resolve(testId: _testAndroidRewarded, prodId: _prodAndroidRewarded)
        : _resolve(testId: _testIosRewarded, prodId: _prodIosRewarded);
  }
}
