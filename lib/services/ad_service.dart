import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/ad_config.dart';

enum RewardedAdOutcome {
  unlocked,
  dismissedBeforeReward,
  unavailable,
}

/// Manages UMP consent (worldwide UK/EU compliance), MobileAds initialization,
/// frequency-capped Interstitial ads, and Rewarded ads for daily Yadaya unlock.
class AdService {
  static const String _yadayaUnlockedDateKey = 'yadaya_unlocked_date_v1';
  static const Duration interstitialCooldown = Duration(minutes: 3);
  static const int minSwitchesBeforeInterstitial = 4;

  bool _initialized = false;
  bool _canRequestAds = false;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _loadingInterstitial = false;
  bool _loadingRewarded = false;

  int _tabSwitchCount = 0;
  DateTime? _lastInterstitialShownAt;

  bool get isInitialized => _initialized;
  bool get canRequestAds => _canRequestAds;

  static String _todayKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Checks whether today's Yadaya has already been unlocked (`yyyy-MM-dd`).
  Future<bool> isYadayaUnlockedToday([DateTime? now]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_yadayaUnlockedDateKey) == _todayKey(now);
    } catch (_) {
      return false;
    }
  }

  /// Persists today's Yadaya unlock state (`yyyy-MM-dd`) so the user unlocks
  /// at most once per day.
  Future<void> markYadayaUnlockedToday([DateTime? now]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_yadayaUnlockedDateKey, _todayKey(now));
    } catch (_) {
      // Ignore storage errors.
    }
  }

  /// Runs UMP consent flow (required for UK/EU diaspora users) and initializes
  /// MobileAds SDK. Fails gracefully when offline.
  Future<void> initialize() async {
    if (_initialized || !AdConfig.isSupportedMobilePlatform) return;

    try {
      await _gatherUmpConsent();
    } catch (_) {
      // Offline or UMP unavailable: proceed gracefully without blocking app.
    }

    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      _canRequestAds = canRequest;
    } catch (_) {
      _canRequestAds = true;
    }

    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      if (_canRequestAds) {
        _preloadInterstitial();
        _preloadRewarded();
      }
    } catch (_) {
      _initialized = false;
    }
  }

  Future<void> _gatherUmpConsent() {
    final completer = Completer<void>();
    final params = ConsentRequestParameters();

    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        } catch (_) {
          // Ignore form display errors when offline.
        }
        if (!completer.isCompleted) completer.complete();
      },
      (_) {
        // Offline or consent update failed — fail gracefully.
        if (!completer.isCompleted) completer.complete();
      },
    );

    return completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () {},
    );
  }

  void _preloadInterstitial() {
    if (!AdConfig.isSupportedMobilePlatform ||
        !_canRequestAds ||
        _loadingInterstitial ||
        _interstitialAd != null) {
      return;
    }
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (_) {
          _loadingInterstitial = false;
          _interstitialAd = null;
        },
      ),
    );
  }

  void _preloadRewarded() {
    if (!AdConfig.isSupportedMobilePlatform ||
        !_canRequestAds ||
        _loadingRewarded ||
        _rewardedAd != null) {
      return;
    }
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (_) {
          _loadingRewarded = false;
          _rewardedAd = null;
        },
      ),
    );
  }

  /// Pure frequency-cap check (exposed for unit testing):
  /// Requires >= 4 tab switches AND >= 3 minutes since last interstitial.
  bool shouldShowInterstitialNow({
    required int switchCount,
    required DateTime? lastShownAt,
    required DateTime now,
  }) {
    if (switchCount < minSwitchesBeforeInterstitial) return false;
    if (lastShownAt == null) return true;
    return now.difference(lastShownAt) >= interstitialCooldown;
  }

  /// Call on intentional tab switches only (never on launch, onboarding, or back).
  void onTabSwitch({DateTime? now}) {
    _tabSwitchCount++;
    if (!AdConfig.isSupportedMobilePlatform || !_initialized || !_canRequestAds) {
      return;
    }

    final current = now ?? DateTime.now();
    if (!shouldShowInterstitialNow(
      switchCount: _tabSwitchCount,
      lastShownAt: _lastInterstitialShownAt,
      now: current,
    )) {
      _preloadInterstitial();
      return;
    }

    final ad = _interstitialAd;
    if (ad == null) {
      _preloadInterstitial();
      return;
    }

    _interstitialAd = null;
    _tabSwitchCount = 0;
    _lastInterstitialShownAt = current;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _preloadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _preloadInterstitial();
      },
    );
    ad.show();
  }

  /// Shows a Rewarded Ad to unlock today's Yadaya. Persists unlock per `yyyy-MM-dd`.
  Future<RewardedAdOutcome> showYadayaRewardedAd() async {
    if (await isYadayaUnlockedToday()) {
      return RewardedAdOutcome.unlocked;
    }

    if (!AdConfig.isSupportedMobilePlatform || !_initialized || !_canRequestAds) {
      return RewardedAdOutcome.unavailable;
    }

    var ad = _rewardedAd;
    if (ad == null) {
      // Attempt a quick on-demand load (up to 4s) before reporting unavailable.
      final loadCompleter = Completer<RewardedAd?>();
      RewardedAd.load(
        adUnitId: AdConfig.rewardedUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (loaded) {
            if (!loadCompleter.isCompleted) loadCompleter.complete(loaded);
          },
          onAdFailedToLoad: (_) {
            if (!loadCompleter.isCompleted) loadCompleter.complete(null);
          },
        ),
      );
      ad = await loadCompleter.future.timeout(
        const Duration(seconds: 4),
        onTimeout: () => null,
      );
      if (ad == null) {
        return RewardedAdOutcome.unavailable;
      }
    } else {
      _rewardedAd = null;
    }

    final resultCompleter = Completer<RewardedAdOutcome>();
    var earnedReward = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) async {
        a.dispose();
        _preloadRewarded();
        if (earnedReward) {
          await markYadayaUnlockedToday();
          if (!resultCompleter.isCompleted) {
            resultCompleter.complete(RewardedAdOutcome.unlocked);
          }
        } else if (!resultCompleter.isCompleted) {
          resultCompleter.complete(RewardedAdOutcome.dismissedBeforeReward);
        }
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _preloadRewarded();
        if (!resultCompleter.isCompleted) {
          resultCompleter.complete(RewardedAdOutcome.unavailable);
        }
      },
    );

    await ad.show(
      onUserEarnedReward: (_, _) {
        earnedReward = true;
      },
    );

    return resultCompleter.future;
  }

  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    _interstitialAd = null;
    _rewardedAd = null;
  }
}
