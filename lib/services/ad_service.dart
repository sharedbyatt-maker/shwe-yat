import 'analytics_service.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_config.dart';
import 'ad_pacing.dart';

enum RewardedAdOutcome { unlocked, dismissedBeforeReward, unavailable }

/// Manages UMP consent, MobileAds initialization,
/// full-screen pacing, preloads and explicit rewarded unlocks.
class AdService extends ChangeNotifier {
  static const String _yadayaUnlockedDateKey = 'yadaya_unlocked_date_v1';
  final pacing = AdPacing(DateTime.now());
  bool _initialized = false,
      _canRequestAds = false,
      _privacyOptionsRequired = false;
  bool _disposed = false, _busy = false, _privacy = false;
  int _generation = 0;
  int get consentGeneration => _generation;
  final _ready = <FullScreenKind, (AdWithoutView, DateTime)>{};
  final _loading = <FullScreenKind>{};
  bool get isInitialized => _initialized;
  bool get canRequestAds => _canRequestAds;
  bool get isPrivacyOptionsRequired => _privacyOptionsRequired;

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
    if (_initialized || _disposed || !AdConfig.isSupportedMobilePlatform) {
      return;
    }
    try {
      await pacing.begin(await SharedPreferences.getInstance());
      final done = Completer<void>();
      void finish() {
        if (!done.isCompleted) done.complete();
      }

      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((_) => finish());
          } catch (_) {
            finish();
          }
        },
        (_) => finish(),
      );
      await done.future;
      if (!_disposed) await _refreshConsent();
    } catch (_) {
      _invalidate();
    }
  }

  Future<void> _refreshConsent() async {
    final ump = ConsentInformation.instance;
    _privacyOptionsRequired =
        await ump.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    final allowed = await ump.canRequestAds();
    if (allowed && !_initialized) {
      await MobileAds.instance.initialize();
      _initialized = true;
    }
    if (_disposed) return;
    _canRequestAds = allowed;
    if (allowed) _prime();
    notifyListeners();
  }

  void _invalidate() {
    _generation++;
    _canRequestAds = false;
    _loading.clear();
    for (final item in _ready.values) {
      item.$1.dispose();
    }
    _ready.clear();
    if (!_disposed) notifyListeners();
  }

  Future<void> showPrivacyOptionsForm() async {
    if (_disposed || _busy || _privacy || !AdConfig.isSupportedMobilePlatform) {
      return;
    }
    _privacy = true;
    _invalidate();
    try {
      final done = Completer<void>();
      ConsentForm.showPrivacyOptionsForm((_) {
        if (!done.isCompleted) done.complete();
      });
      await done.future;
      if (!_disposed) await _refreshConsent();
    } catch (_) {
      _invalidate();
    } finally {
      _privacy = false;
    }
  }

  bool get _allowed => !_disposed && _initialized && _canRequestAds;
  bool get canResume => _allowed && !_busy && !_privacy;

  void _prime() {
    if (!_allowed) return;
    for (final kind in FullScreenKind.values) {
      if (pacing.first && kind != FullScreenKind.rewarded) continue;
      final item = _ready[kind];
      final lifetime = kind == FullScreenKind.appOpen
          ? AdPacing.openInterval
          : const Duration(hours: 1);
      if (item != null) {
        if (DateTime.now().difference(item.$2) < lifetime) continue;
        _ready.remove(kind);
        item.$1.dispose();
      }
      if (_loading.add(kind)) _load(kind, _generation);
    }
  }

  Future<void> _load(FullScreenKind kind, int generation) async {
    void failed() {
      if (_generation == generation) _loading.remove(kind);
    }

    void loaded(AdWithoutView ad) {
      failed();
      if (!_allowed || generation != _generation) {
        ad.dispose();
        return;
      }
      _ready[kind] = (ad, DateTime.now());
    }

    const request = AdRequest();
    try {
      switch (kind) {
        case FullScreenKind.appOpen:
          await AppOpenAd.load(
            adUnitId: AdConfig.appOpenAdUnitId,
            request: request,
            adLoadCallback: AppOpenAdLoadCallback(
              onAdLoaded: loaded,
              onAdFailedToLoad: (_) => failed(),
            ),
          );
        case FullScreenKind.interstitial:
          await InterstitialAd.load(
            adUnitId: AdConfig.interstitialUnitId,
            request: request,
            adLoadCallback: InterstitialAdLoadCallback(
              onAdLoaded: loaded,
              onAdFailedToLoad: (_) => failed(),
            ),
          );
        case FullScreenKind.rewarded:
          await RewardedAd.load(
            adUnitId: AdConfig.rewardedUnitId,
            request: request,
            rewardedAdLoadCallback: RewardedAdLoadCallback(
              onAdLoaded: loaded,
              onAdFailedToLoad: (_) => failed(),
            ),
          );
      }
    } catch (_) {
      failed();
    }
  }

  void completedAction() {
    if (!_busy) pacing.actions++;
  }

  Future<void> beforeDream() async {
    if (pacing.dreamOpened()) await naturalBreak();
  }

  Future<void> naturalBreak() async {
    if (!canResume) return;
    _prime();
    if (pacing.canInterrupt(DateTime.now())) {
      await _present(FullScreenKind.interstitial);
    }
  }

  bool get readyForResume {
    if (!canResume) return false;
    _prime();
    return pacing.canOpen(DateTime.now(), _ready[FullScreenKind.appOpen]?.$2);
  }

  Future<void> onResume() async {
    if (readyForResume) await _present(FullScreenKind.appOpen);
  }

  Future<RewardedAdOutcome> reward() async {
    final generation = _generation;
    final consent = canRequestAds;
    final metrics = LocalAnalyticsService();
    if (consent) unawaited(metrics.logEvent('reward_requested'));
    final outcome = await _present(FullScreenKind.rewarded);
    if (consent && canRequestAds && generation == _generation) {
      unawaited(
        metrics.logEvent(switch (outcome) {
          RewardedAdOutcome.unlocked => 'reward_completed',
          RewardedAdOutcome.unavailable => 'reward_unavailable',
          RewardedAdOutcome.dismissedBeforeReward => 'reward_dismissed',
        }),
      );
    }
    return outcome;
  }

  Future<RewardedAdOutcome> showYadayaRewardedAd() async {
    if (await isYadayaUnlockedToday()) return RewardedAdOutcome.unlocked;
    final result = await reward();
    if (result == RewardedAdOutcome.unlocked) await markYadayaUnlockedToday();
    return result;
  }

  // Claim synchronously. A load callback can only fill a future placement.
  Future<RewardedAdOutcome> _present(FullScreenKind kind) async {
    if (!canResume) return RewardedAdOutcome.unavailable;
    _prime();
    final ad = _ready.remove(kind)?.$1;
    if (ad == null) return RewardedAdOutcome.unavailable;
    _busy = true;
    final done = Completer<RewardedAdOutcome>();
    bool earned = false;
    void finish(bool failed) {
      if (done.isCompleted) return;
      if (!failed) pacing.dismissed(DateTime.now());
      done.complete(
        failed
            ? RewardedAdOutcome.unavailable
            : earned
            ? RewardedAdOutcome.unlocked
            : RewardedAdOutcome.dismissedBeforeReward,
      );
      ad.dispose();
      _busy = false;
      _prime();
    }

    FullScreenContentCallback<T> callbacks<T extends AdWithoutView>() =>
        FullScreenContentCallback<T>(
          onAdShowedFullScreenContent: (_) =>
              pacing.shown(kind, DateTime.now()),
          onAdDismissedFullScreenContent: (_) => finish(false),
          onAdFailedToShowFullScreenContent: (_, _) => finish(true),
        );
    try {
      if (ad is InterstitialAd) {
        ad.fullScreenContentCallback = callbacks<InterstitialAd>();
        await ad.show();
      } else if (ad is AppOpenAd) {
        ad.fullScreenContentCallback = callbacks<AppOpenAd>();
        await ad.show();
      } else if (ad is RewardedAd) {
        ad.fullScreenContentCallback = callbacks<RewardedAd>();
        await ad.show(onUserEarnedReward: (_, _) => earned = true);
      } else {
        finish(true);
      }
    } catch (_) {
      finish(true);
    }
    return done.future;
  }

  void resetLocalState() {
    pacing.resetSession();
    final allowed = _canRequestAds;
    _invalidate();
    _canRequestAds = allowed;
    _prime();
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _invalidate();
    super.dispose();
  }
}
