import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;

/// Centralized AdMob Unit IDs separating official Google Test IDs (debug/profile)
/// from production placeholders (replace before Play Store release).
class AdConfig {
  const AdConfig._();

  // Official Google AdMob Test Unit IDs (safe for development & QA).
  static const String _testAndroidBanner =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';

  static const String _testIosBanner =
      'ca-app-pub-3940256099942544/2435281174';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';

  // TODO(Week 6 Release): Replace with live AdMob Production Unit IDs.
  static const String _prodAndroidBanner =
      'ca-app-pub-REPLACE_WITH_PROD/BANNER_ANDROID';
  static const String _prodAndroidInterstitial =
      'ca-app-pub-REPLACE_WITH_PROD/INTERSTITIAL_ANDROID';
  static const String _prodAndroidRewarded =
      'ca-app-pub-REPLACE_WITH_PROD/REWARDED_ANDROID';

  static const String _prodIosBanner =
      'ca-app-pub-REPLACE_WITH_PROD/BANNER_IOS';
  static const String _prodIosInterstitial =
      'ca-app-pub-REPLACE_WITH_PROD/INTERSTITIAL_IOS';
  static const String _prodIosRewarded =
      'ca-app-pub-REPLACE_WITH_PROD/REWARDED_IOS';

  static String _resolve({required String testId, required String prodId}) {
    if (!kReleaseMode || prodId.contains('REPLACE_WITH')) {
      return testId;
    }
    return prodId;
  }

  static bool get isSupportedMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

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
